import "package:efa_proto/categories.pb.dart" as pb_categories;
import "package:efa_proto/groups.pb.dart" as pb_groups;
import "package:efa_proto/types.pb.dart" as pb_types;
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/type_sort.dart";

/// Indexed category/group hierarchy used by the wide item database browser.
class TypeDatabaseBrowseData {
  TypeDatabaseBrowseData(this.collection);

  final RepoCollectionService collection;

  late final List<pb_categories.Category> categories = collection.getAllCategories().toList()
    ..sort((a, b) => a.categoryId.compareTo(b.categoryId));

  late final Map<int, List<pb_groups.Group>> groupsByCategory = {
    for (final category in categories)
      category.categoryId:
          collection
              .getAllGroups()
              .where((group) => group.categoryId == category.categoryId)
              .toList()
            ..sort((a, b) => a.groupId.compareTo(b.groupId)),
  };

  List<pb_groups.Group> groups(int categoryId) => groupsByCategory[categoryId] ?? const [];

  late final _types = _indexTypes();
  final _sorted = <int>{};

  Map<int, List<pb_types.Type>> _indexTypes() {
    final result = <int, List<pb_types.Type>>{};
    for (final type in collection.getAllTypes()) {
      (result[type.groupId] ??= []).add(type);
    }
    return result;
  }

  int count(int groupId) => _types[groupId]?.length ?? 0;

  List<pb_types.Type> types(int groupId) {
    final items = _types[groupId];
    if (items == null) return const [];
    if (_sorted.add(groupId)) items.sort(compareTypesByMeta);
    return items;
  }
}
