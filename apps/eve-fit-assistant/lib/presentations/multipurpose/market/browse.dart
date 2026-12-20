import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/rows.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/type_sort.dart";
import "package:flutter/material.dart";

class MarketBrowseData {
  MarketBrowseData(this.collection);

  final RepoCollectionService collection;
  late final Set<int> _visibleGroups = _computeVisibleGroups();

  late final List<int> roots = _computeRoots();

  Set<int> _computeVisibleGroups() {
    final visible = <int>{};
    bool visit(int id, Set<int> ancestors) {
      if (!ancestors.add(id)) return false;
      final group = collection.getMarketGroup(id);
      if (group == null) return false;
      final hasContent =
          group.types.any((typeId) => isMarketable(collection, typeId)) ||
          group.groups.any((child) => visit(child, ancestors));
      ancestors.remove(id);
      if (hasContent) visible.add(id);
      return hasContent;
    }

    for (final id in collection.getAllMarketGroups().map((group) => group.marketGroupId)) {
      visit(id, <int>{});
    }
    return visible;
  }

  List<int> _computeRoots() {
    final roots = collection
        .getAllMarketGroups()
        .where(
          (group) =>
              _visibleGroups.contains(group.marketGroupId) &&
              (!group.hasParentGroupId() || group.parentGroupId == 0),
        )
        .map((group) => group.marketGroupId)
        .toList();
    return roots..sort();
  }

  bool containsGroup(int id) => _visibleGroups.contains(id);

  List<int> groups(int parentId) {
    if (parentId == 0) return roots;
    final group = collection.getMarketGroup(parentId);
    if (group == null) return const [];
    return group.groups.where(_visibleGroups.contains).toList();
  }

  List<int> types(int parentId) {
    final group = collection.getMarketGroup(parentId);
    if (group == null) return const [];
    final types = group.types
        .map(collection.getType)
        .nonNulls
        .where((type) => isMarketable(collection, type.typeId))
        .toList();
    return [for (final type in types..sort(compareTypesByMeta)) type.typeId];
  }

  List<int> search(Iterable<int> hits) =>
      hits.where((typeId) => isMarketable(collection, typeId)).toList();
}

class MarketBrowserContent extends StatelessWidget {
  const MarketBrowserContent({
    required this.data,
    required this.history,
    required this.searchHits,
    required this.wide,
    required this.onGroupSelect,
    required this.onTypeSelect,
    required this.onBreadcrumbSelect,
    super.key,
  });

  final MarketBrowseData data;
  final List<int> history;
  final List<int>? searchHits;
  final bool wide;
  final ValueChanged<int> onGroupSelect;
  final ValueChanged<int> onTypeSelect;
  final ValueChanged<int> onBreadcrumbSelect;

  @override
  Widget build(BuildContext context) {
    final selectedGroupId = history.last;
    final groups = searchHits == null ? data.groups(selectedGroupId) : const <int>[];
    final types = searchHits == null ? data.types(selectedGroupId) : data.search(searchHits!);
    final searching = searchHits != null;
    final itemCount = groups.length + types.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide || !searching)
          MarketBreadcrumbs(history: history, wide: wide, onSelect: onBreadcrumbSelect),
        if (wide && (searching || data.types(selectedGroupId).isNotEmpty))
          const QuoteColumnsHeader(),
        Expanded(
          child: searching && itemCount == 0
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.l10n.typeSearchNoResults,
                      style: EfaTokens.of(context).support,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.only(bottom: wide ? 0 : 24),
                  itemCount: itemCount,
                  itemBuilder: (context, index) {
                    if (index < groups.length) {
                      final id = groups[index];
                      return MarketGroupRow(
                        key: ValueKey("market-detail-group-$id"),
                        marketGroupId: id,
                        wide: wide,
                        onTap: () => onGroupSelect(id),
                      );
                    }
                    final id = types[index - groups.length];
                    return MarketTypeRow(
                      key: ValueKey("market-type-$id"),
                      typeId: id,
                      wide: wide,
                      onTap: () => onTypeSelect(id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class MarketBreadcrumbs extends StatelessWidget {
  const MarketBreadcrumbs({
    required this.history,
    required this.wide,
    required this.onSelect,
    super.key,
  });

  final List<int> history;
  final bool wide;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (index, id) in history.indexed) ...[
                if (index > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.chevron_right, size: 16, color: tokens.control),
                  ),
                _Breadcrumb(
                  marketGroupId: id,
                  current: index == history.length - 1,
                  wide: wide,
                  onTap: () => onSelect(index),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({
    required this.marketGroupId,
    required this.current,
    required this.wide,
    required this.onTap,
  });

  final int marketGroupId;
  final bool current;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final theme = context.theme;
    final style = wide
        ? tokens.support.copyWith(
            color: current ? tokens.primaryText : tokens.secondaryText,
            fontWeight: current ? FontWeight.w600 : FontWeight.w400,
          )
        : theme.textTheme.bodyMedium!.copyWith(
            color: current ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
            fontWeight: current ? FontWeight.w500 : FontWeight.w400,
          );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        constraints: wide
            ? null
            : const BoxConstraints(
                minWidth: kMinInteractiveDimension,
                minHeight: kMinInteractiveDimension,
              ),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(4),
        child: DefaultTextStyle(
          style: style,
          child: marketGroupId == 0
              ? Text(context.l10n.marketCenter)
              : MarketGroupNameText(marketGroupId: marketGroupId),
        ),
      ),
    );
  }
}
