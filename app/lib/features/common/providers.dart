import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../platform/share_bridge.dart';
import '../../vault/item.dart';
import '../../vault/project.dart';
import '../../vault/vault.dart';

/// Location of `Inbox/`. For now an app-owned folder; choosing a shared
/// folder (SAF / folder picker) is task M0-06.
final inboxDirProvider = FutureProvider<Directory>((ref) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(docs.path, 'ShareArchive', 'Inbox'));
  await dir.create(recursive: true);
  return dir;
});

final vaultProvider = FutureProvider<Vault>(
  (ref) async => Vault(await ref.watch(inboxDirProvider.future)),
);

final shareBridgeProvider = Provider<ShareBridge>((ref) => ShareBridge());

/// All live items, newest first.
final itemsProvider = AsyncNotifierProvider<ItemsNotifier, List<ItemEntry>>(
  ItemsNotifier.new,
);

class ItemsNotifier extends AsyncNotifier<List<ItemEntry>> {
  Future<Vault> get _vault => ref.read(vaultProvider.future);

  @override
  Future<List<ItemEntry>> build() async =>
      (await ref.watch(vaultProvider.future)).listItems();

  Future<void> reload() async {
    state = AsyncData(await (await _vault).listItems());
  }

  Future<CreateResult> create(CaptureInput input) async {
    final result = await (await _vault).createItem(input);
    if (result is Created) {
      ref.read(lastCreatedProvider.notifier).set(result.item.id);
      await reload();
    }
    return result;
  }

  Future<void> setPinned(String id, {required bool pinned}) async {
    await (await _vault).setPinned(id, pinned: pinned);
    await reload();
  }

  Future<void> setProjects(String id, List<String> projectIds) async {
    await (await _vault).setProjects(id, projectIds);
    await reload();
  }

  Future<void> delete(String id) async {
    await (await _vault).deleteItem(id);
    await reload();
  }
}

/// Topics (projects), sorted by name.
final projectsProvider = AsyncNotifierProvider<ProjectsNotifier, List<Project>>(
  ProjectsNotifier.new,
);

class ProjectsNotifier extends AsyncNotifier<List<Project>> {
  @override
  Future<List<Project>> build() async =>
      (await ref.watch(vaultProvider.future)).listProjects();

  Future<Project> create(String name, {String description = ''}) async {
    final vault = await ref.read(vaultProvider.future);
    final project = await vault.createProject(name, description: description);
    state = AsyncData(await vault.listProjects());
    return project;
  }
}

/// Id of the item saved last in this session; the feed animates it in once.
final lastCreatedProvider = NotifierProvider<LastCreated, String?>(
  LastCreated.new,
);

class LastCreated extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

/// Looks up one entry by id in the loaded list.
ItemEntry? findEntry(List<ItemEntry> entries, String id) {
  for (final e in entries) {
    if (e.item.id == id) return e;
  }
  return null;
}
