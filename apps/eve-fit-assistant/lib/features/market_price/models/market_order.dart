class MarketOrder {
  MarketOrder.fromJson(Map<String, dynamic> data)
    : id = data["order_id"] as int,
      typeId = data["type_id"] as int,
      buy = data["is_buy_order"] as bool,
      price = (data["price"] as num).toDouble(),
      remaining = data["volume_remain"] as int,
      minimum = data["min_volume"] as int,
      range = data["range"] as String,
      expires = DateTime.parse(
        data["issued"] as String,
      ).add(Duration(days: data["duration"] as int));

  final int id;
  final int typeId;
  final bool buy;
  final double price;
  final int remaining;
  final int minimum;
  final String range;
  final DateTime expires;
}

class MarketBook {
  MarketBook(Iterable<MarketOrder> orders, {required this.stale})
    : sells = orders.where((o) => !o.buy).toList()..sort((a, b) => a.price.compareTo(b.price)),
      buys = orders.where((o) => o.buy).toList()..sort((a, b) => b.price.compareTo(a.price));

  final List<MarketOrder> sells;
  final List<MarketOrder> buys;
  final bool stale;
}
