import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/dates.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../../vault/vault.dart';
import '../common/kind_icon.dart';
import '../common/providers.dart';
import '../../core/design/icons.dart';
import '../common/l10n.dart';

/// A file waiting to be saved, with its size for display.
class PendingFile {
  const PendingFile(this.file, this.bytes);
  final CaptureFile file;
  final int bytes;
}

/// The capture form used by the "+" sheet and by the Share screen:
/// link/text field, Paste, Attach files, note, topic, Save.
class CaptureComposer extends ConsumerStatefulWidget {
  const CaptureComposer({
    required this.onSaved,
    this.initialText,
    this.initialFiles = const [],
    this.autofocus = false,
    super.key,
  });

  final String? initialText;
  final List<PendingFile> initialFiles;
  final bool autofocus;

  /// Called after the vault answered: [Created] or [Duplicate].
  final void Function(CreateResult result) onSaved;

  @override
  ConsumerState<CaptureComposer> createState() => _CaptureComposerState();
}

class _CaptureComposerState extends ConsumerState<CaptureComposer> {
  late final _text = TextEditingController(text: widget.initialText ?? '');
  final _note = TextEditingController();
  late final List<PendingFile> _files = [...widget.initialFiles];
  String? _projectId;
  bool _showNote = false;
  bool _skipVideo = false;
  bool _saving = false;
  String? _error;

  static final _link = RegExp(r'https?://', caseSensitive: false);

  bool get _hasLink => _link.hasMatch(_text.text);

  bool get _canSave =>
      !_saving && (_text.text.trim().isNotEmpty || _files.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final value = data?.text?.trim();
    if (value == null || value.isEmpty) {
      setState(() => _error = context.l10n.clipboardEmpty);
      return;
    }
    final current = _text.text.trim();
    _text.text = current.isEmpty ? value : '$current\n$value';
    _text.selection = TextSelection.collapsed(offset: _text.text.length);
    setState(() => _error = null);
  }

  Future<void> _attach() async {
    final picked = await FilePicker.pickFiles();
    if (picked.isEmpty) return;
    final added = <PendingFile>[];
    for (final f in picked) {
      final local = await _toLocalPath(f);
      if (local == null) continue;
      added.add(
        PendingFile(
          CaptureFile(path: local, name: f.name),
          f.lengthSync() ?? await File(local).length(),
        ),
      );
    }
    setState(() {
      _files.addAll(added);
      _error = added.length < picked.length
          ? context.l10n.someFilesUnreadable
          : null;
    });
  }

  /// Picked files can be content URIs on Android; copy those to the cache.
  static Future<String?> _toLocalPath(PlatformFile f) async {
    if (f.path != null) return f.path;
    try {
      final tmp = await getTemporaryDirectory();
      final dir = Directory(
        p.join(tmp.path, 'picked', '${DateTime.now().microsecondsSinceEpoch}'),
      );
      await dir.create(recursive: true);
      final target = File(p.join(dir.path, f.name));
      final sink = target.openWrite();
      await sink.addStream(f.readAsByteStream());
      await sink.close();
      return target.path;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(itemsProvider.notifier)
          .create(
            CaptureInput(
              text: _text.text,
              files: [for (final f in _files) f.file],
              note: _note.text,
              projectId: _projectId,
              skipVideo: _skipVideo && _hasLink,
            ),
          );
      widget.onSaved(result);
    } on Exception catch (e) {
      setState(() => _error = context.l10n.notSaved('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider).value ?? const [];
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _text,
          autofocus: widget.autofocus,
          minLines: 3,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          style: AppType.body,
          decoration: InputDecoration(hintText: l10n.captureHint),
        ),
        const SizedBox(height: AppSpace.m),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _paste,
                icon: const Icon(AppIcons.clipboardText, size: 20),
                label: Text(l10n.paste),
              ),
            ),
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _attach,
                icon: const Icon(AppIcons.paperclip, size: 20),
                label: Text(l10n.attachFiles),
              ),
            ),
          ],
        ),
        if (_files.isNotEmpty) ...[
          const SizedBox(height: AppSpace.m),
          for (final (i, f) in _files.indexed)
            _FileLine(
              key: ValueKey(f.file.path),
              file: f,
              onRemove: () => setState(() => _files.removeAt(i)),
            ),
        ],
        const SizedBox(height: AppSpace.m),
        if (_showNote)
          TextField(
            controller: _note,
            autofocus: true,
            minLines: 1,
            maxLines: 3,
            style: AppType.body,
            decoration: InputDecoration(hintText: l10n.noteHint),
          ).animate().fadeIn(duration: AppMotion.fast)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _showNote = true),
              icon: const Icon(AppIcons.notePencil, size: 18),
              label: Text(l10n.addNote),
            ),
          ),
        if (_hasLink)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _skipVideo,
            onChanged: (v) => setState(() => _skipVideo = v),
            title: Text(l10n.dontDownloadVideo, style: AppType.label),
            subtitle: Text(l10n.dontDownloadVideoHint, style: AppType.meta),
          ),
        if (projects.isNotEmpty) ...[
          const SizedBox(height: AppSpace.m),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _TopicChip(
                  label: l10n.autoTopic,
                  selected: _projectId == null,
                  onTap: () => setState(() => _projectId = null),
                ),
                for (final pr in projects)
                  _TopicChip(
                    label: pr.name,
                    selected: _projectId == pr.id,
                    onTap: () => setState(() => _projectId = pr.id),
                  ),
              ],
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: AppSpace.m),
          Text(_error!, style: AppType.meta.copyWith(color: AppColors.danger)),
        ],
        const SizedBox(height: AppSpace.l),
        FilledButton(
          onPressed: _canSave ? _save : null,
          child: _saving
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.black,
                  ),
                )
              : Text(l10n.save),
        ),
      ],
    );
  }
}

class _FileLine extends StatelessWidget {
  const _FileLine({required this.file, required this.onRemove, super.key});

  final PendingFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final media = MediaFile(
      file: file.file.name,
      sha256: '',
      absolutePath: file.file.path,
      mime: file.file.mime,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          Icon(fileIcon(media), size: 20, color: AppColors.smoke),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Text(
              file.file.name,
              style: AppType.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(formatBytes(file.bytes), style: AppType.meta),
          IconButton(
            onPressed: onRemove,
            tooltip: context.l10n.remove,
            icon: const Icon(AppIcons.x, size: 18),
            color: AppColors.ash,
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.s),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.paper : AppColors.graphite,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            label,
            style: AppType.label.copyWith(
              fontSize: 14,
              color: selected ? AppColors.black : AppColors.smoke,
            ),
          ),
        ),
      ),
    );
  }
}
