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
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/rows.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/sidebar.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class ShipFitCreationSelector extends ConsumerStatefulWidget {
  const ShipFitCreationSelector({super.key});

  @override
  ConsumerState<ShipFitCreationSelector> createState() => _ShipFitCreationSelectorState();
}

class _ShipFitCreationSelectorState extends ConsumerState<ShipFitCreationSelector> {
  final _searchController = TextEditingController();
  final _searchKey = GlobalKey();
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

  void _selectScope(EveSelectListRoot node, {bool descend = false}) {
    final data = _data;
    if (data == null) return;
    final selectedPath = data.pathTo(node);
    if (selectedPath == null) return;
    final path = List<EveSelectListRoot>.of(selectedPath);
    if (descend) {
      var current = path.last;
      while (true) {
        final children = data.children(current);
        if (children.length != 1 || children.single is EveSelectListRootType) break;
        current = children.single;
        path.add(current);
      }
    }
    setState(() {
      _history = path;
      _expandedNodes.addAll(path.take(path.length - 1));
    });
  }

  void _setNodeExpanded(EveSelectListRoot node, {required bool expanded}) {
    if (_expandedNodes.contains(node) == expanded) return;
    setState(() {
      if (expanded) {
        _expandedNodes.add(node);
      } else {
        _expandedNodes.remove(node);
      }
    });
  }

  void _selectBreadcrumb(int index) {
    if (index == _history.length - 1) {
      if (_history.length > 1) setState(() => _history = [_history.first]);
      return;
    }
    if (index < 0 || index >= _history.length) return;
    setState(() => _history = _history.sublist(0, index + 1));
  }

  Widget _displayNode(EveSelectListRoot node) => node.when(
    category: (id) => CategoryNameText(categoryId: id),
    group: (id) => GroupNameText(groupId: id),
    marketGroup: (id) => MarketGroupNameText(marketGroupId: id),
    type: (id) => TypeNameText(typeId: id),
  );

  Widget _typeRow(int typeId, {Key? key}) =>
      ShipCreationTypeRow(key: key, typeId: typeId, onTap: () => _openShip(typeId));

  Widget _emptyResults() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        context.l10n.typeSearchNoResults,
        style: EfaTokens.of(context).support,
        textAlign: TextAlign.center,
      ),
    ),
  );

  Widget _wideResults(ShipBrowseData data) {
    final searchHits = _searchHits;
    if (searchHits != null) {
      final types = data.search(searchHits);
      if (types.isEmpty) return _emptyResults();
      return ExplorerList(
        key: const ValueKey("fit-creation-wide-search-list"),
        itemCount: types.length,
        itemBuilder: (context, index) =>
            _typeRow(types[index], key: ValueKey("fit-creation-search-type-${types[index]}")),
      );
    }
    final children = data.children(_history.last);
    if (children.isEmpty) return _emptyResults();
    return ExplorerList(
      key: const ValueKey("fit-creation-wide-browse-list"),
      itemCount: children.length,
      itemBuilder: (context, index) {
        final node = children[index];
        return node.when(
          category: (id) => ShipCreationCategoryRow(
            key: ValueKey("fit-creation-category-$id"),
            categoryId: id,
            onTap: () => _selectScope(node, descend: true),
          ),
          group: (id) => ShipCreationGroupRow(
            key: ValueKey("fit-creation-group-$id"),
            groupId: id,
            onTap: () => _selectScope(node, descend: true),
          ),
          marketGroup: (id) => ShipCreationMarketGroupRow(
            key: ValueKey("fit-creation-market-group-$id"),
            marketGroupId: id,
            onTap: () => _selectScope(node, descend: true),
          ),
          type: (id) => _typeRow(id, key: ValueKey("fit-creation-type-$id")),
        );
      },
    );
  }

  Widget _wideBreadcrumbs() {
    final tokens = EfaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (index, node) in _history.indexed) ...[
                if (index > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.chevron_right, size: 16, color: tokens.control),
                  ),
                InkWell(
                  key: ValueKey("fit-creation-breadcrumb-${shipBrowseNodeKey(node)}"),
                  onTap: () => _selectBreadcrumb(index),
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: DefaultTextStyle(
                      style: tokens.support.copyWith(
                        color: index == _history.length - 1
                            ? tokens.primaryText
                            : tokens.secondaryText,
                        fontWeight: index == _history.length - 1
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      child: _displayNode(node),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _wideSearch() {
    final tokens = EfaTokens.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
      borderSide: BorderSide(color: tokens.control),
    );
    return EveTypeSearchField(
      key: _searchKey,
      controller: _searchController,
      searcher: LocalizationTypeSearcher.fromRef(ref).search,
      onResults: _onSearchResults,
      style: tokens.body,
      decoration: InputDecoration(
        isDense: true,
        hintText: context.l10n.typeSearchHint,
        hintStyle: tokens.body.copyWith(color: tokens.secondaryText),
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: tokens.panel,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: tokens.accent)),
      ),
    );
  }

  Widget _buildWide(ShipBrowseData data, TypeListReturnBehavior returnBehavior) {
    final canPop =
        _searchHits != null ||
        returnBehavior == TypeListReturnBehavior.exit ||
        _history.length <= 1;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || canPop || _history.length <= 1) return;
        setState(() => _history = List.of(_history)..removeLast());
      },
      child: Explorer(
        collection: (data, _history, _searchHits),
        scope: ShipTreeSidebar(
          key: ObjectKey(data),
          data: data,
          selectedNode: _history.last,
          expandedNodes: Set.unmodifiable(_expandedNodes),
          onSelect: _selectScope,
          onExpansionChanged: _setNodeExpanded,
        ),
        controls: _wideBreadcrumbs(),
        results: _wideResults(data),
      ),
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
    final data = collection == null ? null : _dataFor(collection, variant);
    final loading = ref.watch(
      dataReadinessProvider.select((state) => state is DataReadinessLoading),
    );
    return ViewportWorkspace(
      title: loc.fitCreationPageTitle,
      returnLabel: Text(loc.frontPageTitleFitting),
      toolbar: tokens.wide && data != null ? _wideSearch() : null,
      child: switch ((tokens.wide, data)) {
        (true, final data?) => _buildWide(data, returnBehavior),
        (true, null) when loading => const SelectListSkeleton(),
        (true, null) => const SizedBox.shrink(),
        (false, _) => _buildCompact(root),
      },
    );
  }
}
