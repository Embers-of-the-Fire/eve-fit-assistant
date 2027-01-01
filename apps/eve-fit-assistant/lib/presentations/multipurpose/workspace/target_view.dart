import "package:efa_fit_snapshot/efa_fit_snapshot.dart";
import "package:eve_fit_assistant/components/localized_text.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/features/platform/providers.dart";
import "package:eve_fit_assistant/features/starmap/data.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/storage/chat/service.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:intl/intl.dart";

class WorkspaceTargetDetails {
  const WorkspaceTargetDetails({
    required this.target,
    required this.title,
    required this.toolLabel,
    required this.gated,
    required this.available,
    required this.resolving,
    this.subtitle,
    this.openedAt,
  });

  final WorkspaceTarget target;
  final String title;
  final String? subtitle;
  final String toolLabel;
  final bool gated;
  final bool available;
  final bool resolving;
  final DateTime? openedAt;
}

WorkspaceArea workspaceAreaForTool(WorkspaceTool tool) => switch (tool) {
  WorkspaceTool.fitting => WorkspaceArea.fitting,
  WorkspaceTool.items => WorkspaceArea.items,
  WorkspaceTool.market => WorkspaceArea.market,
  WorkspaceTool.map => WorkspaceArea.map,
  WorkspaceTool.assistant => WorkspaceArea.assistant,
};

WorkspaceTool? _toolForArea(WorkspaceArea area) => switch (area) {
  WorkspaceArea.fitting => WorkspaceTool.fitting,
  WorkspaceArea.items => WorkspaceTool.items,
  WorkspaceArea.market => WorkspaceTool.market,
  WorkspaceArea.map => WorkspaceTool.map,
  WorkspaceArea.assistant => WorkspaceTool.assistant,
  WorkspaceArea.community => null,
};

WorkspaceEntry? _catalogEntry(BuildContext context, WidgetRef ref, WorkspaceArea area) {
  final tool = _toolForArea(area);
  if (tool == null) return null;
  for (final entry in workspaceTools(context, ref).values.expand((entries) => entries)) {
    if (entry.tool == tool) return entry;
  }
  return null;
}

String workspaceAreaLabel(BuildContext context, WidgetRef ref, WorkspaceArea area) {
  if (area == WorkspaceArea.community) return context.l10n.workspaceCommunity;
  return _catalogEntry(context, ref, area)?.title ?? area.name;
}

String? _typeName(WidgetRef ref, int typeId, String locale) {
  final nameId = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)?.typeName.id));
  if (nameId == null) return null;
  return watchLocalizedName(ref, id: nameId, locale: locale);
}

