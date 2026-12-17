@TestOn("vm")
library;

import "dart:typed_data";

import "package:dio/dio.dart";
import "package:dio_cache_interceptor/dio_cache_interceptor.dart";
import "package:eve_fit_assistant/features/esi/client.dart";
import "package:eve_fit_assistant/features/esi/pagination.dart";
import "package:eve_fit_assistant/features/esi/rate_limit.dart";
import "package:eve_fit_assistant/features/esi/server.dart";
import "package:flutter_test/flutter_test.dart";

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final responses = <ResponseBody>[];

  void enqueue(int status, {String body = "[]", Map<String, String> headers = const {}}) {
    responses.add(
      ResponseBody.fromString(
        body,
        status,
        headers: {
          "content-type": ["application/json"],
          for (final entry in headers.entries) entry.key: [entry.value],
        },
      ),
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return responses.removeAt(0);
  }

  @override
  void close({bool force = false}) {}
}

class _TestStore extends MemCacheStore {
  bool failWrites = false;
  int writes = 0;

  @override
  Future<void> set(CacheResponse response) async {
    writes++;
    if (failWrites) throw StateError("Cache full");
    await super.set(response);
  }
}

void main() {
  late _Adapter adapter;
  late EsiClient client;
  late _TestStore store;
  setUp(() {
    adapter = _Adapter();
    store = _TestStore();
    client = EsiClient(
      EsiServer.tranquility,
      adapter: adapter,
      cache: CacheOptions(store: store),
    );
  });
  tearDown(() => client.dispose());

  test("returns live pages through repeated write failures and caches after recovery", () async {
    for (var id = 1; id <= 3; id++) {
      store.failWrites = id <= 2;
      adapter.enqueue(
        200,
        body: "[$id]",
        headers: {"cache-control": "max-age=300", "x-pages": "2"},
      );
      final page = await client.get<List<dynamic>>("items");
      expect(page.data, [id]);
      expect(page.pages, 2);
      expect(page.stale, isFalse);
    }
    expect(store.writes, 3);
    expect((await client.get<List<dynamic>>("items")).data, [3]);
    expect(adapter.requests, hasLength(3));
  });

  test("honors the absolute Expires deadline without a local TTL", () async {
    final now = DateTime.now().toUtc();
    adapter.enqueue(
      200,
      body: '{"id":1}',
      headers: {
        "date": HttpDate.format(now),
        "expires": HttpDate.format(now.add(const Duration(minutes: 5))),
      },
    );
    await client.get<Map<String, dynamic>>("item");
    final cached = await client.get<Map<String, dynamic>>("item");
    expect(cached.data["id"], 1);
    expect(adapter.requests, hasLength(1));
  });

  test("revalidates expired JSON with its ETag and retains pagination on 304", () async {
    adapter
      ..enqueue(
        200,
        body: '[{"id":1}]',
        headers: {"cache-control": "max-age=0", "etag": '"v1"', "x-pages": "2"},
      )
      ..enqueue(304, body: "", headers: {"cache-control": "max-age=120"});
    await client.get<List<dynamic>>("items");
    final result = await client.get<List<dynamic>>("items");
    expect(adapter.requests.last.headers["if-none-match"], '"v1"');
    expect(adapter.requests.first.headers["User-Agent"], contains("eve-fit-assistant"));
    expect(result.stale, isFalse);
    expect(result.pages, 2);
    expect(result.data.single, {"id": 1});
  });

  test("low server error budget blocks new requests but not fresh cached pages", () async {
    adapter.enqueue(
      200,
      headers: {
        "cache-control": "max-age=300",
        "x-esi-error-limit-remain": "2",
        "x-esi-error-limit-reset": "40",
      },
    );
    await client.get<List<dynamic>>("items");
    await expectLater(client.get<List<dynamic>>("other"), throwsA(EsiFailure.rateLimited));
    expect((await client.get<List<dynamic>>("items")).data, isEmpty);
    expect(adapter.requests, hasLength(1));
  });

  test("route-group cooldown expires at Retry-After and leaves other groups available", () {
    final limits = EsiRateLimit();
    final now = DateTime.utc(2026);
    final headers = Headers.fromMap({
      "x-ratelimit-group": ["market"],
    });
    limits.observe("/orders", 200, headers, now);
    headers.set("retry-after", "10");
    limits.observe("/history", 429, headers, now);
    final reset = now.add(const Duration(seconds: 10));
    expect(limits.retryAt("/orders", now), reset);
    expect(limits.retryAt("/other", now), isNull);
    expect(limits.retryAt("/history", reset), isNull);
  });

  test("rejects inconsistent page counts instead of publishing a partial result", () async {
    adapter
      ..enqueue(200, headers: {"x-pages": "2"})
      ..enqueue(200, headers: {"x-pages": "3"});
    await expectLater(
      client.getAll("items", decode: (row) => row),
      throwsA(EsiFailure.invalidResponse),
    );
  });
}
