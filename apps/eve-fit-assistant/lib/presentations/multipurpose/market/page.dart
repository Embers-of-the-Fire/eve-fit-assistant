import "dart:async";

import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/search/type_search_field.dart";
import "package:eve_fit_assistant/components/list/search/type_searcher.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/browse.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/orders_page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/sidebar.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeMarketCenterPage extends ConsumerStatefulWidget {
  const MultipurposeMarketCenterPage({super.key});

  @override
  ConsumerState<MultipurposeMarketCenterPage> createState() => _MarketCenterState();
}

class _MarketCenterState extends ConsumerState<MultipurposeMarketCenterPage> {
  List<int> _history = [0];
  final _expandedGroups = <int>{};
  final _searchController = TextEditingController();
  final _searchKey = GlobalKey();
  List<int>? _searchHits;
  RepoCollectionService? _dataCollection;
  MarketBrowseData? _data;

  int get _selectedGroupId => _history.last;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  MarketBrowseData _dataFor(RepoCollectionService collection) {
    final cached = _data;
    if (cached != null && identical(_dataCollection, collection)) return cached;
    final data = MarketBrowseData(collection);
    _dataCollection = collection;
    _data = data;
    final firstMissing = _history.indexWhere((id) => id != 0 && !data.containsGroup(id));
    if (firstMissing > 0) _history = _history.sublist(0, firstMissing);
    return data;
  }

  void _openOrders(int typeId) => unawaited(showMultipurposeMarketOrders(context, typeId));

  void _selectGroup(int id, {required bool descend}) {
    final data = _data;
    if (data == null || !data.containsGroup(id)) return;
    if (id == _selectedGroupId && !descend) return;
    setState(() {
      final existing = _history.indexOf(id);
      if (existing >= 0) {
        _history = _history.sublist(0, existing + 1);
      } else {
        _history.add(id);
      }
      if (descend) {
        var current = _history.last;
        while (data.groups(current).length == 1 && data.types(current).isEmpty) {
          current = data.groups(current).single;
          if (_history.contains(current)) break;
          _history.add(current);
        }
      }
      _expandedGroups.addAll(_history.skip(1));
    });
  }

  void _selectBreadcrumb(int index) {
    if (index < 0 || index >= _history.length - 1) return;
    setState(() {
      _history = _history.sublist(0, index + 1);
      _expandedGroups.addAll(_history.skip(1));
    });
  }

  void _setGroupExpanded(int id, {required bool expanded}) {
    if (_expandedGroups.contains(id) == expanded) return;
    setState(() {
      if (expanded) {
        _expandedGroups.add(id);
      } else {
        _expandedGroups.remove(id);
      }
    });
  }

