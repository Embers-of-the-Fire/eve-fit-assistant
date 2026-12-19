import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/widgets.dart";

String marketOrderRemaining(BuildContext context, MarketOrder order) {
  final loc = context.l10n;
  final time = order.expires.difference(DateTime.now());
  return switch (time) {
    Duration(inDays: > 0) =>
      "${time.inDays}${loc.marketDays} ${time.inHours % 24}${loc.marketHours}",
    Duration(inHours: > 0) =>
      "${time.inHours}${loc.marketHours} ${time.inMinutes % 60}${loc.marketMinutes}",
    _ => "${time.isNegative ? 0 : time.inMinutes}${loc.marketMinutes}",
  };
}

String marketOrderRange(BuildContext context, MarketOrder order) {
  final loc = context.l10n;
  return switch (order.range) {
    "station" => loc.marketStation,
    "solarsystem" => loc.marketSystem,
    "region" => loc.marketRegionRange,
    _ => "${order.range} ${loc.marketJumps}",
  };
}
