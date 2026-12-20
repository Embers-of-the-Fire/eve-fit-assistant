import "dart:async";

import "package:eve_fit_assistant/components/efa_tokens.dart";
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
    final radius = BorderRadius.circular(compact ? 28 : EfaTokens.iconRadius);
    final border = compact
        ? OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none)
        : OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: tokens.control),
          );
    return EveTypeSearchField(
      key: _searchKey,
      controller: _searchController,
      searcher: LocalizationTypeSearcher.fromRef(ref).search,
      style: compact ? null : tokens.body,
      onResults: _controller.setSearchHits,
      decoration: InputDecoration(
        isDense: true,
        hintText: loc.typeSearchHint,
        hintStyle: compact ? null : tokens.body.copyWith(color: tokens.secondaryText),
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: compact ? context.theme.colorScheme.surfaceContainerHigh : tokens.panel,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder: compact
            ? border
            : border.copyWith(borderSide: BorderSide(color: tokens.accent)),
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
    return ListView.builder(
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

  Widget _buildCompactBrowse(RepoCollectionService collection) {
    if (_controller.isFlatMode) return _buildFlatMode(collection, wide: false);
    final categoryId = _controller.categoryId;
    if (categoryId == null) {
      final data = _dataFor(collection);
      return ListView.builder(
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
      return ListView.builder(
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
      return ListView.builder(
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
    return ListView.builder(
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
    if (_controller.searchHits != null) {
      return Text(
        context.l10n.typeDatabaseSearchResults,
        style: EfaTokens.of(context).support.copyWith(color: EfaTokens.of(context).primaryText),
      );
    }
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

  Widget _buildCompact(RepoCollectionService collection) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: _search(EfaTokens.of(context)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: TypeDatabaseCategorySelector(
                  collection: collection,
                  categoryId: _controller.categoryId,
                  onChanged: _selectCategory,
                ),
              ),
            ),
            TypeDatabaseSortControls(
              sortKey: _controller.sortKey,
              direction: _controller.direction,
              onSortKeySelected: _controller.setSortKey,
              onDirectionToggle: _controller.toggleSortDirection,
            ),
          ],
        ),
      ),
      _metaFilters(EfaTokens.of(context)),
      Expanded(child: _buildCompactBrowse(collection)),
    ],
  );

  Widget _buildWide(TypeDatabaseBrowseData data) {
    final tokens = EfaTokens.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width * .05),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: EdgeInsets.only(top: tokens.topInset, bottom: tokens.sectionGap),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.workspaceUniverse.toUpperCase(),
                              style: tokens.groupLabel,
                            ),
                            const SizedBox(height: 2),
                            Text(context.l10n.typeDatabaseTitle, style: tokens.pageTitle),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(width: 320, child: _search(tokens)),
                  ],
                ),
                SizedBox(height: tokens.sectionGap),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 264,
                        child: TypeDatabaseTreeSidebar(
                          key: ObjectKey(data),
                          data: data,
                          selectedCategoryId: _controller.categoryId,
                          selectedGroupId: _selectedGroupId,
                          expandedCategories: Set.unmodifiable(_expandedCategories),
                          onCategorySelect: _selectCategory,
                          onGroupSelect: _selectGroup,
                          onExpansionChanged: _setCategoryExpanded,
                        ),
                      ),
                      SizedBox(width: tokens.panelGap),
                      Expanded(
                        child: Card.outlined(
                          key: const ValueKey("type-database-detail-panel"),
                          margin: EdgeInsets.zero,
                          color: tokens.panel,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            side: BorderSide(color: tokens.border),
                            borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
                          ),
                          child: Column(
                            children: [
                              _wideToolbar(),
                              _metaFilters(tokens),
                              Expanded(child: _buildWideBrowse(data)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(localeProvider, (_, _) => _controller.refreshLocalizedNames());
    final collectionLoading = ref.watch(
      dataReadinessProvider.select((DataReadinessState s) => s is DataReadinessLoading),
    );
    final collection = ref.watch(repoCollectionProvider);
    if (collection == null) {
      return Layout(
        title: context.l10n.typeDatabaseTitle,
        child: collectionLoading ? const SelectListSkeleton() : const SizedBox.shrink(),
      );
    }
    _controller.ensureSortNameResolution();
    final tokens = EfaTokens.of(context);
    return Layout(
      title: context.l10n.typeDatabaseTitle,
      child: tokens.wide ? _buildWide(_dataFor(collection)) : _buildCompact(collection),
    );
  }
}