  Widget _search(EfaTokens tokens) {
    final loc = context.l10n;
    final compact = !tokens.wide;
    final radius = BorderRadius.circular(compact ? 28 : EfaTokens.iconRadius);
    final border = compact
        ? OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none)
        : OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: tokens.control),
          );
    return EveTypeSearchField(
      key: _searchKey,
      controller: _searchController,
      searcher: LocalizationTypeSearcher.fromRef(ref).search,
      style: compact ? null : tokens.body,
      onResults: (hits) => setState(() => _searchHits = hits),
      decoration: !compact && DestinationScope.maybeOf(context) != null
          ? DesktopPane.decoration(context, loc.desktopMarketSearch)
          : InputDecoration(
              isDense: true,
              hintText: loc.typeSearchHint,
              hintStyle: compact ? null : tokens.body.copyWith(color: tokens.secondaryText),
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: compact ? context.theme.colorScheme.surfaceContainerHigh : tokens.panel,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: border,
              enabledBorder: border,
              focusedBorder: compact
                  ? border
                  : border.copyWith(borderSide: BorderSide(color: tokens.accent)),
            ),
    );
  }

  Widget _browser(MarketBrowseData data, {required bool wide}) => MarketBrowserContent(
    data: data,
    history: _history,
    searchHits: _searchHits,
    wide: wide,
    onGroupSelect: (id) => _selectGroup(id, descend: true),
    onTypeSelect: _openOrders,
    onBreadcrumbSelect: _selectBreadcrumb,
  );

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final scope = DestinationScope.maybeOf(context);
    final embedded = scope != null && tokens.wide;
    final server = ref.watch(marketPriceServerProvider).asData?.value;
    final collection = ref.watch(repoCollectionProvider);
    final returnBehavior = ref.watch(
      appSettingServiceProvider.select((setting) => setting.typeListReturnBehavior),
    );
    if (server == null || collection == null) {
      final child = Center(child: Text(loc.priceDetailNoData));
      if (embedded) return DesktopPane(title: loc.marketCenter, child: child);
      return Layout(title: loc.marketCenter, child: child);
    }
    final data = _dataFor(collection);
    final canPop =
        scope?.active == false ||
        _searchHits != null ||
        returnBehavior == TypeListReturnBehavior.exit ||
        _history.length <= 1;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || canPop || _history.length <= 1) return;
        setState(() => _history.removeLast());
      },
      child: embedded
          ? DesktopPane(
              title: loc.marketCenter,
              search: _search(tokens),
              child: _buildWide(context, tokens, data, server),
            )
          : Layout(
              title: loc.marketCenter,
              child: tokens.wide
                  ? _buildWide(context, tokens, data, server)
                  : _buildCompact(context, tokens, data, server),
            ),
    );
  }

  Widget _buildCompact(
    BuildContext context,
    EfaTokens tokens,
    MarketBrowseData data,
    MarketServer server,
  ) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: _MarketCaption(server: server),
      ),
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: _search(tokens)),
      Expanded(child: _browser(data, wide: false)),
    ],
  );

  Widget _buildWide(
    BuildContext context,
    EfaTokens tokens,
    MarketBrowseData data,
    MarketServer server,
  ) {
    final embedded = DestinationScope.maybeOf(context) != null;
    final detail = Card.outlined(
      key: const ValueKey("market-detail-panel"),
      margin: EdgeInsets.zero,
      color: tokens.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: ListTileTheme.merge(
        titleTextStyle: tokens.rowTitle,
        subtitleTextStyle: tokens.support,
        iconColor: tokens.secondaryText,
        minTileHeight: tokens.rowMinHeight,
        child: _browser(data, wide: true),
      ),
    );
    final content = Column(
      children: [
        if (!embedded)
          Row(
            children: [
              Expanded(child: _MarketPageTitle(marketGroupId: _selectedGroupId)),
              const SizedBox(width: 24),
              SizedBox(width: 320, child: _search(tokens)),
            ],
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _MarketCaption(server: server),
          ),
        ),
        SizedBox(height: tokens.sectionGap),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 280,
                child: KeyedSubtree(
                  key: const ValueKey("market-sidebar"),
                  child: MarketGroupSidebar(
                    key: ObjectKey(data),
                    data: data,
                    selectedGroupId: _selectedGroupId,
                    expandedGroups: Set.unmodifiable(_expandedGroups),
                    onSelect: (id) => _selectGroup(id, descend: false),
                    onExpansionChanged: _setGroupExpanded,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: detail),
            ],
          ),
        ),
      ],
    );
    if (embedded) return Padding(padding: const EdgeInsets.all(20), child: content);
    return ConsoleContentFrame(
      padding: EdgeInsets.only(top: tokens.topInset, bottom: tokens.sectionGap),
      child: content,
    );
  }
}

class _MarketCaption extends StatelessWidget {
  const _MarketCaption({required this.server});

  final MarketServer server;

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
            marketCaption(context, server),
            style: tokens.support,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _MarketPageTitle extends StatelessWidget {
  const _MarketPageTitle({required this.marketGroupId});

  final int marketGroupId;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Semantics(
      header: true,
      child: DefaultTextStyle(
        style: tokens.pageTitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.workspaceTrade.toUpperCase(), style: tokens.groupLabel),
            const SizedBox(height: 2),
            if (marketGroupId == 0)
              Text(context.l10n.marketCenter)
            else
              MarketGroupNameText(marketGroupId: marketGroupId),
          ],
        ),
      ),
    );
  }
}
