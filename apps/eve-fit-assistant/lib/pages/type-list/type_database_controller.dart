import "dart:async";

import "package:efa_proto/types.pb.dart" as pb_types;
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/utils/type_sort.dart";
import "package:flutter/foundation.dart";

/// Shared query state and localized-name resolution for both item database presentations.
class TypeDatabaseController extends ChangeNotifier {
  TypeDatabaseController({
    required this._readCollection,
    required this._openLocalizationDb,
    required this._readLocale,
  });

  final RepoCollectionService? Function() _readCollection;
  final Future<LocalizationDbService?> Function() _openLocalizationDb;
  final String Function() _readLocale;

  List<int>? _searchHits;
  MetaFilter _metaFilter = const MetaFilter.all();
  int? _categoryId;
  TypeSortKey? _sortKey;
  TypeSortDirection _direction = TypeSortDirection.ascending;
  Map<int, String>? _sortNames;
  int _nameResolutionGeneration = 0;
  bool _resolvingSortNames = false;
  bool _disposed = false;

  List<int>? get searchHits => _searchHits;
  MetaFilter get metaFilter => _metaFilter;
  int? get categoryId => _categoryId;
  TypeSortKey? get sortKey => _sortKey;
  TypeSortDirection get direction => _direction;
  bool get isFlatMode => _searchHits != null || _sortKey != null;
  bool get awaitingSortNames => _sortKey == TypeSortKey.name && _sortNames == null;

  List<pb_types.Type> filteredTypes(RepoCollectionService collection) {
    final Iterable<pb_types.Type> base = _searchHits == null
        ? collection.getAllTypes()
        : _searchHits!.map(collection.getType).nonNulls;
    return base.where((type) {
      if (_categoryId != null && collection.getGroup(type.groupId)?.categoryId != _categoryId) {
        return false;
      }
      return _metaFilter.passes(type);
    }).toList();
  }

  List<pb_types.Type> sortedTypes(RepoCollectionService collection) {
    final types = filteredTypes(collection);
    final key = _sortKey;
    if (key == null) return types;
    types.sort(
      typeComparator(
        key,
        _direction,
        names: _sortNames ?? const {},
        categoryOfGroup: (groupId) => collection.getGroup(groupId)?.categoryId,
      ),
    );
    return types;
  }

  void setSearchHits(List<int>? hits) {
    _searchHits = hits;
    _invalidateSortNames();
  }

  void setMetaFilter(MetaFilter filter) {
    _metaFilter = filter;
    _invalidateSortNames();
  }

  void setCategory(int? categoryId) {
    _categoryId = categoryId;
    _invalidateSortNames();
  }

  void setSortKey(TypeSortKey? key) {
    _sortKey = key;
    _invalidateSortNames();
  }

  void toggleSortDirection() {
    _direction = _direction == TypeSortDirection.ascending
        ? TypeSortDirection.descending
        : TypeSortDirection.ascending;
    notifyListeners();
  }

  /// Invalidates resolved names after the display locale changes.
  void refreshLocalizedNames() => _invalidateSortNames();

  void _invalidateSortNames() {
    _sortNames = null;
    _nameResolutionGeneration++;
    notifyListeners();
    ensureSortNameResolution();
  }

  /// Starts name resolution when name sorting is active and data is available.
  ///
  /// Calling this from a build is safe: it only schedules asynchronous work and
  /// does not notify listeners unless a resolution has already completed.
  void ensureSortNameResolution() {
    if (_disposed || _resolvingSortNames || _sortKey != TypeSortKey.name || _sortNames != null) {
      return;
    }
    final collection = _readCollection();
    if (collection == null) return;
    _resolvingSortNames = true;
    unawaited(_resolveSortNames(collection, _nameResolutionGeneration));
  }

  Future<void> _resolveSortNames(RepoCollectionService collection, int generation) async {
    Map<int, String> resolved = const {};
    try {
      final db = await _openLocalizationDb();
      if (db != null) {
        final types = filteredTypes(collection);
        final nameIdToTypeId = {for (final type in types) type.typeName.id: type.typeId};
        final names = await db.localizedNames(nameIdToTypeId.keys, _readLocale());
        resolved = {for (final entry in nameIdToTypeId.entries) entry.value: ?names[entry.key]};
      }
    } on Object {
      // Name sorting degrades to the type-id tiebreak order when localization
      // is unavailable instead of leaving the result list in a loading state.
      resolved = const {};
    }
    if (_disposed) return;
    _resolvingSortNames = false;
    if (generation != _nameResolutionGeneration) {
      ensureSortNameResolution();
      return;
    }
    _sortNames = resolved;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _nameResolutionGeneration++;
    super.dispose();
  }
}
