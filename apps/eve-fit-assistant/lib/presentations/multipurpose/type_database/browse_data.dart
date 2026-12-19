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

  List<pb_types.Type> types(int groupId) =>
      collection.getAllTypes().where((type) => type.groupId == groupId).toList()
        ..sort(compareTypesByMeta);
}
