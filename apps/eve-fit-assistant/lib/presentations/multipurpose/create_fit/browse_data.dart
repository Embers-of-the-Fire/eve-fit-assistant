import "package:efa_constant/eve.dart" show EveConstCategoryId, EveConstMarketGroupId;
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/type_sort.dart";

/// The ship hierarchy used by both the drill-down selector and wide explorer.
class ShipBrowseData {
  ShipBrowseData(this.collection, this.variant);

  final RepoCollectionService collection;
  final TypeListDisplayVariant variant;

  static EveSelectListRoot rootFor(TypeListDisplayVariant variant) => switch (variant) {
    TypeListDisplayVariant.category => const EveSelectListRoot.category(
      categoryId: EveConstCategoryId.ship,
    ),
    TypeListDisplayVariant.marketGroup => const EveSelectListRoot.marketGroup(
      marketGroupId: EveConstMarketGroupId.ship,
    ),
  };

  EveSelectListRoot get root => rootFor(variant);

  /// Return the same visible children as the original ship select list.
  List<EveSelectListRoot> children(EveSelectListRoot node) =>
      _rawChildren(node).where(_hasSelectableDescendant).toList();

  List<EveSelectListRoot> _rawChildren(EveSelectListRoot node) => node.when(
    category: (categoryId) {
      final groups =
          collection.getAllGroups().where((group) => group.categoryId == categoryId).toList()
            ..sort((left, right) => left.groupId.compareTo(right.groupId));
      return [for (final group in groups) EveSelectListRoot.group(groupId: group.groupId)];
    },
    group: (groupId) {
      final types = collection.getAllTypes().where((type) => type.groupId == groupId).toList()
        ..sort(compareTypesByMeta);
      return [for (final type in types) EveSelectListRoot.type(typeId: type.typeId)];
    },
    marketGroup: (marketGroupId) {
      final group = collection.getMarketGroup(marketGroupId);
      if (group == null) return const [];
      final types = group.types.map(collection.getType).nonNulls.toList()..sort(compareTypesByMeta);
      return [
        for (final id in group.groups) EveSelectListRoot.marketGroup(marketGroupId: id),
        for (final type in types) EveSelectListRoot.type(typeId: type.typeId),
      ];
    },
    type: (_) => const [],
  );

  bool _hasSelectableDescendant(EveSelectListRoot node, [Set<EveSelectListRoot>? ancestors]) {
    if (node is EveSelectListRootType) return true;
    final visited = ancestors ?? <EveSelectListRoot>{};
    if (!visited.add(node)) return false;
    final result = _rawChildren(node).any((child) => _hasSelectableDescendant(child, visited));
    visited.remove(node);
    return result;
  }

  /// Resolve a node's ancestry from the configured root, rejecting other trees and cycles.
  List<EveSelectListRoot>? pathTo(EveSelectListRoot node) {
    if (node == root) return [root];
    return switch ((root, node)) {
      (
        EveSelectListRootCategory(categoryId: final categoryId),
        EveSelectListRootGroup(groupId: final groupId),
      ) =>
        collection.getGroup(groupId)?.categoryId == categoryId ? [root, node] : null,
      (
        EveSelectListRootMarketGroup(marketGroupId: final rootId),
        EveSelectListRootMarketGroup(marketGroupId: final nodeId),
      ) =>
        _marketPathTo(nodeId, rootId),
      _ => null,
    };
  }

  List<EveSelectListRoot>? _marketPathTo(int nodeId, int rootId) {
    final path = <EveSelectListRoot>[];
    final visited = <int>{};
    int? currentId = nodeId;
    while (currentId != null && visited.add(currentId)) {
      path.insert(0, EveSelectListRoot.marketGroup(marketGroupId: currentId));
      if (currentId == rootId) return path;
      final group = collection.getMarketGroup(currentId);
      currentId = group != null && group.hasParentGroupId() ? group.parentGroupId : null;
    }
    return null;
  }

  /// Keep global search results inside the configured root, as in [EveSelectList].
  List<int> search(Iterable<int> hits) => hits.where(_isInRootScope).toList();

  bool _isInRootScope(int typeId) {
    final type = collection.getType(typeId);
    if (type == null) return false;
    return root.when(
      category: (categoryId) => collection.getGroup(type.groupId)?.categoryId == categoryId,
      group: (groupId) => type.groupId == groupId,
      marketGroup: (marketGroupId) {
        if (!type.hasMarketGroupId()) return false;
        int? current = type.marketGroupId;
        final visited = <int>{};
        while (current != null && current != marketGroupId && visited.add(current)) {
          final group = collection.getMarketGroup(current);
          current = group != null && group.hasParentGroupId() ? group.parentGroupId : null;
        }
        return current == marketGroupId;
      },
      type: (rootTypeId) => typeId == rootTypeId,
    );
  }
}

String shipBrowseNodeKey(EveSelectListRoot node) => node.when(
  category: (id) => "category-$id",
  group: (id) => "group-$id",
  marketGroup: (id) => "market-group-$id",
  type: (id) => "type-$id",
);
