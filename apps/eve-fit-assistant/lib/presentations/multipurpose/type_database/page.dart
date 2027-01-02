import "dart:async";

import "package:efa_proto/types.pb.dart" as pb;
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/explorer.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/components/list/meta_filter_bar.dart";
import "package:eve_fit_assistant/components/list/search/type_search_field.dart";
import "package:eve_fit_assistant/components/list/search/type_searcher.dart";
import "package:eve_fit_assistant/components/skeleton.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/pages/type-list/controls.dart";
import "package:eve_fit_assistant/pages/type-list/type_database_controller.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/item_detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/browse_data.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/rows.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/sidebar.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeTypeDatabasePage extends ConsumerStatefulWidget {
  const MultipurposeTypeDatabasePage({super.key});

  @override
  ConsumerState<MultipurposeTypeDatabasePage> createState() => _MultipurposeTypeDatabasePageState();
}

class _MultipurposeTypeDatabasePageState extends ConsumerState<MultipurposeTypeDatabasePage> {
  late final TypeDatabaseController _controller;
  final _searchController = TextEditingController();
  final _searchKey = GlobalKey();
  final _explorerKey = GlobalKey();
  final _detailKey = GlobalKey();
  int? _itemId;
  FocusNode? _returnFocus;
  var _compactBrowserKey = UniqueKey();
  final _expandedCategories = <int>{};
  int? _selectedGroupId;
  RepoCollectionService? _dataCollection;
  TypeDatabaseBrowseData? _data;
  List<pb.Type>? _flatResults;

  @override
  void initState() {
    super.initState();
    _controller = TypeDatabaseController(
      readCollection: () => ref.read(repoCollectionProvider),
      openLocalizationDb: () => ref.read(localizationDbServiceProvider.future),
      readLocale: () => ref.read(localeProvider).name,
    )..addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    _flatResults = null;
    if (mounted) setState(() => _itemId = null);
  }

  void _inspect(int id) {
    recordItemOpen(context, id, origin: context.l10n.typeDatabaseTitle);
    _returnFocus = FocusManager.instance.primaryFocus;
    setState(() => _itemId = id);
  }

  void _back() {
    setState(() => _itemId = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _returnFocus?.context != null) _returnFocus?.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  TypeDatabaseBrowseData _dataFor(RepoCollectionService collection) {
    final cached = _data;
    if (cached != null && identical(_dataCollection, collection)) return cached;
    final data = TypeDatabaseBrowseData(collection);
    _flatResults = null;
    _dataCollection = collection;
    _data = data;
    return data;
  }

  void _selectCategory(int? categoryId) {
    setState(() {
      // Explicitly reselecting the same category also resets the nested history.
      _compactBrowserKey = UniqueKey();
      _selectedGroupId = null;
      if (categoryId != null) _expandedCategories.add(categoryId);
    });
    _controller.setCategory(categoryId);
  }

  void _selectGroup(int groupId) {
    final group = _dataCollection?.getGroup(groupId);
    if (group == null) return;
    setState(() {
      _selectedGroupId = groupId;
      _expandedCategories.add(group.categoryId);
    });
    _controller.setCategory(group.categoryId);
  }

  void _selectCurrentCategory() => setState(() => _selectedGroupId = null);

  void _setCategoryExpanded(int id, {required bool expanded}) {
    if (_expandedCategories.contains(id) == expanded) return;
    setState(() {
      if (expanded) {
        _expandedCategories.add(id);
      } else {
        _expandedCategories.remove(id);
      }
    });
  }

  Widget _search(EfaTokens tokens) {
    final loc = context.l10n;
    final compact = !tokens.wide;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide.none,
    );
    return EveTypeSearchField(
      key: _searchKey,
      controller: _searchController,
      searcher: LocalizationTypeSearcher.fromRef(ref).search,
      style: compact ? null : tokens.body,
      onResults: _controller.setSearchHits,
      decoration: !compact
          ? DesktopPane.decoration(context, loc.typeSearchHint)
          : InputDecoration(
              isDense: true,
              hintText: loc.typeSearchHint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: context.theme.colorScheme.surfaceContainerHigh,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: border,
              enabledBorder: border,
              focusedBorder: border,
            ),
    );
  }

