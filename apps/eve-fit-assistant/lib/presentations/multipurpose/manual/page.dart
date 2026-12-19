import "dart:async";

import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:eve_fit_assistant/pages/manual/breadcrumb.dart";
import "package:eve_fit_assistant/pages/manual/doc_actions.dart";
import "package:eve_fit_assistant/pages/manual/feedback_page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/manual/content.dart";
import "package:eve_fit_assistant/presentations/multipurpose/manual/search.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeManualPage extends ConsumerStatefulWidget {
  const MultipurposeManualPage({this.path = "", super.key});
  final String path;

  @override
  ConsumerState<MultipurposeManualPage> createState() => _ManualState();
}

class _ManualState extends ConsumerState<MultipurposeManualPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = "";

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _change(String value) {
    _debounce?.cancel();
    final query = normalizeSearchText(value);
    if (query.isEmpty) {
      setState(() => _query = "");
    } else {
      _debounce = Timer(const Duration(milliseconds: 250), () => setState(() => _query = query));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tree = ref.watch(manualTreeProvider);
    final root = tree.value;
    final loc = context.l10n;
    final locale = context.locale.toString();
    final node = root == null ? null : resolveManualPath(root, widget.path);
    final title = _query.isNotEmpty
        ? loc.manualResults
        : switch (node) {
            ManualFolderResolution(:final folder) =>
              folder.resolveName(locale) ?? loc.manualPageTitle,
            ManualDocResolution(:final doc) =>
              doc.resolveLocalization(locale)?.data.title ?? doc.id,
            _ => loc.manualPageTitle,
          };
    final ancestors = switch (node) {
      ManualFolderResolution(:final ancestors) => ancestors,
      ManualDocResolution(:final ancestors) => ancestors,
      _ => const <ManualFolderEntry>[],
    };
    return _Frame(
      root: root,
      path: widget.path,
      title: title,
      ancestors: _query.isEmpty ? ancestors : const [],
      actions: [
        if (node is ManualDocResolution && _query.isEmpty)
          ...manualDocActions(
            context,
            node.doc,
            labeled:
                MediaQuery.sizeOf(context).width >= 76 * MediaQuery.textScalerOf(context).scale(14),
          ),
        const ManualQuestionAction(),
      ],
      search: ManualSearchField(controller: _controller, onChanged: _change),
      child: tree.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ManualRetry(onRetry: () => ref.invalidate(manualTreeProvider)),
        data: (root) => _query.isNotEmpty
            ? ManualResults(
                key: ValueKey((_query, locale)),
                query: _query,
                locale: locale,
                root: root,
              )
            : switch (node) {
                ManualFolderResolution(:final folder) => ManualDirectory(folder: folder),
                ManualDocResolution(:final doc) => ManualArticle(
                  doc: doc,
                  parent: ancestors.lastOrNull ?? root,
                ),
                _ => Text(loc.manualNodeNotFound),
              },
      ),
    );
  }
}

Widget buildMultipurposeManualFeedback(
  BuildContext context,
  String title,
  String? docId,
  Widget? reportedPage,
  Widget fields,
  Widget submit,
) => Consumer(
  builder: (context, ref, _) {
    final root = ref.watch(manualTreeProvider).value;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reportedPage != null) ...[
          ConfigListTile.title(context.l10n.manualFeedbackReportedPage),
          reportedPage,
        ],
        Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 0), child: fields),
        submit,
      ],
    );
    return _Frame(
      root: root,
      path: docId ?? "",
      title: title,
      ancestors: root == null || docId == null
          ? const []
          : switch (resolveManualPath(root, docId)) {
              ManualDocResolution(:final ancestors) => ancestors,
              _ => const [],
            },
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: EfaTokens.of(context).wide ? ConsolePanel(child: form) : form,
        ),
      ),
    );
  },
);

class _Frame extends StatelessWidget {
  const _Frame({
    required this.root,
    required this.path,
    required this.title,
    required this.ancestors,
    required this.child,
    this.actions,
    this.search,
  });
  final ManualFolderEntry? root;
  final String path;
  final String title;
  final List<ManualFolderEntry> ancestors;
  final List<Widget>? actions;
  final Widget? search;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final heading = Semantics(header: true, child: Text(title, style: t.pageTitle));
    final layout = Layout(
      title: title,
      titleWidget: t.wide
          ? ManualBreadcrumb(
              ancestors: ancestors,
              inToolbar: true,
              currentLabel: title == context.l10n.manualPageTitle ? null : title,
            )
          : null,
      actions: actions,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = t.wide
              ? (constraints.maxWidth * .9).clamp(0.0, 1100.0)
              : constraints.maxWidth;
          final split = t.wide && width >= 44 * MediaQuery.textScalerOf(context).scale(14);
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              (constraints.maxWidth - width) / 2,
              t.wide ? t.topInset : 0,
              (constraints.maxWidth - width) / 2,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (split && search != null)
                  Row(
                    children: [
                      Expanded(child: heading),
                      SizedBox(width: t.panelGap),
                      SizedBox(width: manualSideColumnWidth, child: search),
                    ],
                  )
                else ...[
                  if (t.wide) heading,
                  if (search != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(t.wide ? 0 : 16, 16, t.wide ? 0 : 16, 0),
                      child: search,
                    ),
                ],
                if (t.wide) const SizedBox(height: 24),
                child,
              ],
            ),
          );
        },
      ),
    );
    if (!t.wide) return layout;
    final chapters = [...?root?.folders]..sort((a, b) => a.order.compareTo(b.order));
    return Row(
      children: [
        SizedBox(
          width: 214,
          child: NavigationDrawer(
            elevation: 0,
            backgroundColor: t.navigation,
            children: [
              ListTile(
                leading: Icon(Icons.menu_book_outlined, color: t.accent),
                title: Text("EFA", style: t.sectionTitle),
              ),
              const Divider(height: 1),
              ManualDestination(
                id: "",
                title: context.l10n.manualPageTitle,
                icon: Icons.menu_book_outlined,
                selected: path.isEmpty && search != null,
              ),
              ConfigListTile.title(context.l10n.manualChapters),
              for (final chapter in chapters)
                ManualDestination(
                  id: chapter.id,
                  title: chapter.resolveName(context.locale.toString()) ?? chapter.id,
                  icon: chapterIcon(chapter.id),
                  selected: chapter.id == path.split("/").first,
                ),
            ],
          ),
        ),
        VerticalDivider(width: 1, color: t.border),
        Expanded(child: layout),
      ],
    );
  }
}
