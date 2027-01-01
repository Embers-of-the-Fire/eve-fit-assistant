import "dart:async";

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
import "package:eve_fit_assistant/presentations/multipurpose/type_database/browse_data.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/rows.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/sidebar.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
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
  var _compactBrowserKey = UniqueKey();
  final _expandedCategories = <int>{};
  int? _selectedGroupId;
  RepoCollectionService? _dataCollection;
  TypeDatabaseBrowseData? _data;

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
    if (mounted) setState(() {});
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

  Widget _metaFilters(EfaTokens tokens) {
    final bar = MetaFilterBar(
      filter: _controller.metaFilter,
      onChanged: _controller.setMetaFilter,
      preferChips: true,
    );
    if (!tokens.wide) return bar;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Theme(
        data: context.theme.copyWith(
          chipTheme: context.theme.chipTheme.copyWith(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
            ),
          ),
        ),
        child: bar,
      ),
    );
  }

  Widget _buildEmpty({required bool wide}) {
    final tokens = EfaTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.typeSearchNoResults,
          style: wide
              ? tokens.support
              : context.theme.textTheme.titleMedium?.copyWith(
                  color: context.theme.colorScheme.onSurfaceVariant,
                ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildFlatMode(RepoCollectionService collection, {required bool wide}) {
    if (_controller.awaitingSortNames) return const SelectListSkeleton();
    final types = _controller.sortedTypes(collection);
    if (types.isEmpty) return _buildEmpty(wide: wide);
    return ExplorerList(
      key: ValueKey(wide ? "type-database-wide-flat-list" : "type-database-compact-flat-list"),
      padding: EdgeInsets.only(bottom: wide ? 0 : 24),
      itemCount: types.length,
      itemBuilder: (context, index) {
        final type = types[index];
        if (wide) {
          return TypeDatabaseTypeRow(
            key: ValueKey("type-database-detail-type-${type.typeId}"),
            typeId: type.typeId,
          );
        }
        return TypeDatabaseCompactTypeTile(
          key: ValueKey("type-database-compact-type-${type.typeId}"),
          typeId: type.typeId,
        );
      },
    );
  }

  Widget _buildCompactBrowse(BuildContext context, RepoCollectionService collection) {
    if (_controller.isFlatMode) return _buildFlatMode(collection, wide: false);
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

  Widget _buildWideBrowse(TypeDatabaseBrowseData data) {
    if (_controller.isFlatMode) return _buildFlatMode(data.collection, wide: true);
    final groupId = _selectedGroupId;
    if (groupId != null) {
      final types = data.types(groupId).where(_controller.metaFilter.passes).toList();
      if (types.isEmpty) return _buildEmpty(wide: true);
      return ExplorerList(
        key: const ValueKey("type-database-wide-type-list"),
        itemCount: types.length,
        itemBuilder: (context, index) => TypeDatabaseTypeRow(
          key: ValueKey("type-database-detail-type-${types[index].typeId}"),
          typeId: types[index].typeId,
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
        onTap: () => _selectGroup(groups[index].groupId),
      ),
    );
  }

  Widget _breadcrumbs() {
    final categoryId = _controller.categoryId;
    final groupId = _controller.isFlatMode ? null : _selectedGroupId;
    final tokens = EfaTokens.of(context);
    Widget link({required Widget label, required bool current, Key? key, VoidCallback? onTap}) =>
        InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: DefaultTextStyle(
              style: tokens.support.copyWith(
                color: current ? tokens.primaryText : tokens.secondaryText,
                fontWeight: current ? FontWeight.w600 : FontWeight.w400,
              ),
              child: label,
            ),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          link(
            label: Text(context.l10n.typeDatabaseCategoryAll),
            current: categoryId == null,
            onTap: categoryId == null ? null : () => _selectCategory(null),
          ),
          if (categoryId != null) ...[
            Icon(Icons.chevron_right, size: 16, color: tokens.control),
            link(
              label: CategoryNameText(categoryId: categoryId),
              current: groupId == null,
              onTap: groupId == null ? null : _selectCurrentCategory,
            ),
          ],
          if (groupId != null) ...[
            Icon(Icons.chevron_right, size: 16, color: tokens.control),
            link(
              key: const ValueKey("type-database-breadcrumb-group"),
              label: GroupNameText(groupId: groupId),
              current: true,
            ),
          ],
          if (_controller.searchHits != null) ...[
            Icon(Icons.chevron_right, size: 16, color: tokens.control),
            Text(context.l10n.typeDatabaseSearchResults, style: tokens.support),
          ],
        ],
      ),
    );
  }

  Widget _wideToolbar() {
    final tokens = EfaTokens.of(context);
    final sort = TypeDatabaseSortControls(
      sortKey: _controller.sortKey,
      direction: _controller.direction,
      onSortKeySelected: _controller.setSortKey,
      onDirectionToggle: _controller.toggleSortDirection,
      bordered: true,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (!constraints.hasBoundedWidth) {
              return Row(spacing: 16, children: [_breadcrumbs(), sort]);
            }
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (constraints.maxWidth < 470 * scale.clamp(1, 3)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _breadcrumbs(),
                  Align(alignment: Alignment.centerRight, child: sort),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: _breadcrumbs()),
                const SizedBox(width: 16),
                sort,
              ],
            );
          },
        ),
      ),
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
    final embedded = tokens.wide && DestinationScope.maybeOf(context) != null;
    if (collection == null) {
      final child = collectionLoading ? const SelectListSkeleton() : const SizedBox.shrink();
      if (embedded) return DesktopPane(title: context.l10n.typeDatabaseTitle, child: child);
      return Layout(title: context.l10n.typeDatabaseTitle, child: child);
    }
    _controller.ensureSortNameResolution();
    final data = _dataFor(collection);
    final group = _controller.isFlatMode ? null : _selectedGroupId;
    final explorer = Explorer(
      collection: (
        _controller.categoryId,
        group,
        _controller.searchHits,
        _controller.sortKey,
        _controller.direction,
        _controller.metaFilter,
      ),
      scope: TypeDatabaseTreeSidebar(
        key: ObjectKey(data),
        data: data,
        selectedCategoryId: _controller.categoryId,
        selectedGroupId: group,
        expandedCategories: Set.unmodifiable(_expandedCategories),
        onCategorySelect: _selectCategory,
        onGroupSelect: _selectGroup,
        onExpansionChanged: _setCategoryExpanded,
      ),
      controls: tokens.wide ? _wideToolbar() : _compactToolbar(collection),
      filters: _metaFilters(tokens),
      results: tokens.wide
          ? _buildWideBrowse(data)
          : Builder(builder: (context) => _buildCompactBrowse(context, collection)),
    );
    if (embedded) {
      return DesktopPane(
        title: context.l10n.typeDatabaseTitle,
        search: _search(tokens),
        child: Padding(padding: const EdgeInsets.all(20), child: explorer),
      );
    }
    return ViewportWorkspace(
      title: context.l10n.typeDatabaseTitle,
      returnLabel: Text(context.l10n.workspaceHome),
      toolbar: _search(tokens),
      child: explorer,
    );
  }
}
