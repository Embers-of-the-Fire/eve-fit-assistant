import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/constant/assets.dart";
import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/screen.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

Future<void> showMarketOrders(BuildContext context, int typeId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => MarketOrderPage(typeId: typeId)));

class MarketOrderPage extends ConsumerWidget {
  const MarketOrderPage({required this.typeId, super.key});
  final int typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = context.l10n;
    final server = ref.watch(marketPriceServerProvider).asData?.value;
    if (server == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(loc.priceDetailNoData)),
      );
    }
    final orders = ref.watch(marketOrdersProvider(typeId));
    final book = orders.asData?.value;
    final quote = book == null ? ref.watch(marketQuoteProvider(typeId)) : null;
    final sell = book == null ? quote?.value?.sell : book.sells.firstOrNull?.price;
    final buy = book == null ? quote?.value?.buy : book.buys.firstOrNull?.price;
    final loading = quote?.isLoading ?? false;
    void refresh() => ref.invalidate(marketOrdersProvider(typeId));

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.marketOrders),
        actions: [
          IconButton(
            tooltip: loc.marketRefresh,
            onPressed: orders.isLoading ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            TypeListTile(
              typeId: typeId,
              fallbackLeading: const Image(image: ImageAssets.unknownIcon, height: 40),
              onLongPress: () => showItemDetailPage(context, typeId: typeId),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                "${marketCaption(context, server)} · ${book == null ? 'CEVE' : 'ESI'}",
                style: context.theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, price) in [(loc.marketSell, sell), (loc.marketBuy, buy)])
                    Expanded(
                      child: Column(
                        children: [
                          Text(label, style: context.theme.textTheme.labelMedium),
                          Text(
                            loading ? "…" : marketIsk(price),
                            textAlign: TextAlign.center,
                            style: context.theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (book?.stale ?? false) Text(loc.marketCached),
            Expanded(
              child: orders.when(
                skipLoadingOnRefresh: false,
                data: (data) => _OrderLists(book: data),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error is ErrorInfo ? error : Errors.unexpected(),
                  actions: [ElevatedButton(onPressed: refresh, child: Text(loc.retry))],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderLists extends StatelessWidget {
  const _OrderLists({required this.book});
  final MarketBook book;

  @override
  Widget build(BuildContext context) {
    final sides = [
      (context.l10n.marketSellers, book.sells),
      (context.l10n.marketBuyers, book.buys),
    ];
    Widget list(List<MarketOrder> orders) => orders.isEmpty
        ? Center(child: Text(context.l10n.marketEmpty))
        : ListView.builder(
            itemCount: orders.length,
            itemBuilder: (_, index) => _OrderTile(order: orders[index]),
          );
    if (columnCount(context) >= 2) {
      return Row(
        children: [
          for (final (title, orders) in sides)
            Expanded(
              child: Column(
                children: [
                  Text(title, style: context.theme.textTheme.titleMedium),
                  const Divider(),
                  Expanded(child: list(orders)),
                ],
              ),
            ),
        ],
      );
    }
    return DefaultTabController(
      length: sides.length,
      child: Column(
        children: [
          TabBar(tabs: [for (final (title, _) in sides) Tab(text: title)]),
          Expanded(child: TabBarView(children: [for (final (_, orders) in sides) list(orders)])),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});
  final MarketOrder order;

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final time = order.expires.difference(DateTime.now());
    final remaining = switch (time) {
      Duration(inDays: > 0) =>
        "${time.inDays}${loc.marketDays} ${time.inHours % 24}${loc.marketHours}",
      Duration(inHours: > 0) =>
        "${time.inHours}${loc.marketHours} ${time.inMinutes % 60}${loc.marketMinutes}",
      _ => "${time.isNegative ? 0 : time.inMinutes}${loc.marketMinutes}",
    };
    final range = switch (order.range) {
      "station" => loc.marketStation,
      "solarsystem" => loc.marketSystem,
      "region" => loc.marketRegionRange,
      _ => "${order.range} ${loc.marketJumps}",
    };
    return ListTile(
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [Text(marketIsk(order.price)), Text("× ${order.remaining}")],
      ),
      subtitle: Wrap(
        spacing: 12,
        children: [
          Text("${loc.marketExpires}: $remaining"),
          if (order.minimum > 1) Text("${loc.marketMinimum}: ${order.minimum}"),
          if (order.buy) Text("${loc.marketRange}: $range"),
        ],
      ),
    );
  }
}
