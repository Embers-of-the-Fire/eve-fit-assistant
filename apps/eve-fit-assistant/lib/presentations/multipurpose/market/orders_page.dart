import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_order_format.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/features/workspace/activity.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/type_icon.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart" show localeProvider;
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

Future<void> showMultipurposeMarketOrders(
  BuildContext context,
  int typeId, {
  WorkspaceOrderSide side = WorkspaceOrderSide.sell,
}) {
  final container = ProviderScope.containerOf(context);
  final collection = container.read(repoCollectionProvider);
  final type = collection?.getType(typeId);
  final server = container.read(marketPriceServerProvider).asData?.value;
  if (type != null && server != null) {
    final itemName =
        container
            .read(localizationDbServiceProvider)
            .value
            ?.localizedNameCached(type.typeName.id, container.read(localeProvider).name) ??
        context.l10n.fallbackTypeName(typeId: typeId);
    recordWorkspaceOpen(
      context,
      container.read(workspaceManagerProvider.notifier),
      WorkspaceMarketTarget(typeId: typeId, regionId: MarketServer.regionId, side: side),
      title: switch (side) {
        WorkspaceOrderSide.sell => context.l10n.workspaceMarketSellOrders(item: itemName),
        WorkspaceOrderSide.buy => context.l10n.workspaceMarketBuyOrders(item: itemName),
      },
      subtitle: marketCaption(context, server),
    );
  }
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => MultipurposeMarketOrderPage(typeId: typeId)));
}

class MultipurposeMarketOrderPage extends ConsumerWidget {
  const MultipurposeMarketOrderPage({required this.typeId, super.key});

  final int typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final server = ref.watch(marketPriceServerProvider).asData?.value;
    if (server == null) {
      return Layout(
        title: loc.marketOrders,
        child: Center(child: Text(loc.priceDetailNoData)),
      );
    }
    final orders = ref.watch(marketOrdersProvider(typeId));
    final book = orders.asData?.value;
    final quote = book == null ? ref.watch(marketQuoteProvider(typeId)) : null;
    final sell = book == null ? quote?.value?.sell : book.sells.firstOrNull?.price;
    final buy = book == null ? quote?.value?.buy : book.buys.firstOrNull?.price;
    final loading = quote?.isLoading ?? false;
    void refresh() => ref.invalidate(marketOrdersProvider(typeId));
    final content = orders.when(
      skipLoadingOnRefresh: false,
      data: (data) => _OrderBooks(book: data, wide: tokens.wide),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(
        error: error is ErrorInfo ? error : Errors.unexpected(),
        actions: [ElevatedButton(onPressed: refresh, child: Text(loc.retry))],
      ),
    );
    return Layout(
      title: loc.marketOrders,
      actions: [
        if (tokens.wide)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton.icon(
              onPressed: orders.isLoading ? null : refresh,
              icon: const Icon(Icons.refresh),
              label: Text(loc.marketRefresh),
            ),
          )
        else
          IconButton(
            tooltip: loc.marketRefresh,
            onPressed: orders.isLoading ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
      ],
      child: DefaultTabController(
        length: 2,
        child: _OrderView(
          typeId: typeId,
          server: server,
          source: book == null ? "CEVE" : "ESI",
          sell: sell,
          buy: buy,
          loading: loading,
          stale: book?.stale ?? false,
          wide: tokens.wide,
          child: content,
        ),
      ),
    );
  }
}

class _OrderView extends StatelessWidget {
  const _OrderView({
    required this.typeId,
    required this.server,
    required this.source,
    required this.sell,
    required this.buy,
    required this.loading,
    required this.stale,
    required this.wide,
    required this.child,
  });

