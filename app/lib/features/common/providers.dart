import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../platform/share_bridge.dart';
import '../../vault/item.dart';
import '../../vault/project.dart';
import '../../vault/vault.dart';
import '../settings/settings_state.dart';
import 'pipeline.dart';

/// The app-private default for `Inbox/`, used until a folder is chosen in
/// Settings.
Future<Directory> defaultInboxDir() async {
  final docs = await getApplicationDocumentsDirectory();
  return Directory(p.join(docs.path, 'ShareArchive', 'Inbox'));
}

/// Location of `Inbox/`: the folder chosen in Settings, or the default.
final inboxDirProvider = FutureProvider<Directory>((ref) async {
  final chosen = (await ref.watch(settingsProvider.future)).inboxPath;
  final dir = chosen == null ? await defaultInboxDir() : Directory(chosen);
  await dir.create(recursive: true);
  return dir;
});

final vaultProvider = FutureProvider<Vault>((ref) async {
  final vault = Vault(await ref.watch(inboxDirProvider.future));
  // Items stay in the trash for 30 days (docs/data-model.md).
  unawaited(vault.purgeExpiredTrash().catchError((Object _) => 0));
  return vault;
});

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
      unawaited(ref.read(pipelineProvider.notifier).kick());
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
    ref.invalidate(trashProvider);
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

  Future<Project> create(
    String name, {
    String description = '',
    bool localOnly = false,
  }) async {
    final vault = await ref.read(vaultProvider.future);
    final project = await vault.createProject(
      name,
      description: description,
      localOnly: localOnly,
    );
    state = AsyncData(await vault.listProjects());
    return project;
  }

  Future<void> setLocalOnly(String id, {required bool localOnly}) async {
    final vault = await ref.read(vaultProvider.future);
    await vault.setProjectLocalOnly(id, localOnly: localOnly);
    state = AsyncData(await vault.listProjects());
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

/// Items in the trash, most recently deleted first.
final trashProvider = AsyncNotifierProvider<TrashNotifier, List<ItemEntry>>(
  TrashNotifier.new,
);

class TrashNotifier extends AsyncNotifier<List<ItemEntry>> {
  Future<Vault> get _vault => ref.read(vaultProvider.future);

  @override
  Future<List<ItemEntry>> build() async =>
      (await ref.watch(vaultProvider.future)).listTrash();

  Future<void> restore(String id) async {
    await (await _vault).restoreItem(id);
    state = AsyncData(await (await _vault).listTrash());
    await ref.read(itemsProvider.notifier).reload();
  }

  Future<void> purge(String id) async {
    await (await _vault).purgeItem(id);
    state = AsyncData(await (await _vault).listTrash());
  }

  Future<void> empty() async {
    await (await _vault).emptyTrash();
    state = const AsyncData([]);
  }
}
