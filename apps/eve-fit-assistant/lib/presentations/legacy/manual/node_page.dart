import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:eve_fit_assistant/pages/manual/doc_actions.dart";
import "package:eve_fit_assistant/pages/manual/feedback_page.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/doc_view.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/folder_view.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class LegacyManualNodePage extends ConsumerWidget {
  const LegacyManualNodePage({required this.path, super.key});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treeAsync = ref.watch(manualTreeProvider);
    final localeCode = context.locale.toString();

    final resolution = treeAsync.whenData((root) => resolveManualPath(root, path)).value;

    final title = switch (resolution) {
      ManualFolderResolution(folder: final folder) when folder.id.isNotEmpty =>
        folder.resolveName(localeCode) ?? context.l10n.manualPageTitle,
      ManualDocResolution(doc: final doc) =>
        doc.resolveLocalization(localeCode)?.data.title ?? context.l10n.manualPageTitle,
      _ => context.l10n.manualPageTitle,
    };

    final actions = <Widget>[
      ...?switch (resolution) {
        ManualDocResolution(doc: final doc) => manualDocActions(context, doc),
        _ => null,
      },
      const ManualQuestionAction(),
    ];

    return Scaffold(
      appBar: AppBar(centerTitle: false, title: Text(title), actions: actions),
      body: treeAsync.when(
        data: (_) => switch (resolution) {
          ManualFolderResolution(ancestors: final ancestors, folder: final folder) =>
            ManualFolderView(folder: folder, ancestors: ancestors),
          ManualDocResolution(ancestors: final ancestors, doc: final doc) => ManualDocView(
            doc: doc,
            ancestors: ancestors,
          ),
          _ => Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                context.l10n.manualNodeNotFound,
                style: context.theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 56, color: context.theme.colorScheme.error),
                const SizedBox(height: 12),
                Text(
                  context.l10n.manualContentLoadError,
                  style: context.theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(manualTreeProvider),
                  child: Text(context.l10n.manualContentLoadRetry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
