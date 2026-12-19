import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/type_icon.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MarketGroupRow extends ConsumerWidget {
  const MarketGroupRow({
    required this.marketGroupId,
    required this.onTap,
    required this.wide,
    super.key,
  });

  final int marketGroupId;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getMarketGroup(marketGroupId)));
    if (group == null) {
      return ListTile(
        title: Text(context.l10n.fallbackMarketGroupUnavailable(marketGroupId: marketGroupId)),
        onTap: onTap,
      );
    }
    final icon = EveIcon(
      icon: group.icon,
      acceptGraphic: false,
      size: 22,
      fallbackIcon: const Icon(Icons.list),
    );
    final name = MarketGroupNameText(marketGroupId: marketGroupId);
    if (!wide) {
      return ListTile(
        leading: icon,
        title: name,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.icon,
                  borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                ),
                child: SizedBox(
                  width: tokens.iconWell,
                  height: tokens.iconWell,
                  child: Center(child: icon),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: DefaultTextStyle(style: tokens.rowTitle, child: name),
              ),
              const SizedBox(width: 16),
              Icon(Icons.chevron_right, size: 20, color: tokens.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}

class MarketTypeRow extends ConsumerWidget {
  const MarketTypeRow({required this.typeId, required this.onTap, required this.wide, super.key});

  final int typeId;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    final quote = ref.watch(marketQuoteProvider(typeId));
    if (type == null) {
      return ListTile(title: Text(context.l10n.fallbackTypeUnavailable(typeId: typeId)));
    }
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getGroup(type.groupId)));
    final loading = quote.isLoading;
    final sell = loading ? "…" : marketIsk(quote.value?.sell);
    final buy = loading ? "…" : marketIsk(quote.value?.buy);
    final name = TypeNameText(typeId: typeId);
    if (!wide) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: MarketTypeIcon(typeId: typeId),
        title: name,
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _CompactQuote(label: context.l10n.marketSell, value: sell),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CompactQuote(label: context.l10n.marketBuy, value: buy),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
        onLongPress: () => showItemDetailPage(context, typeId: typeId),
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (bounds.maxWidth < 650 * scale) {
          return ListTile(
            leading: MarketTypeIcon(typeId: typeId),
            title: name,
            subtitle: MarketQuoteText(typeId: typeId),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
            onLongPress: () => showItemDetailPage(context, typeId: typeId),
          );
        }
        final columnWidth = 160 * scale.clamp(1, 1.4).toDouble();
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          child: InkWell(
            onTap: onTap,
            onLongPress: () => showItemDetailPage(context, typeId: typeId),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  MarketTypeIcon(typeId: typeId),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DefaultTextStyle(style: tokens.rowTitle, child: name),
                        if (group != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: DefaultTextStyle(
                              style: tokens.support,
                              child: GroupNameText(groupId: type.groupId),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: columnWidth,
                    child: Text(
                      sell,
                      style: tokens.body.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: columnWidth,
                    child: Text(
                      buy,
                      style: tokens.body.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.chevron_right, size: 20, color: tokens.secondaryText),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CompactQuote extends StatelessWidget {
  const _CompactQuote({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class QuoteColumnsHeader extends StatelessWidget {
  const QuoteColumnsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (bounds.maxWidth < 650 * scale) return const SizedBox.shrink();
        final columnWidth = 160 * scale.clamp(1, 1.4).toDouble();
        final style = tokens.groupLabel.copyWith(color: tokens.secondaryText, fontSize: 10);
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Expanded(child: Text(context.l10n.marketItem.toUpperCase(), style: style)),
                const SizedBox(width: 16),
                SizedBox(
                  width: columnWidth,
                  child: Text(
                    context.l10n.marketSell.toUpperCase(),
                    style: style,
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: columnWidth,
                  child: Text(
                    context.l10n.marketBuy.toUpperCase(),
                    style: style,
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 36),
              ],
            ),
          ),
        );
      },
    );
  }
}
