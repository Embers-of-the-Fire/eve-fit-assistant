import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/explorer.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/components/list/search/type_search_field.dart";
import "package:eve_fit_assistant/components/list/search/type_searcher.dart";
import "package:eve_fit_assistant/components/skeleton.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/browse_data.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/details.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/sidebar.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/rows.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class ShipFitCreationSelector extends ConsumerStatefulWidget {
  const ShipFitCreationSelector({this.initialShipId, super.key});
  final int? initialShipId;

  @override
  ConsumerState<ShipFitCreationSelector> createState() => _ShipFitCreationSelectorState();
}

class _ShipFitCreationSelectorState extends ConsumerState<ShipFitCreationSelector> {
  final _searchController = TextEditingController();
  final _drafts = <int, String>{};
  late int? _selected = widget.initialShipId;
  late bool _linked = widget.initialShipId != null;
  late bool _inspecting = widget.initialShipId != null;
  bool _descending = false;
  Object? _namesKey;
  Future<Map<int, String>>? _names;
  final _explorerKey = GlobalKey();
  final _detailKey = GlobalKey();
  int _searchRevision = 0;
  final _expandedNodes = <EveSelectListRoot>{};
  var _history = <EveSelectListRoot>[];
  List<int>? _searchHits;
  TypeListDisplayVariant? _variant;
  RepoCollectionService? _dataCollection;
  TypeListDisplayVariant? _dataVariant;
  ShipBrowseData? _data;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ShipBrowseData _dataFor(RepoCollectionService collection, TypeListDisplayVariant variant) {
    final cached = _data;
    if (cached != null && identical(_dataCollection, collection) && _dataVariant == variant) {
      return cached;
    }
    final data = ShipBrowseData(collection, variant);
    if (_dataCollection == null && widget.initialShipId != null) {
      final id = widget.initialShipId!;
      final parent = data.parent(id);
      if (parent != null) {
        _history = data.pathTo(parent) ?? [data.root];
        _expandedNodes.addAll(_history);
      }
    }
    _dataCollection = collection;
    _dataVariant = variant;
    _data = data;
    _history = data.pathTo(_history.last) ?? [data.root];
    _expandedNodes.removeWhere((node) => data.pathTo(node) == null);
    return data;
  }

  void _openShip(int shipId) =>
      unawaited(context.router.push(FitCreationDetailsRoute(shipId: shipId)));

  void _onSearchResults(List<int>? hits) {
    if (mounted) setState(() => _searchHits = hits);
  }

  void _onCompactRootChanged(EveSelectListRoot node) {
    final data = _data;
    if (data == null) return;
    final path = data.pathTo(node) ?? [data.root];
    setState(() {
      _history = path;
      _expandedNodes.addAll(path.take(path.length - 1));
    });
  }

  void _selectScope(EveSelectListRoot node) {
    final path = _data?.pathTo(node);
    if (path == null) return;
    _searchController.clear();
    setState(() {
      _linked = false;
      _searchRevision++;
      _searchHits = null;
      _history = path;
      _expandedNodes.addAll(path);
      _inspecting = false;
    });
  }

  Widget _tree(ShipBrowseData data, {StateSetter? updateDialog}) {
    void update(VoidCallback change) {
      setState(change);
      updateDialog?.call(() {});
    }

    return ShipTreeSidebar(
      key: ObjectKey(data),
      data: data,
      selected: _searchHits == null ? _history.last : null,
      expanded: Set.unmodifiable(_expandedNodes),
      onCollapse: () => update(_expandedNodes.clear),
      onToggle: (node) => update(() {
        if (!_expandedNodes.remove(node)) _expandedNodes.add(node);
      }),
      onSelect: (node) {
        if (updateDialog != null) Navigator.of(context, rootNavigator: true).pop();
        _selectScope(node);
      },
    );
  }

