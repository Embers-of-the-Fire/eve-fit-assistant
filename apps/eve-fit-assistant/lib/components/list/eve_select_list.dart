import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/meta_filter_bar.dart";
import "package:eve_fit_assistant/components/list/search/type_search_field.dart";
import "package:eve_fit_assistant/components/list/search/type_search_results.dart";
import "package:eve_fit_assistant/components/list/search/type_searcher.dart";
import "package:eve_fit_assistant/components/list/select_list.dart";
import "package:eve_fit_assistant/components/skeleton.dart";
import "package:eve_fit_assistant/constant/assets.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/type_sort.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "eve_select_list.freezed.dart";

@freezed
abstract class EveSelectListRoot with _$EveSelectListRoot {
  const factory EveSelectListRoot.category({required int categoryId}) = EveSelectListRootCategory;
  const factory EveSelectListRoot.group({required int groupId}) = EveSelectListRootGroup;
  const factory EveSelectListRoot.marketGroup({required int marketGroupId}) =
      EveSelectListRootMarketGroup;
  const factory EveSelectListRoot.type({required int typeId}) = EveSelectListRootType;

  // Actual market group IDs are positive. The virtual root joins the
  // independent top-level groups in a snapshot.
  static const market = EveSelectListRoot.marketGroup(marketGroupId: 0);
}

bool _defaultToTrue(EveSelectListRoot _) => true;
bool _defaultToFalse(EveSelectListRoot _) => false;

class EveSelectList extends ConsumerStatefulWidget {
  const EveSelectList({
    required this.root,
    this.initialChild,
    this.initialPath,
    this.onRootChanged,
    super.key,
    this.validator = _defaultToTrue,
    this.shallPopToSelect = _defaultToFalse,
    this.enableMetaFilter = false,
    this.enableSearch = false,
    this.searchController,
    this.initialSearchHits,
    this.onSearchResults,
    this.typeSubtitle,
    this.listBuilder,
    this.onSelect,
  });

  final EveSelectListRoot root;
  final EveSelectListRoot? initialChild;
  final List<EveSelectListRoot>? initialPath;
  final ValueChanged<EveSelectListRoot>? onRootChanged;
  final bool Function(EveSelectListRoot) validator;
  final bool Function(EveSelectListRoot) shallPopToSelect;
  final bool enableMetaFilter;

  /// Shows a search field on top; while a query is active the browse tree is
  /// replaced by a flat result list restricted to [root], [validator], and
  /// the active meta filter.
  final bool enableSearch;

  /// Optional externally owned search state for adaptive picker layouts.
  final TextEditingController? searchController;
  final List<int>? initialSearchHits;
  final ValueChanged<List<int>?>? onSearchResults;

  final Widget Function(int typeId)? typeSubtitle;
  final SelectListBuilder? listBuilder;
  final void Function(EveSelectListRoot)? onSelect;

  @override
  ConsumerState<EveSelectList> createState() => _EveSelectListState();
}

class _EveSelectListState extends ConsumerState<EveSelectList> {
  MetaFilter _metaFilter = const MetaFilter.all();

  /// Active search hits; `null` while the search field is empty (browse mode).
  List<int>? _searchHits;

  @override
  void initState() {
    super.initState();
    _searchHits = widget.initialSearchHits;
  }

  Widget _displayNode(EveSelectListRoot node) => node.when(
    category: (categoryId) => CategoryNameText(categoryId: categoryId),
    group: (groupId) => GroupNameText(groupId: groupId),
    marketGroup: (marketGroupId) => node == EveSelectListRoot.market
        ? Text(context.l10n.marketCenter)
        : MarketGroupNameText(marketGroupId: marketGroupId),
    type: (typeId) => TypeNameText(typeId: typeId),
  );

