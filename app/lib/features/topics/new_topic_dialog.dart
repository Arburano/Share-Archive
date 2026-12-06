import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/project.dart';
import '../common/providers.dart';
import '../common/l10n.dart';

/// Asks for a name and a description and creates `projects/<slug>.json`.
Future<Project?> showNewTopicDialog(BuildContext context, WidgetRef ref) {
  final name = TextEditingController();
  final description = TextEditingController();
  final private = ValueNotifier(false);
  return showDialog<Project>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(context.l10n.newTopic),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            style: AppType.body,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: context.l10n.topicNameHint),
          ),
          const SizedBox(height: AppSpace.m),
          TextField(
            controller: description,
            style: AppType.body,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: context.l10n.topicDescriptionHint,
            ),
          ),
          const SizedBox(height: AppSpace.s),
          ValueListenableBuilder(
            valueListenable: private,
            builder: (_, on, _) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: on,
              onChanged: (v) => private.value = v,
              title: Text(context.l10n.privateTopic, style: AppType.title),
              subtitle: Text(
                context.l10n.privateTopicNote,
                style: AppType.meta.copyWith(color: AppColors.smoke),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(context.l10n.cancel),
        ),
        ListenableBuilder(
          listenable: name,
          builder: (_, _) => TextButton(
            onPressed: name.text.trim().isEmpty
                ? null
                : () async {
                    final p = await ref
                        .read(projectsProvider.notifier)
                        .create(
                          name.text,
                          description: description.text,
                          localOnly: private.value,
                        );
                    if (ctx.mounted) Navigator.pop(ctx, p);
                  },
            child: Text(context.l10n.createTopic),
          ),
        ),
      ],
    ),
  );
}
