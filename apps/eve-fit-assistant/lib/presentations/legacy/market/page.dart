import "dart:async";

// Legacy market presentation; route selection lives in pages/view.dart.
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_order_page.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class LegacyMarketCenterPage extends ConsumerWidget {
  const LegacyMarketCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final server = ref.watch(marketPriceServerProvider).asData?.value;
    final collection = ref.watch(repoCollectionProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.marketCenter)),
      body: SafeArea(
        child: server == null || collection == null
            ? Center(child: Text(context.l10n.priceDetailNoData))
            : Column(
                children: [
                  Text(marketCaption(context, server)),
                  Expanded(
                    child: EveSelectList(
                      key: ObjectKey(collection),
                      root: EveSelectListRoot.market,
                      enableSearch: true,
                      validator: (node) =>
                          node is! EveSelectListRootType || isMarketable(collection, node.typeId),
                      shallPopToSelect: (node) => node is EveSelectListRootType,
                      typeSubtitle: (typeId) => MarketQuoteText(typeId: typeId),
                      onSelect: (node) {
                        if (node is EveSelectListRootType) {
                          unawaited(showMarketOrders(context, node.typeId));
                        }
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
