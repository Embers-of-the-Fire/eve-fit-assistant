import "package:efa_constant/eve.dart" show EveConstCategoryId, EveConstMarketGroupId;
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";

/// The ship hierarchy used by both the drill-down selector and wide explorer.
class ShipBrowseData {
  ShipBrowseData(this.collection, this.variant) {
    _index();
  }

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

  final _children = <EveSelectListRoot, List<EveSelectListRoot>>{};
  final _ships = <EveSelectListRoot, Set<int>>{};
  final _parents = <int, EveSelectListRoot>{};

  // A market group can contain both ships and subgroups. Build counts and
  // inclusive result sets once per checkout, independent of tree expansion.
  void _index() {
    if (variant == TypeListDisplayVariant.category) {
      for (final type in collection.getAllTypes()) {
        if (collection.getGroup(type.groupId)?.categoryId != EveConstCategoryId.ship) continue;
        final node = EveSelectListRoot.group(groupId: type.groupId);
        (_ships[node] ??= {}).add(type.typeId);
        _parents[type.typeId] = node;
      }
      _children[root] = _ships.keys.toList();
      _ships[root] = _parents.keys.toSet();
      return;
    }
    Set<int> visit(int id) {
      final node = EveSelectListRoot.marketGroup(marketGroupId: id);
      final group = collection.getMarketGroup(id);
      if (group == null || _ships.containsKey(node)) return {};
      final ids = _ships[node] = <int>{};
      for (final child in group.groups) {
        final descendants = visit(child);
        if (descendants.isEmpty) continue;
        (_children[node] ??= []).add(EveSelectListRoot.marketGroup(marketGroupId: child));
        ids.addAll(descendants);
      }
      for (final type in group.types) {
        if (collection.getType(type) == null) continue;
        ids.add(type);
        _parents[type] = node;
      }
      return ids;
    }

    visit(EveConstMarketGroupId.ship);
  }

  List<EveSelectListRoot> children(EveSelectListRoot node) => _children[node] ?? const [];
  Set<int> ships(EveSelectListRoot node) => _ships[node] ?? const {};
  EveSelectListRoot? parent(int id) => _parents[id];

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
}

String shipBrowseNodeKey(EveSelectListRoot node) => node.when(
  category: (id) => "category-$id",
  group: (id) => "group-$id",
  marketGroup: (id) => "market-group-$id",
  type: (id) => "type-$id",
);
