import "package:eve_fit_assistant/features/esi/client.dart";
import "package:eve_fit_assistant/features/esi/pagination.dart";
import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";

class MarketOrderClient {
  const MarketOrderClient(this._esi);

  final EsiClient _esi;

  Future<MarketBook> orders(int typeId) async {
    final ids = <int>{};
    final result = await _esi.getAll(
      "markets/${MarketServer.regionId}/orders",
      query: {"type_id": "$typeId", "order_type": "all"},
      decode: (row) {
        final order = MarketOrder.fromJson(row);
        if (order.typeId != typeId || !ids.add(order.id)) {
          throw const FormatException("Inconsistent ESI orders");
        }
        return order;
      },
    );
    return MarketBook(result.items, stale: result.stale);
  }
}