  Widget _metaFilters() => MetaFilterBar(
    filter: _controller.metaFilter,
    onChanged: _controller.setMetaFilter,
    preferChips: true,
  );

  Widget _buildEmpty({required bool wide}) {
    final theme = context.theme;
    if (wide) {
      return Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off, color: theme.colorScheme.onSurfaceVariant, size: 32),
              const SizedBox(height: 12),
              Text(
                context.l10n.typeSearchNoResults,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (!_controller.metaFilter.isAll)
                TextButton(
                  onPressed: () => _controller.setMetaFilter(_controller.metaFilter.toggleAll()),
                  child: Text(context.l10n.typeDatabaseClearFilters),
                ),
              if (_controller.categoryId != null)
                TextButton(
                  onPressed: () => _selectCategory(null),
                  child: Text(context.l10n.typeDatabaseCategoryAll),
                ),
            ],
          ),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.typeSearchNoResults,
          style: theme.textTheme.titleMedium?.copyWith(
            color: context.theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _compactFlat(RepoCollectionService collection) {
    if (_controller.awaitingSortNames) return const SelectListSkeleton();
    final types = _flatResults ??= _controller.sortedTypes(collection);
    if (types.isEmpty) return _buildEmpty(wide: false);
    return ExplorerList(
      key: const ValueKey("type-database-compact-flat-list"),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: types.length,
      itemBuilder: (context, index) {
        final type = types[index];
        return TypeDatabaseCompactTypeTile(
          key: ValueKey("type-database-compact-type-${type.typeId}"),
          typeId: type.typeId,
        );
      },
    );
  }

  Widget _buildCompactBrowse(BuildContext context, RepoCollectionService collection) {
    if (_controller.isFlatMode) return _compactFlat(collection);
    final categoryId = _controller.categoryId;
    if (categoryId == null) {
      final data = _dataFor(collection);
      return ExplorerList(
        key: const ValueKey("type-database-compact-category-list"),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: data.categories.length,
        itemBuilder: (context, index) => CategoryListTile(
          key: ValueKey("type-database-compact-category-${data.categories[index].categoryId}"),
          categoryId: data.categories[index].categoryId,
          fallbackLeading: const Icon(Icons.list),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _selectCategory(data.categories[index].categoryId),
        ),
      );
    }
    final groupId = _selectedGroupId;
    return EveSelectList(
      key: _compactBrowserKey,
      listBuilder: ExplorerList.new,
      root: EveSelectListRoot.category(categoryId: categoryId),
      initialChild: groupId == null ? null : EveSelectListRoot.group(groupId: groupId),
      onRootChanged: (node) {
        setState(() => _selectedGroupId = node is EveSelectListRootGroup ? node.groupId : null);
      },
      validator: (node) => switch (node) {
        EveSelectListRootType(:final typeId) => switch (collection.getType(typeId)) {
          final type? => _controller.metaFilter.passes(type),
          _ => false,
        },
        _ => true,
      },
      shallPopToSelect: (node) => node is EveSelectListRootType,
      typeSubtitle: (typeId) => TypeDatabaseTypeSubtitle(typeId: typeId, includeMeta: true),
      onSelect: (node) => switch (node) {
        EveSelectListRootType(:final typeId) => unawaited(
          showItemDetailPage(context, typeId: typeId),
        ),
        _ => null,
      },
    );
  }

  Widget _buildWideBrowse(TypeDatabaseBrowseData data, List<pb.Type>? types) {
    if (_controller.awaitingSortNames) return const SelectListSkeleton();
    if (types != null) {
      if (types.isEmpty) return _buildEmpty(wide: true);
      return ExplorerList(
        key: ValueKey(
          _controller.isFlatMode ? "type-database-wide-flat-list" : "type-database-wide-type-list",
        ),
        itemCount: types.length,
        itemBuilder: (context, index) => TypeDatabaseTypeRow(
          key: ValueKey("type-database-detail-type-${types[index].typeId}"),
          typeId: types[index].typeId,
          categoryId: _controller.categoryId,
          onTap: () => _inspect(types[index].typeId),
          selected: _itemId == types[index].typeId,
        ),
      );
    }
    final categoryId = _controller.categoryId;
    if (categoryId == null) {
      return ExplorerList(
        key: const ValueKey("type-database-wide-category-list"),
        itemCount: data.categories.length,
        itemBuilder: (context, index) => TypeDatabaseCategoryRow(
          key: ValueKey("type-database-detail-category-${data.categories[index].categoryId}"),
          categoryId: data.categories[index].categoryId,
          groupCount: data.groups(data.categories[index].categoryId).length,
          onTap: () => _selectCategory(data.categories[index].categoryId),
        ),
      );
    }
    final groups = data.groups(categoryId);
    if (groups.isEmpty) return _buildEmpty(wide: true);
    return ExplorerList(
      key: const ValueKey("type-database-wide-group-list"),
      itemCount: groups.length,
      itemBuilder: (context, index) => TypeDatabaseGroupRow(
        key: ValueKey("type-database-detail-group-${groups[index].groupId}"),
        groupId: groups[index].groupId,
        count: data.count(groups[index].groupId),
        onTap: () => _selectGroup(groups[index].groupId),
      ),
    );
  }

  Widget _breadcrumbs(int? count) {
    final categoryId = _controller.categoryId;
    final groupId = _controller.isFlatMode ? null : _selectedGroupId;
    final theme = context.theme;
    Widget link({required Widget label, required bool current, Key? key, VoidCallback? onTap}) =>
        InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: DefaultTextStyle(
              style: current
                  ? theme.textTheme.titleLarge!
                  : theme.textTheme.labelLarge!.copyWith(color: theme.colorScheme.primary),
              child: label,
            ),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (_itemId != null)
            TypeDatabaseCategorySelector(
              collection: _dataCollection!,
              categoryId: categoryId,
              onChanged: _selectCategory,
            )
          else if (categoryId == null)
            link(label: Text(context.l10n.typeDatabaseCategoryAll), current: true),
          if (categoryId != null && _itemId == null) ...[
            link(
              label: CategoryNameText(categoryId: categoryId),
              current: groupId == null,
              onTap: groupId == null ? null : _selectCurrentCategory,
            ),
          ],
          if (groupId != null) ...[
            const Icon(Icons.chevron_right, size: 18),
            link(
              key: const ValueKey("type-database-breadcrumb-group"),
              label: GroupNameText(groupId: groupId),
              current: true,
            ),
          ],
          if (count != null)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    context.l10n.typeDatabaseCount(count: count),
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _wideToolbar(int? count) {
    final sort = TypeDatabaseSortControls(
      sortKey: _controller.sortKey,
      direction: _controller.direction,
      onSortKeySelected: _controller.setSortKey,
      onDirectionToggle: _controller.toggleSortDirection,
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final narrow = bounds.maxWidth < 530 * scale;
        final filters = count != null || !_controller.metaFilter.isAll;
        final path = _breadcrumbs(count);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        path,
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (filters)
                              SizedBox(
                                width: (bounds.maxWidth - 32).clamp(0, 136 * scale).toDouble(),
                                child: MetaFilterBar(
                                  menu: true,
                                  filter: _controller.metaFilter,
                                  onChanged: _controller.setMetaFilter,
                                ),
                              ),
                            sort,
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: path),
                        sort,
                      ],
                    ),
            ),
            if (!narrow && filters) _metaFilters(),
            if (count != null && count > 0)
              TypeDatabaseTypeRow.heading(categoryId: _controller.categoryId),
          ],
        );
      },
    );
  }

  Widget _compactToolbar(RepoCollectionService collection) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TypeDatabaseCategorySelector(
          collection: collection,
          categoryId: _controller.categoryId,
          onChanged: _selectCategory,
        ),
        TypeDatabaseSortControls(
          sortKey: _controller.sortKey,
          direction: _controller.direction,
          onSortKeySelected: _controller.setSortKey,
          onDirectionToggle: _controller.toggleSortDirection,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(localeProvider, (_, _) => _controller.refreshLocalizedNames());
    final collectionLoading = ref.watch(
      dataReadinessProvider.select((DataReadinessState s) => s is DataReadinessLoading),
    );
    final collection = ref.watch(repoCollectionProvider);
    final tokens = EfaTokens.of(context);
    final destination = DestinationScope.maybeOf(context);
    final embedded = tokens.wide && destination != null;
    if (collection == null) {
      final child = collectionLoading ? const SelectListSkeleton() : const SizedBox.shrink();
      if (embedded) return DesktopPane(title: context.l10n.typeDatabaseTitle, child: child);
      return Layout(title: context.l10n.typeDatabaseTitle, child: child);
    }
    _controller.ensureSortNameResolution();
    final data = _dataFor(collection);
    final group = _controller.isFlatMode ? null : _selectedGroupId;
    final types = !tokens.wide || _controller.awaitingSortNames
        ? null
        : _controller.isFlatMode
        ? (_flatResults ??= _controller.sortedTypes(collection))
        : group == null
        ? null
        : data.types(group).where(_controller.metaFilter.passes).toList();
    final id = _itemId;
    final detail = id == null || collection.getType(id) == null
        ? null
        : ItemDetailPage(
            key: _detailKey,
            typeId: id,
            builder: (data) => MultipurposeItemDetailPage(data, key: ValueKey(id), onBack: _back),
          );
    final explorer = Explorer(
      key: _explorerKey,
      framed: !tokens.wide,
      collection: (
        _controller.categoryId,
        group,
        _controller.searchHits,
        _controller.sortKey,
        _controller.direction,
        _controller.metaFilter,
      ),
      controls: tokens.wide ? _wideToolbar(types?.length) : _compactToolbar(collection),
      filters: tokens.wide ? null : _metaFilters(),
      results: tokens.wide
          ? _buildWideBrowse(data, types)
          : Builder(builder: (context) => _buildCompactBrowse(context, collection)),
    );
    final sidebar = TypeDatabaseTreeSidebar(
      key: ObjectKey(data),
      data: data,
      flat: _controller.isFlatMode,
      onCollapse: () => setState(_expandedCategories.clear),
      selectedCategoryId: _controller.categoryId,
      selectedGroupId: group,
      expandedCategories: Set.unmodifiable(_expandedCategories),
      onCategorySelect: _selectCategory,
      onGroupSelect: _selectGroup,
      onExpansionChanged: _setCategoryExpanded,
    );
    Widget frame(Widget child) => ViewportWorkspace(
      title: context.l10n.typeDatabaseTitle,
      returnLabel: Text(context.l10n.workspaceHome),
      toolbar: _search(tokens),
      child: child,
    );
    Widget layout(BuildContext context, BoxConstraints bounds) {
      final width = bounds.maxWidth - (embedded ? 16 : 0);
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final split = width >= 720 * scale;
      final left = detail == null ? sidebar : explorer;
      final leftWidth = detail == null
          ? (width * .27).clamp(250.0, 340.0)
          : (width * .36).clamp(320.0, 440.0);
      final leading = detail != null && !split ? null : SizedBox(width: leftWidth, child: left);
      final body = detail == null
          ? explorer
          : split
          ? detail
          : IndexedStack(index: 1, sizing: StackFit.expand, children: [explorer, detail]);
      if (embedded) {
        return DesktopPane(
          title: context.l10n.typeDatabaseTitle,
          search: _search(tokens),
          collection: leading,
          child: body,
        );
      }
      Widget pane(Widget child) => Material(
        color: context.theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leading != null) ...[pane(leading), const SizedBox(width: 12)],
          Expanded(child: pane(body)),
        ],
      );
    }

    final wide = LayoutBuilder(builder: layout);
    final canPop = detail == null || destination?.active == false;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !canPop) _back();
      },
      child: CallbackShortcuts(
        bindings: {if (!canPop) const SingleActivator(LogicalKeyboardKey.escape): _back},
        child: tokens.wide
            ? (embedded ? wide : frame(wide))
            : IndexedStack(
                sizing: StackFit.expand,
                index: detail == null ? 0 : 1,
                children: [
                  frame(explorer),
                  if (detail != null) Material(child: detail),
                ],
              ),
      ),
    );
  }
}
