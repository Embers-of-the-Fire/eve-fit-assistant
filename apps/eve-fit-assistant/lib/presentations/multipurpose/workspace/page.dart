import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/pages/workspace/data_update_banner.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeWorkspacePage extends ConsumerStatefulWidget {
  const MultipurposeWorkspacePage({this.tools, this.recent = const [], super.key});

  final WorkspaceGroups? tools;
  final List<String> recent;

  @override
  ConsumerState<MultipurposeWorkspacePage> createState() => _WorkspaceState();
}

class _WorkspaceState extends ConsumerState<MultipurposeWorkspacePage>
    with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final tools = widget.tools ?? workspaceTools(context, ref);
    final query = _search.text.trim().toLowerCase();
    final groups = <String, List<WorkspaceEntry>>{};
    for (final group in tools.entries) {
      final matches = group.value
          .where(
            (tool) => "${group.key} ${tool.title} ${tool.hint ?? ""}".toLowerCase().contains(query),
          )
          .toList();
      if (matches.isNotEmpty) groups[group.key] = matches;
    }
    if (query.isEmpty && widget.recent.isNotEmpty) {
      final available = {
        for (final tool in tools.values.expand((entries) => entries)) tool.routeName: tool,
      };
      final recent = widget.recent.map((name) => available[name]).nonNulls.toList();
      if (recent.isNotEmpty) groups[loc.workspaceRecent] = recent;
    }
    final clear = IconButton(
      tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
      onPressed: () => setState(_search.clear),
      icon: const Icon(Icons.clear),
    );
    final search = !tokens.wide
        ? SearchBar(
            controller: _search,
            hintText: loc.workspaceSearch,
            leading: const Icon(Icons.search),
            trailing: _search.text.isEmpty ? null : [clear],
            onChanged: (_) => setState(() {}),
          )
        : TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            style: tokens.body,
            decoration: InputDecoration(
              hintText: loc.workspaceSearch,
              hintStyle: tokens.body.copyWith(color: tokens.secondaryText),
              filled: true,
              fillColor: tokens.panel,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty ? null : clear,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                borderSide: BorderSide(color: tokens.control),
              ),
              border: const OutlineInputBorder(),
            ),
          );
    return _Directory(
      title: loc.workspaceHome,
      search: search,
      groups: groups,
      recentLabel: loc.workspaceRecent,
    );
  }
}

class CommunityPage extends StatelessWidget {
  const CommunityPage({required this.unread, super.key});
  final int unread;

  @override
  Widget build(BuildContext context) => _Directory(
    title: context.l10n.workspaceCommunityTitle,
    groups: communityLinks(context, unread),
  );
}

class _Directory extends StatelessWidget {
  const _Directory({required this.title, required this.groups, this.search, this.recentLabel});

  final String title;
  final WorkspaceGroups groups;
  final Widget? search;
  final String? recentLabel;

  List<ConfigListTile> _tiles(MapEntry<String, List<WorkspaceEntry>> group) {
    final recent = group.key == recentLabel;
    return [
      ConfigListTile.title(group.key),
      for (final entry in group.value)
        ConfigListTile.item(
          title: entry.title,
          subtitle: recent ? null : entry.hint,
          icon: Icon(recent ? Icons.history : entry.icon),
          count: entry.count,
          onTap: entry.open,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    if (!t.wide) {
      return SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (search != null) ...[
              const DataUpdateBanner(),
              Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: search),
            ],
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.l10n.workspaceNoResults, textAlign: TextAlign.center),
              ),
            for (final group in groups.entries) ..._tiles(group),
          ],
        ),
      );
    }
    final heading = Semantics(header: true, child: Text(title, style: t.pageTitle));
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        children: [
          if (search != null) const DataUpdateBanner(),
          FractionallySizedBox(
            widthFactor: .90,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
                    final split = width >= 2 * 290 * textScale.clamp(1, 3) + t.panelGap;
                    return Padding(
                      padding: EdgeInsets.only(top: t.topInset, bottom: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (split && search != null)
                            Row(
                              children: [
                                Expanded(child: heading),
                                SizedBox(width: 290, child: search),
                              ],
                            )
                          else ...[
                            heading,
                            if (search != null) ...[const SizedBox(height: 14), search!],
                          ],
                          SizedBox(height: t.sectionGap),
                          if (groups.isEmpty)
                            Text(context.l10n.workspaceNoResults, style: t.body)
                          else
                            Wrap(
                              spacing: t.panelGap,
                              runSpacing: t.panelGap,
                              children: [
                                for (final group in groups.entries)
                                  SizedBox(
                                    width: split ? (width - t.panelGap) / 2 : width,
                                    child: ConfigListPanel(_tiles(group)),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
