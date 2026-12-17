import "package:eve_fit_assistant/features/esi/client.dart";

extension EsiPagination on EsiClient {
  /// Return only complete results, including when a later page is offline.
  Future<({List<T> items, bool stale})> getAll<T>(
    String path, {
    required T Function(Map<String, dynamic>) decode,
    Map<String, String> query = const {},
  }) async {
    final items = <T>[];
    var stale = false;
    var pages = 1;
    for (var page = 1; page <= pages; page++) {
      final response = await get<List<dynamic>>(path, query: {...query, "page": "$page"});
      if (page > 1 && pages != response.pages) throw EsiFailure.invalidResponse;
      pages = response.pages;
      stale |= response.stale;
      for (final row in response.data) {
        if (row is! Map<String, dynamic>) throw EsiFailure.invalidResponse;
        items.add(decode(row));
      }
    }
    return (items: items, stale: stale);
  }
}