WorkspaceTargetDetails workspaceTargetDetails(
  BuildContext context,
  WidgetRef ref,
  WorkspaceTarget target, {
  required String titleFallback,
  String? subtitleFallback,
  DateTime? openedAt,
}) {
  final loc = context.l10n;
  final locale = context.locale.languageCode;
  final entry = _catalogEntry(context, ref, target.area);
  final gated = target.area != WorkspaceArea.community && entry == null;
  final toolLabel = workspaceAreaLabel(context, ref, target.area);
  var title = titleFallback;
  String? subtitle = subtitleFallback;
  var available = !gated;
  var resolving = false;

  switch (target) {
    case WorkspaceToolTarget():
      title = entry?.title ?? titleFallback;
      subtitle = entry?.hint ?? subtitleFallback;
      available = entry != null;
    case WorkspaceFitTarget(:final fitId):
      final metadata = ref.watch(fitRegistryManagerProvider.select((r) => r.fits[fitId]));
      available = metadata != null;
      if (metadata != null) {
        title = metadata.name;
        subtitle = _typeName(ref, metadata.shipTypeId, locale) ?? subtitleFallback;
      }
    case WorkspaceItemTarget(:final typeId):
      final collection = ref.watch(repoCollectionProvider);
      final type = collection?.getType(typeId);
      resolving = collection == null;
      available = type != null;
      if (type != null) {
        title = _typeName(ref, typeId, locale) ?? titleFallback;
      }
    case WorkspaceMarketTarget(:final typeId, :final side):
      final collection = ref.watch(repoCollectionProvider);
      final serverAsync = ref.watch(marketPriceServerProvider);
      final server = serverAsync.asData?.value;
      final type = collection?.getType(typeId);
      resolving = collection == null || serverAsync.isLoading;
      available =
          server != null &&
          target.regionId == MarketServer.regionId &&
          isMarketable(collection, typeId);
      final itemName = type == null
          ? titleFallback
          : _typeName(ref, typeId, locale) ?? titleFallback;
      title = switch (side) {
        WorkspaceOrderSide.sell => loc.workspaceMarketSellOrders(item: itemName),
        WorkspaceOrderSide.buy => loc.workspaceMarketBuyOrders(item: itemName),
      };
      if (server != null) subtitle = marketCaption(context, server);
    case WorkspaceRouteTarget(:final originId, :final destinationId):
      final atlasAsync = ref.watch(starAtlasProvider);
      final atlas = atlasAsync.asData?.value;
      resolving = atlasAsync.isLoading;
      final origin = atlas?.systems[originId];
      final destination = atlas?.systems[destinationId];
      final jumps = origin == null || destination == null
          ? null
          : atlas!.gateJumps(originId, destinationId);
      available = origin != null && destination != null && jumps != null;
      if (origin != null && destination != null) {
        title = "${atlas!.names[originId]} → ${atlas.names[destinationId]}";
      }
      if (jumps != null) {
        subtitle = jumps == 0 ? loc.workspaceRouteNoGate : loc.workspaceRouteSummary(count: jumps);
      }
    case WorkspaceConversationTarget(:final conversationId):
      final conversations = ref.watch(chatStorageServiceProvider);
      final conversation = conversations.where((entry) => entry.id == conversationId).firstOrNull;
      available = conversation != null;
      if (conversation != null) {
        title = conversation.title;
        subtitle =
            subtitleFallback ??
            (conversation.model.isEmpty ? loc.chatPageTitle : conversation.model);
      }
    case WorkspaceCommunityTarget(:final postId):
      if (postId == null) {
        title = loc.workspaceDiscussion;
        subtitle = subtitleFallback ?? loc.workspaceDiscussionHint;
        available = true;
      } else {
        final postAsync = ref.watch(platformPostProvider(postId));
        final post = postAsync.asData?.value;
        resolving = postAsync.isLoading;
        available = post != null;
        if (post != null) {
          title = post.snapshot.header.fitName;
          subtitle = resolveSnapshotName(post.snapshot.ship.type.names, context.locale);
        }
      }
  }

  return WorkspaceTargetDetails(
    target: target,
    title: title,
    subtitle: subtitle,
    toolLabel: toolLabel,
    gated: gated,
    available: available && !gated,
    resolving: resolving,
    openedAt: openedAt,
  );
}

String workspaceRelativeTime(BuildContext context, DateTime openedAt) {
  final loc = context.l10n;
  final elapsed = DateTime.now().toUtc().difference(openedAt.toUtc());
  final minutes = elapsed.inMinutes < 0 ? 0 : elapsed.inMinutes;
  if (minutes < 60) {
    return minutes == 0 ? loc.workspaceTimeJustNow : loc.workspaceTimeMinutesAgo(count: minutes);
  }
  final hours = elapsed.inHours;
  if (hours < 24) return loc.workspaceTimeHoursAgo(count: hours);
  final days = elapsed.inDays;
  if (days < 7) {
    return days == 1 ? loc.workspaceTimeYesterday : loc.workspaceTimeDaysAgo(count: days);
  }
  return DateFormat.yMMMd(context.locale.toString()).format(openedAt.toLocal());
}

class WorkspaceToolIcon extends StatelessWidget {
  const WorkspaceToolIcon({required this.area, this.size = 44, super.key});

  final WorkspaceArea area;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final (background, foreground) = light
        ? (scheme.primaryContainer, scheme.onPrimaryContainer)
        : switch (area) {
            WorkspaceArea.fitting => (const Color(0xFF2B425B), const Color(0xFFD7E9FF)),
            WorkspaceArea.items => (const Color(0xFF22434D), const Color(0xFFA4E4F0)),
            WorkspaceArea.market => (const Color(0xFF214539), const Color(0xFF99E5C8)),
            WorkspaceArea.map => (const Color(0xFF493D29), const Color(0xFFF6CE8A)),
            WorkspaceArea.assistant => (const Color(0xFF413459), const Color(0xFFD6BDFD)),
            WorkspaceArea.community => (const Color(0xFF4F3542), const Color(0xFFFFC0DA)),
          };
    final icon = switch (area) {
      WorkspaceArea.fitting => Icons.precision_manufacturing_outlined,
      WorkspaceArea.items => Icons.inventory_2_outlined,
      WorkspaceArea.market => Icons.storefront_outlined,
      WorkspaceArea.map => Icons.hub_outlined,
      WorkspaceArea.assistant => Icons.smart_toy_outlined,
      WorkspaceArea.community => Icons.groups_rounded,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon, size: size * .52, color: foreground),
    );
  }
}
