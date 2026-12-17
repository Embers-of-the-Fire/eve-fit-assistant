/// Public ESI hosts use different URL and versioning conventions.
enum EsiServer {
  serenity,
  tranquility;

  Map<String, String> get headers => switch (this) {
    serenity => const {},
    tranquility => const {"X-Compatibility-Date": "2020-01-01"},
  };

  Uri uri(String path, Map<String, String> query) => switch (this) {
    serenity => Uri.https("ali-esi.evepc.163.com", "/latest/$path/", {
      ...query,
      "datasource": "serenity",
    }),
    tranquility => Uri.https("esi.evetech.net", "/$path", query.isEmpty ? null : query),
  };
}
