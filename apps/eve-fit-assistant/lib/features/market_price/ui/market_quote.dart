import "package:eve_fit_assistant/features/market_price/models/models.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:intl/intl.dart";

final _isk = NumberFormat("#,##0.##", "en");
String marketIsk(double? value) => value == null ? "—" : "${_isk.format(value)} ISK";

String marketCaption(BuildContext context, MarketServer server) {
  final loc = context.l10n;
  final name = switch (server) {
    MarketServer.serenity => loc.marketServerSerenity,
    MarketServer.tranquility => loc.marketServerTranquility,
  };
  return "$name · ${loc.marketRegion}";
}

class MarketQuoteText extends ConsumerWidget {
  const MarketQuoteText({required this.typeId, super.key});
  final int typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(marketQuoteProvider(typeId));
    if (quote.isLoading) return const Text("…");
    return Wrap(
      spacing: 16,
      children: [
        Text("${context.l10n.marketSell}  ${marketIsk(quote.value?.sell)}"),
        Text("${context.l10n.marketBuy}  ${marketIsk(quote.value?.buy)}"),
      ],
    );
  }
}
