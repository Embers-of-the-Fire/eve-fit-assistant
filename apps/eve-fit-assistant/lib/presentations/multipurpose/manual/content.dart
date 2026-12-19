import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/features/deeplink/deeplink.dart";
import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

const double manualSideColumnWidth = 290;

IconData chapterIcon(String id) => switch (id) {
  "getting-started" => Icons.rocket_launch_outlined,
  "fitting" => Icons.tune,
  "characters" => Icons.person_outline,
  "sharing" => Icons.swap_horiz,
  "data" => Icons.storage_outlined,
  "settings" => Icons.settings_outlined,
  "pages" => Icons.web_outlined,
  "reference" => Icons.book_outlined,
  _ => Icons.folder_outlined,
};

void openManualEntry(BuildContext context, String id) =>
    unawaited(context.router.pushPath(id.isEmpty ? "/manual" : "/manual/$id"));

class ManualDestination extends StatelessWidget {
  const ManualDestination({
    required this.id,
    required this.title,
    required this.selected,
    this.icon,
    super.key,
  });
  final String id;
  final String title;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        minLeadingWidth: 20,
        horizontalTitleGap: 12,
        minTileHeight: 44,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EfaTokens.controlRadius)),
        selected: selected,
        selectedColor: t.accent,
        selectedTileColor: t.selected,
        hoverColor: t.hover,
        textColor: t.navigationText,
        iconColor: t.navigationText,
        leading: icon == null ? null : Icon(icon, size: 20),
        title: Text(title),
        titleTextStyle: t.support,
        onTap: () => openManualEntry(context, id),
      ),
    );
  }
}

typedef _Entry = ({String id, String title, String? summary, IconData icon, int order});

List<_Entry> _entries(ManualFolderEntry folder, String locale) {
  final entries = [
    for (final child in folder.folders)
      (
        id: child.id,
        title: child.resolveName(locale) ?? child.id,
        summary: child.resolveDescription(locale),
        icon: chapterIcon(child.id),
        order: child.order,
      ),
    for (final doc in folder.docs)
      (
        id: doc.id,
        title: doc.resolveLocalization(locale)?.data.title ?? doc.id,
        summary: doc.resolveLocalization(locale)?.data.summary,
        icon: Icons.article_outlined,
        order: doc.order,
      ),
  ];
  return entries..sort((a, b) => a.order.compareTo(b.order));
}

class ManualDirectory extends StatelessWidget {
  const ManualDirectory({required this.folder, super.key});
  final ManualFolderEntry folder;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final entries = _entries(folder, context.locale.toString());
    if (entries.isEmpty) return Center(child: Text(context.l10n.manualEmpty));
    final tiles = [
      for (final entry in entries)
        ConfigListTile.item(
          fillCell: t.wide,
          title: entry.title,
          subtitle: entry.summary?.isEmpty == true ? null : entry.summary,
          icon: Icon(entry.icon),
          onTap: () => openManualEntry(context, entry.id),
        ),
    ];
    if (!t.wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: tiles);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 44 * MediaQuery.textScalerOf(context).scale(14)) {
          return ConfigListPanel(tiles);
        }
        return ConfigListPanel([
          for (var i = 0; i < tiles.length; i += 2)
            ConfigListTile.custom(
              Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
                children: [
                  TableRow(
                    children: [
                      tiles[i],
                      if (i + 1 < tiles.length) tiles[i + 1] else const SizedBox.shrink(),
                    ],
                  ),
                ],
              ),
            ),
        ]);
      },
    );
  }
}

class ManualArticle extends ConsumerWidget {
  const ManualArticle({required this.doc, required this.parent, super.key});
  final ManualDocEntry doc;
  final ManualFolderEntry parent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = context.locale.toString();
    final data = doc.resolveLocalization(locale)?.data;
    final missing = Center(child: Text(context.l10n.manualDocNotFound));
    if (data == null) return missing;
    final provider = manualContentProvider(data.contentFile);
    final t = EfaTokens.of(context);
    return ref
        .watch(provider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => ManualRetry(onRetry: () => ref.invalidate(provider)),
          data: (content) {
            if (content == null || content.isEmpty) return missing;
            // Older entries may still include the page title in their Markdown.
            final body = content.replaceFirst(
              RegExp(r"^\s*# +" + RegExp.escape(data.title) + r"[ \t]*\r?\n"),
              "",
            );
            final markdown = Padding(
              padding: t.wide ? t.panelPadding : const EdgeInsets.all(16),
              child: MarkdownBody(
                data: body,
                softLineBreak: true,
                styleSheet: t.wide
                    ? MarkdownStyleSheet(
                        p: t.body,
                        h2: t.sectionTitle,
                        a: TextStyle(color: t.accent),
                      )
                    : null,
                onTapLink: (text, href, title) {
                  if (href == null) return;
                  unawaited(
                    ref
                        .read(appLinkHandlerProvider)
                        .open(
                          context,
                          href,
                          basePath: parent.id.isEmpty ? "/manual" : "/manual/${parent.id}",
                        ),
                  );
                },
              ),
            );
            if (!t.wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: Semantics(
                      header: true,
                      child: Text(data.title, style: context.theme.textTheme.headlineSmall),
                    ),
                  ),
                  markdown,
                ],
              );
            }
            final article = ConsolePanel(child: markdown);
            return LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 54 * MediaQuery.textScalerOf(context).scale(14)) {
                  return article;
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: article),
                    SizedBox(width: t.panelGap),
                    SizedBox(
                      width: manualSideColumnWidth,
                      child: ConfigListPanel([
                        ConfigListTile.title(
                          parent.resolveName(locale) ?? context.l10n.manualContents,
                        ),
                        ConfigListTile.custom(
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              children: [
                                for (final entry in _entries(parent, locale))
                                  ManualDestination(
                                    id: entry.id,
                                    title: entry.title,
                                    selected: entry.id == doc.id,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ],
                );
              },
            );
          },
        );
  }
}

class ManualRetry extends StatelessWidget {
  const ManualRetry({required this.onRetry, super.key});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(context.l10n.manualContentLoadError),
      TextButton(onPressed: onRetry, child: Text(context.l10n.manualContentLoadRetry)),
    ],
  );
}