  final int typeId;
  final MarketServer server;
  final String source;
  final double? sell;
  final double? buy;
  final bool loading;
  final bool stale;
  final bool wide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final caption = _OrderCaption(server: server, source: source);
    final summary = _OrderSummary(
      typeId: typeId,
      sell: sell,
      buy: buy,
      loading: loading,
      wide: wide,
      caption: wide ? null : caption,
    );
    final cached = stale
        ? Padding(
            padding: EdgeInsets.only(top: wide ? 10 : 0, bottom: wide ? 0 : 8),
            child: Text(
              context.l10n.marketCached,
              style: tokens.support,
              textAlign: wide ? TextAlign.start : TextAlign.center,
            ),
          )
        : const SizedBox.shrink();
    if (!wide) {
      return Column(
        children: [
          summary,
          cached,
          Expanded(child: child),
        ],
      );
    }
    return ConsoleContentFrame(
      padding: EdgeInsets.only(top: tokens.topInset, bottom: tokens.sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          caption,
          const SizedBox(height: 14),
          summary,
          cached,
          SizedBox(height: tokens.sectionGap),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _OrderCaption extends StatelessWidget {
  const _OrderCaption({required this.server, required this.source});

  final MarketServer server;
  final String source;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: tokens.positive, shape: BoxShape.circle),
          child: const SizedBox(width: 7, height: 7),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            "${marketCaption(context, server)} · $source",
            style: tokens.support,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _OrderSummary extends ConsumerWidget {
  const _OrderSummary({
    required this.typeId,
    required this.sell,
    required this.buy,
    required this.loading,
    required this.wide,
    this.caption,
  });

  final int typeId;
  final double? sell;
  final double? buy;
  final bool loading;
  final bool wide;
  final Widget? caption;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    final group = type == null
        ? null
        : ref.watch(repoCollectionProvider.select((c) => c?.getGroup(type.groupId)));
    final sellText = loading ? "…" : marketIsk(sell);
    final buyText = loading ? "…" : marketIsk(buy);
    if (!wide) {
      return Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: MarketTypeIcon(typeId: typeId, size: 56, iconSize: 40),
            title: DefaultTextStyle(
              style: context.theme.textTheme.titleLarge!,
              child: TypeNameText(typeId: typeId),
            ),
            subtitle: group == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: GroupNameText(groupId: type!.groupId),
                  ),
            onLongPress: () => showItemDetailPage(context, typeId: typeId),
          ),
          if (caption != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(child: caption!),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 18),
            child: Row(
              children: [
                Expanded(
                  child: _CompactMetric(label: context.l10n.marketSell, value: sellText),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: tokens.border)),
                  ),
                  child: const SizedBox(height: 44),
                ),
                Expanded(
                  child: _CompactMetric(label: context.l10n.marketBuy, value: buyText),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: tokens.panel,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: Padding(
        padding: tokens.panelPadding,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final stacked = bounds.maxWidth < 720 * scale;
            final item = _WideItemSummary(
              typeId: typeId,
              groupId: group == null ? null : type!.groupId,
            );
            final metrics = [
              _WideMetric(label: context.l10n.marketSell, value: sellText, showBorder: !stacked),
              _WideMetric(label: context.l10n.marketBuy, value: buyText, showBorder: true),
            ];
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  item,
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: metrics[0]),
                      const SizedBox(width: 20),
                      Expanded(child: metrics[1]),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: item),
                for (final metric in metrics) ...[
                  const SizedBox(width: 24),
                  SizedBox(width: 220 * scale.clamp(1, 1.2).toDouble(), child: metric),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WideItemSummary extends StatelessWidget {
  const _WideItemSummary({required this.typeId, required this.groupId});

  final int typeId;
  final int? groupId;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return InkWell(
      onLongPress: () => showItemDetailPage(context, typeId: typeId),
      child: Row(
        children: [
          MarketTypeIcon(typeId: typeId, size: 58, iconSize: 40),
          const SizedBox(width: 16),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DefaultTextStyle(
                  style: tokens.pageTitle,
                  child: TypeNameText(typeId: typeId),
                ),
                if (groupId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: DefaultTextStyle(
                      style: tokens.support,
                      child: GroupNameText(groupId: groupId!),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WideMetric extends StatelessWidget {
  const _WideMetric({required this.label, required this.value, required this.showBorder});

  final String label;
  final String value;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showBorder ? Border(left: BorderSide(color: tokens.border)) : null,
      ),
      child: Padding(
        padding: EdgeInsets.only(left: showBorder ? 24 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: tokens.support),
            const SizedBox(height: 4),
            Text(value, style: tokens.metric),
          ],
        ),
      ),
    );
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _OrderBooks extends StatelessWidget {
  const _OrderBooks({required this.book, required this.wide});

  final MarketBook book;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final sides = [
      (context.l10n.marketSellers, book.sells),
      (context.l10n.marketBuyers, book.buys),
    ];
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, side) in sides.indexed) ...[
            if (index > 0) const SizedBox(width: 16),
            Expanded(
              child: _WideOrderPanel(title: side.$1, orders: side.$2),
            ),
          ],
        ],
      );
    }
    return Column(
      children: [
        TabBar(tabs: [for (final (title, _) in sides) Tab(text: title)]),
        Expanded(
          child: TabBarView(
            children: [for (final (_, orders) in sides) _OrderList(orders: orders, wide: false)],
          ),
        ),
      ],
    );
  }
}

class _WideOrderPanel extends StatelessWidget {
  const _WideOrderPanel({required this.title, required this.orders});

  final String title;
  final List<MarketOrder> orders;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final headerStyle = tokens.groupLabel.copyWith(color: tokens.secondaryText, fontSize: 10);
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: tokens.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: tokens.panelPadding.copyWith(top: 0, bottom: 0),
            title: Semantics(header: true, child: Text(title, style: tokens.sectionTitle)),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: tokens.border),
                bottom: BorderSide(color: tokens.border),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              child: Row(
                children: [
                  Expanded(child: Text(context.l10n.marketPrice.toUpperCase(), style: headerStyle)),
                  Text(
                    context.l10n.marketQuantity.toUpperCase(),
                    style: headerStyle,
                    textAlign: TextAlign.right,
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _OrderList(orders: orders, wide: true)),
        ],
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({required this.orders, required this.wide});

  final List<MarketOrder> orders;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) return Center(child: Text(context.l10n.marketEmpty));
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: orders.length,
      itemBuilder: (_, index) => _OrderTile(order: orders[index], wide: wide),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.wide});

  final MarketOrder order;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final details = Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        Text("${loc.marketExpires}: ${marketOrderRemaining(context, order)}"),
        if (order.minimum > 1) Text("${loc.marketMinimum}: ${order.minimum}"),
        if (order.buy) Text("${loc.marketRange}: ${marketOrderRange(context, order)}"),
      ],
    );
    final values = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            marketIsk(order.price),
            style: wide
                ? tokens.rowTitle.copyWith(fontFeatures: const [FontFeature.tabularFigures()])
                : context.theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          "× ${order.remaining}",
          style: tokens.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
    if (!wide) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: values,
        subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: details),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            values,
            const SizedBox(height: 4),
            DefaultTextStyle(style: tokens.support, child: details),
          ],
        ),
      ),
    );
  }
}