  @override
  Widget build(BuildContext context) {
    final collectionLoading = ref.watch(
      dataReadinessProvider.select((DataReadinessState s) => s is DataReadinessLoading),
    );
    if (ref.read(repoCollectionProvider) == null && collectionLoading) {
      return const SelectListSkeleton();
    }

    List<EveSelectListRoot> fetchChildren(EveSelectListRoot root, WidgetRef ref) {
      final validator = widget.validator;
      final List<EveSelectListRoot> children = root.when(
        category: (categoryId) {
          final c = ref.read(repoCollectionProvider);
          if (c == null) return [];
          final groups = c.getAllGroups().where((r) => r.categoryId == categoryId).toList()
            ..sort((a, b) => a.groupId.compareTo(b.groupId));
          return groups
              .map((r) => EveSelectListRoot.group(groupId: r.groupId))
              .where(validator)
              .toList();
        },
        group: (groupId) {
          final c = ref.read(repoCollectionProvider);
          if (c == null) return [];
          final types =
              c
                  .getAllTypes()
                  .where((r) => r.groupId == groupId)
                  .where(widget.enableMetaFilter ? _metaFilter.passes : (_) => true)
                  .toList()
                ..sort(compareTypesByMeta);
          return types
              .map((r) => EveSelectListRoot.type(typeId: r.typeId))
              .where(validator)
              .toList();
        },
        marketGroup: (marketGroupId) {
          final c = ref.read(repoCollectionProvider);
          if (root == EveSelectListRoot.market && c != null) {
            final roots =
                c
                    .getAllMarketGroups()
                    .where((group) => !group.hasParentGroupId() || group.parentGroupId == 0)
                    .map((group) => group.marketGroupId)
                    .toList()
                  ..sort();
            return [for (final id in roots) EveSelectListRoot.marketGroup(marketGroupId: id)];
          }
          final marketGroupInfo = c?.getMarketGroup(marketGroupId);
          if (c == null || marketGroupInfo == null) return [];
          final groups = marketGroupInfo.groups
              .map((g) => EveSelectListRoot.marketGroup(marketGroupId: g))
              .where(validator);
          final types =
              marketGroupInfo.types
                  .map(c.getType)
                  .nonNulls
                  .where(widget.enableMetaFilter ? _metaFilter.passes : (_) => true)
                  .toList()
                ..sort(compareTypesByMeta);
          final typeNodes = types
              .map((t) => EveSelectListRoot.type(typeId: t.typeId))
              .where(validator);
          final d = [...groups, ...typeNodes];
          return d;
        },
        type: (_) => const [],
      );
      return children;
    }

    return Column(
      children: [
        if (widget.enableSearch)
          Padding(
            padding: const .fromLTRB(16, 8, 16, 4),
            child: EveTypeSearchField(
              searcher: LocalizationTypeSearcher.fromRef(ref).search,
              controller: widget.searchController,
              onResults: (hits) {
                setState(() => _searchHits = hits);
                widget.onSearchResults?.call(hits);
              },
            ),
          ),
        if (widget.enableMetaFilter)
          MetaFilterBar(
            filter: _metaFilter,
            onChanged: (filter) => setState(() => _metaFilter = filter),
          ),
        Expanded(
          child: _searchHits == null
              ? SelectList<EveSelectListRoot>(
                  root: widget.root,
                  listBuilder: widget.listBuilder,
                  initialChild: widget.initialChild,
                  initialPath: widget.initialPath,
                  onRootChanged: widget.onRootChanged,
                  fetchChildren: fetchChildren,
                  validator: widget.validator,
                  shallSelect: widget.shallPopToSelect,
                  onSelect: widget.onSelect,
                  returnBehavior: ref.watch(
                    appSettingServiceProvider.select((setting) => setting.typeListReturnBehavior),
                  ),
                  breadcrumbBuilder: (node) =>
                      Padding(padding: const .symmetric(horizontal: 4), child: _displayNode(node)),
                  itemBuilder: (node, onTap) => node.when(
                    category: (categoryId) => CategoryListTile(
                      categoryId: categoryId,
                      fallbackLeading: const Icon(Icons.list),
                      onTap: onTap,
                    ),
                    group: (groupId) => GroupListTile(
                      groupId: groupId,
                      fallbackLeading: const Icon(Icons.list),
                      onTap: onTap,
                    ),
                    marketGroup: (marketGroupId) => MarketGroupListTile(
                      marketGroupId: marketGroupId,
                      fallbackLeading: const Icon(Icons.list),
                      onTap: onTap,
                    ),
                    type: (typeId) => TypeListTile(
                      typeId: typeId,
                      subtitle: widget.typeSubtitle?.call(typeId),
                      fallbackLeading: const Image(image: ImageAssets.unknownIcon, height: 32),
                      onTap: onTap,
                      onLongPress: () => showItemDetailPage(context, typeId: typeId),
                    ),
                  ),
                )
              : _buildSearchResults(),
        ),
      ],
    );
  }

  /// Whether [typeId] sits under the picker [EveSelectList.root], keeping
  /// search hits within the same scope as browsing.
  bool _isInRootScope(RepoCollectionService? collection, int typeId) {
    final type = collection?.getType(typeId);
    if (type == null) return false;
    return widget.root.when(
      category: (categoryId) => collection!.getGroup(type.groupId)?.categoryId == categoryId,
      group: (groupId) => type.groupId == groupId,
      marketGroup: (marketGroupId) {
        if (!type.hasMarketGroupId()) return false;
        if (widget.root == EveSelectListRoot.market) return true;
        int? current = type.marketGroupId;
        while (current != null && current != marketGroupId) {
          final group = collection!.getMarketGroup(current);
          current = group != null && group.hasParentGroupId() ? group.parentGroupId : null;
        }
        return current == marketGroupId;
      },
      type: (rootTypeId) => typeId == rootTypeId,
    );
  }

  /// Flat search results restricted to descendants of the picker
  /// [EveSelectList.root], then by [EveSelectList.validator] and the active
  /// meta filter, keeping search consistent with browsing.
  Widget _buildSearchResults() {
    final collection = ref.read(repoCollectionProvider);
    final typeIds = (_searchHits ?? const []).where((typeId) {
      if (!_isInRootScope(collection, typeId)) return false;
      if (!widget.validator(EveSelectListRoot.type(typeId: typeId))) return false;
      if (widget.enableMetaFilter) {
        final type = collection?.getType(typeId);
        if (type == null || !_metaFilter.passes(type)) return false;
      }
      return true;
    }).toList();

    return TypeSearchResults(
      typeIds: typeIds,
      typeSubtitle: widget.typeSubtitle,
      onSelect: widget.onSelect == null
          ? null
          : (typeId) => widget.onSelect!(EveSelectListRoot.type(typeId: typeId)),
    );
  }
}
