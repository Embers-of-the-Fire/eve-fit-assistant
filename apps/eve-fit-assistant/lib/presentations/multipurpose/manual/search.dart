import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:eve_fit_assistant/pages/manual/highlight.dart";
import "package:eve_fit_assistant/presentations/multipurpose/manual/content.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class ManualSearchField extends StatelessWidget {
  const ManualSearchField({required this.controller, required this.onChanged, super.key});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final clear = ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => value.text.isEmpty
          ? const SizedBox.shrink()
          : IconButton(
              tooltip: context.l10n.manualSearchClear,
              icon: const Icon(Icons.clear),
              onPressed: () {
                controller.clear();
                onChanged("");
              },
            ),
    );
    final hint = context.l10n.manualSearchHint;
    if (!t.wide) {
      return SearchBar(
        controller: controller,
        onChanged: onChanged,
        hintText: hint,
        leading: const Icon(Icons.search),
        trailing: [clear],
      );
    }
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: t.body,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: clear,
        filled: true,
        fillColor: t.panel,
        isDense: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
          borderSide: BorderSide(color: t.control),
        ),
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class ManualResults extends ConsumerStatefulWidget {
  const ManualResults({
    required this.query,
    required this.locale,
    required this.root,
    required super.key,
  });
  final String query;
  final String locale;
  final ManualFolderEntry root;

  @override
  ConsumerState<ManualResults> createState() => _ResultsState();
}

class _ResultsState extends ConsumerState<ManualResults> {
  late final _hits = _search(widget.query, widget.locale);

  Future<List<ManualSearchResult>> _search(String query, String locale) async {
    final service = await ref.read(manualSearchServiceProvider.future);
    return service.search(query, locale);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _hits,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text(context.l10n.manualSearchUnavailable));
      final results = snapshot.data;
      if (results == null) return const Center(child: CircularProgressIndicator());
      if (results.isEmpty) return Center(child: Text(context.l10n.manualSearchNoResults));
      final rows = [for (final hit in results) ConfigListTile.custom(_tile(context, hit))];
      return EfaTokens.of(context).wide ? ConfigListPanel(rows) : Column(children: rows);
    },
  );

  Widget _tile(BuildContext context, ManualSearchResult hit) {
    final highlight = TextStyle(
      color: context.theme.colorScheme.primary,
      fontWeight: FontWeight.bold,
    );
    final node = resolveManualPath(widget.root, hit.docId);
    final trail = node is ManualDocResolution
        ? node.ancestors.map((folder) => folder.resolveName(widget.locale) ?? folder.id).join(" / ")
        : "";
    return ListTile(
      leading: const Icon(Icons.article_outlined),
      title: Text.rich(highlightedManualText(hit.title, hit.titleRanges, highlight)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (trail.isNotEmpty) Text(trail, style: context.theme.textTheme.bodySmall),
          if (hit.snippet.text.isNotEmpty)
            Text.rich(highlightedManualText(hit.snippet.text, hit.snippet.ranges, highlight)),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => openManualEntry(context, hit.docId),
    );
  }
}