  void _showTree(ShipBrowseData data) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          alignment: AlignmentDirectional.centerStart,
          insetPadding: const EdgeInsets.all(16),
          child: SizedBox(
            width: 350,
            child: StatefulBuilder(builder: (_, update) => _tree(data, updateDialog: update)),
          ),
        ),
      ),
    );
  }

  Widget _controls(ShipBrowseData data, int count, {required bool showTree}) {
    final l = context.l10n;
    Widget label(EveSelectListRoot node) =>
        node == data.root ? Text(l.shipAll) : shipGroupLabel(context, node);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!showTree)
                IconButton(
                  tooltip: l.shipGroups,
                  onPressed: () => _showTree(data),
                  icon: const Icon(Icons.account_tree_outlined),
                ),
              Expanded(
                child: ShipCollectionHeading(title: l.fitCreationPageShips, count: count),
              ),
              IconButton(
                tooltip:
                    "${l.typeDatabaseSortName} · ${_descending ? l.typeDatabaseSortAscending : l.typeDatabaseSortDescending}",
                onPressed: () => setState(() => _descending = !_descending),
                icon: Icon(_descending ? Icons.arrow_upward : Icons.sort),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_searchHits != null)
            Text(l.shipSearchScope)
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (index, node) in _history.indexed) ...[
                  if (index > 0) const Icon(Icons.chevron_right, size: 16),
                  if (index == _history.length - 1)
                    label(node)
                  else
                    TextButton(
                      key: ValueKey("fit-creation-breadcrumb-${shipBrowseNodeKey(node)}"),
                      onPressed: () => _selectScope(node),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: label(node),
                    ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _results(
    ShipBrowseData data,
    List<int> ids, {
    required int? selected,
    required Map<int, int> counts,
    required Map<int, String> matches,
    required bool showTree,
  }) {
    final l = context.l10n;
    return Explorer(
      key: _explorerKey,
      framed: false,
      collection: (_history.last, _searchHits, _descending),
      controls: _controls(data, ids.length, showTree: showTree),
      results: ids.isEmpty
          ? Center(child: Text(l.typeSearchNoResults))
          : ListView.builder(
              primary: false,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              itemCount: ids.length,
              itemBuilder: (context, index) {
                final id = ids[index];
                final colors = context.theme.colorScheme;
                return ListTile(
                  key: ValueKey(
                    _searchHits == null ? "fit-creation-type-$id" : "fit-creation-search-type-$id",
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  selected: id == selected,
                  selectedTileColor: colors.secondaryContainer,
                  selectedColor: colors.onSecondaryContainer,
                  leading: TypeDatabaseTypeIcon(typeId: id),
                  title: TypeNameText(typeId: id),
                  subtitle: matches[id] != null
                      ? Text(matches[id]!)
                      : TypeDatabaseTypeSubtitle(typeId: id, includeMarket: true),
                  trailing: counts[id] == null
                      ? null
                      : Text(
                          l.shipFitCount(count: counts[id]!),
                          style: context.theme.textTheme.bodySmall,
                        ),
                  onTap: () => setState(() {
                    _linked = false;
                    _selected = id;
                    _inspecting = true;
                  }),
                );
              },
            ),
    );
  }

  Widget _desktop(ShipBrowseData data, TypeListReturnBehavior behavior) {
    final l = context.l10n;
    final db = ref.watch(localizationDbServiceProvider).value;
    final locale = ref.watch(localeProvider).name;
    final namesKey = (db, locale, data);
    final all = data.ships(data.root);
    if (_namesKey != namesKey) {
      _namesKey = namesKey;
      _names = db?.localizedNames(
        all.map((id) => data.collection.getType(id)!.typeName.id),
        locale,
      );
    }
    final fits = ref.watch(fitRegistryManagerProvider).fits.values;
    final counts = <int, int>{};
    for (final fit in fits) {
      counts.update(fit.shipTypeId, (n) => n + 1, ifAbsent: () => 1);
    }
    return FutureBuilder<Map<int, String>>(
      future: _names,
      builder: (context, snapshot) {
        final names = snapshot.data ?? const <int, String>{};
        String name(int id) => names[data.collection.getType(id)!.typeName.id] ?? "";
        final query = _searchController.text.trim().toLowerCase();
        final matches = <int, String>{
          if (_searchHits != null)
            for (final f in fits)
              if (f.name.toLowerCase().contains(query)) f.shipTypeId: f.name,
        };
        final hits = _searchHits;
        final results = hits == null
            ? data.ships(_history.last)
            : {...hits, ...matches.keys}.where(all.contains);
        final ids = results.toList()
          ..sort((a, b) {
            final order = name(a).compareTo(name(b));
            return (_descending ? -1 : 1) * (order == 0 ? a.compareTo(b) : order);
          });
        // Deep links may refer to a hull outside the configured market tree.
        // Never substitute another hull for a specific link.
        final selected = _linked || ids.contains(_selected) ? _selected : ids.firstOrNull;
        final search = EveTypeSearchField(
          key: ValueKey((_searchRevision, _namesKey)),
          controller: _searchController,
          decoration: DesktopPane.decoration(context, l.shipSearch),
          searcher: LocalizationTypeSearcher.fromRef(ref).search,
          onResults: (hits) {
            if (!mounted) return;
            setState(() {
              _linked = false;
              _searchHits = hits;
              _inspecting = false;
            });
          },
        );
        return LayoutBuilder(
          builder: (context, bounds) {
            final width = bounds.maxWidth - 16;
            final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0);
            final showTree = width >= 1020 * scale;
            final split = width >= 740 * scale;
            final inspecting = !split && _inspecting && selected != null;
            final canPop =
                DestinationScope.maybeOf(context)?.active == false ||
                !inspecting &&
                    (_searchHits != null ||
                        behavior == TypeListReturnBehavior.exit ||
                        _history.length <= 1);
            void back() => setState(() => _inspecting = false);
            final explorer = _results(
              data,
              ids,
              selected: selected,
              counts: counts,
              matches: matches,
              showTree: showTree,
            );
            final detail = selected == null
                ? null
                : KeyedSubtree(
                    key: _detailKey,
                    child: ShipFitDetails(
                      key: ValueKey(selected),
                      shipId: selected,
                      drafts: _drafts,
                      onBack: split ? null : back,
                    ),
                  );
            final alongside = split && detail != null;
            return PopScope(
              canPop: canPop,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop || canPop) return;
                if (inspecting) {
                  back();
                } else {
                  _selectScope(_history[_history.length - 2]);
                }
              },
              child: DesktopPane(
                title: l.frontPageTitleFitting,
                search: search,
                scope: showTree
                    ? SizedBox(width: (width * .23).clamp(255.0, 340.0), child: _tree(data))
                    : null,
                collection: alongside
                    ? SizedBox(
                        width: showTree
                            ? (width * .26).clamp(285.0, 400.0)
                            : (width * .36).clamp(280.0, 385.0),
                        child: explorer,
                      )
                    : null,
                child: alongside || inspecting ? detail! : explorer,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCompact(EveSelectListRoot root) => EveSelectList(
    enableSearch: true,
    root: root,
    initialPath: List.unmodifiable(_history),
    searchController: _searchController,
    initialSearchHits: _searchHits,
    onSearchResults: _onSearchResults,
    onRootChanged: _onCompactRootChanged,
    shallPopToSelect: (node) => node is EveSelectListRootType,
    onSelect: (node) => switch (node) {
      EveSelectListRootType(:final typeId) => _openShip(typeId),
      _ => null,
    },
  );

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final variant = ref.watch(
      appSettingServiceProvider.select((setting) => setting.shipSelectListDisplayVariant),
    );
    final returnBehavior = ref.watch(
      appSettingServiceProvider.select((setting) => setting.typeListReturnBehavior),
    );
    final root = ShipBrowseData.rootFor(variant);
    if (_variant != variant) {
      _variant = variant;
      _history = [root];
      _expandedNodes.clear();
      _data = null;
    } else if (_history.isEmpty) {
      _history = [root];
    }
    final collection = ref.watch(repoCollectionProvider);
    if (!tokens.wide && widget.initialShipId != null) {
      return ShipFitDetails(shipId: _selected ?? widget.initialShipId!, drafts: _drafts);
    }
    final data = collection == null ? null : _dataFor(collection, variant);
    final loading = ref.watch(
      dataReadinessProvider.select((state) => state is DataReadinessLoading),
    );
    if (tokens.wide) {
      if (data == null) {
        return DesktopPane(
          title: loc.frontPageTitleFitting,
          child: loading ? const SelectListSkeleton() : const SizedBox.shrink(),
        );
      }
      return Material(
        color: context.theme.colorScheme.surface,
        child: _desktop(data, returnBehavior),
      );
    }
    return ViewportWorkspace(
      title: loc.fitCreationPageTitle,
      returnLabel: Text(loc.frontPageTitleFitting),
      child: _buildCompact(root),
    );
  }
}
