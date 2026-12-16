import "dart:convert";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:dio_cache_interceptor/dio_cache_interceptor.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:eve_fit_assistant/features/esi/client.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/remote/market_order_client.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:flutter_test/flutter_test.dart";

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  bool offline = false;
  int secondStatus = 200;
  int maxAge = 300;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) throw DioException.connectionError(requestOptions: options, reason: "offline");
    final first = options.uri.queryParameters["page"] == "1";
    final body = [
      for (final buy in [true, false])
        {
          "order_id": (first ? 1 : 3) + (buy ? 1 : 0),
          "type_id": 587,
          "price": first ? 20.5 : 12,
          "volume_remain": 5,
          "min_volume": 1,
          "issued": "2026-01-01T00:00:00Z",
          "duration": 30,
          "location_id": 60003760,
          "system_id": 30000142,
          "range": "station",
          "is_buy_order": buy,
        },
    ];
    return ResponseBody.fromString(
      jsonEncode(body),
      first ? 200 : secondStatus,
      headers: {
        "content-type": ["application/json"],
        "cache-control": ["public, max-age=$maxAge"],
        "x-pages": ["2"],
        "etag": ['"test"'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;
  late CacheOptions cache;
  setUp(() {
    adapter = _Adapter();
    cache = CacheOptions(store: MemCacheStore());
  });
  MarketOrderClient client(MarketServer server) {
    final esi = EsiClient(server.esi, adapter: adapter, cache: cache);
    addTearDown(esi.dispose);
    return MarketOrderClient(esi);
  }

  test("sorts across pages, reuses fresh pages and isolates official servers", () async {
    final serenity = client(MarketServer.serenity);
    final book = await serenity.orders(587);
    expect(book.sells.map((o) => o.price), [12, 20.5]);
    expect(book.buys.map((o) => o.price), [20.5, 12]);
    expect(book.sells.first.expires, DateTime.utc(2026, 1, 31));
    expect(adapter.requests.first.uri.host, "ali-esi.evepc.163.com");
    expect(adapter.requests.first.uri.path, "/latest/markets/10000002/orders/");
    expect(adapter.requests.last.uri.queryParameters, {
      "datasource": "serenity",
      "type_id": "587",
      "order_type": "all",
      "page": "2",
    });
    expect((await serenity.orders(587)).stale, isFalse);
    expect(adapter.requests, hasLength(2));
    await client(MarketServer.tranquility).orders(587);
    expect(adapter.requests, hasLength(4));
    expect(adapter.requests.last.uri.host, "esi.evetech.net");
    expect(adapter.requests.last.uri.path, "/markets/10000002/orders");
    expect(adapter.requests.last.headers["X-Compatibility-Date"], "2020-01-01");
  });

  test("rejects partial books and honors rate limiting on retry", () async {
    adapter.secondStatus = 429;
    final esi = client(MarketServer.serenity);
    await expectLater(esi.orders(587), throwsA(EsiFailure.rateLimited));
    await expectLater(esi.orders(587), throwsA(EsiFailure.rateLimited));
    expect(adapter.requests, hasLength(2));
  });

  test("labels expired pages recovered on network failure", () async {
    adapter.maxAge = 0;
    final esi = client(MarketServer.tranquility);
    await esi.orders(587);
    adapter.offline = true;
    final book = await esi.orders(587);
    expect(book.stale, isTrue);
    expect(book.buys, hasLength(2));
  });

  test("market access requires a type with a resolvable market group", () {
    final data = Collection()
      ..types[1] = pb.Type(typeId: 1, marketGroupId: 5)
      ..types[2] = pb.Type(typeId: 2, marketGroupId: 6)
      ..types[3] = pb.Type(typeId: 3)
      ..marketGroups[5] = MarketGroup(marketGroupId: 5, types: [1]);
    final collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    expect(isMarketable(collection, 1), isTrue);
    for (final id in [2, 3, 4]) {
      expect(isMarketable(collection, id), isFalse);
    }
  });
}
