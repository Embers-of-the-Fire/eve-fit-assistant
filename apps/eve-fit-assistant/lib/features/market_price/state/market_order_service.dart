import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/features/esi/client.dart";
import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/features/market_price/remote/market_order_client.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/riverpod.dart";
import "package:riverpod_annotation/riverpod_annotation.dart";

part "market_order_service.g.dart";

bool isMarketable(RepoCollectionService? collection, int typeId) {
  final type = collection?.getType(typeId);
  return type != null &&
      type.hasMarketGroupId() &&
      collection!.getMarketGroup(type.marketGroupId) != null;
}

@riverpodSingleton
MarketOrderClient? marketOrderClient(Ref ref) {
  final server = ref.watch(marketPriceServerProvider).asData?.value;
  if (server == null) return null;
  return MarketOrderClient(ref.watch(esiClientProvider(server.esi)));
}

@riverpod
Future<MarketBook> marketOrders(Ref ref, int typeId) async {
  final client = ref.watch(marketOrderClientProvider);
  if (client == null) throw Errors.marketOrdersLoadFailed();
  try {
    return await client.orders(typeId);
  } on Object {
    throw Errors.marketOrdersLoadFailed();
  }
}
