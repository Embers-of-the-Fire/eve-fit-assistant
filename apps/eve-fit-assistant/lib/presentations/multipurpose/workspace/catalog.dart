import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/config/engine_availability.dart";
import "package:eve_fit_assistant/constant/links.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/starmap/data.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class WorkspaceEntry {
  const WorkspaceEntry(
    this.title,
    this.icon,
    this.open, {
    this.hint,
    this.count = 0,
    this.routeName,
  });

  final String title;
  final IconData icon;
  final VoidCallback open;
  final String? hint;
  final int count;
  final String? routeName;
}

typedef WorkspaceGroups = Map<String, List<WorkspaceEntry>>;

// The rail, search results and recent tools must all honor the same availability gates.
WorkspaceGroups workspaceTools(
  BuildContext context,
  WidgetRef ref, {
  ValueChanged<String>? onOpen,
}) {
  final loc = context.l10n;
  WorkspaceEntry tool(String title, IconData icon, PageRouteInfo route, {required String hint}) =>
      WorkspaceEntry(
        title,
        icon,
        () {
          onOpen?.call(route.routeName);
          unawaited(context.router.push(route));
        },
        hint: hint,
        routeName: route.routeName,
      );
  return {
    loc.workspaceShips: [
      tool(
        loc.frontPageTitleFitting,
        Icons.precision_manufacturing_outlined,
        const FittingWorkspaceRoute(),
        hint: loc.workspaceFittingHint,
      ),
      if (NativeEngineAvailability.available)
        tool(
          loc.workspaceTabAiChatTitle,
          Icons.smart_toy_outlined,
          const AiRoute(),
          hint: loc.workspaceAssistantHint,
        ),
    ],
    if (!kIsWeb && ref.watch(marketPriceServerProvider).asData?.value != null)
      loc.workspaceTrade: [
        tool(
          loc.marketCenter,
          Icons.storefront_outlined,
          const MarketCenterRoute(),
          hint: loc.workspaceMarketHint,
        ),
      ],
    loc.workspaceUniverse: [
      tool(
        loc.workspaceTabTypeDatabaseTitle,
        Icons.inventory_2_outlined,
        const TypeDatabaseRoute(),
        hint: loc.workspaceDatabaseHint,
      ),
      if (ref.watch(hasStarMapProvider))
        tool(loc.starMap, Icons.hub_outlined, const StarMapRoute(), hint: loc.workspaceMapHint),
    ],
  };
}

WorkspaceGroups communityLinks(BuildContext context, int unread) {
  final loc = context.l10n;
  return {
    loc.workspaceCommunity: [
      WorkspaceEntry(
        loc.workspaceDiscussion,
        Icons.forum_outlined,
        () => context.router.push(const PlatformFeedRoute()),
        hint: loc.workspaceDiscussionHint,
      ),
      if (!kIsWeb)
        WorkspaceEntry(
          loc.workspaceTabAnnouncementTitle,
          Icons.campaign_outlined,
          () => context.router.push(AnnouncementFeedRoute()),
          count: unread,
        ),
    ],
    loc.workspaceHelp: [
      WorkspaceEntry(
        loc.workspaceTabManualTitle,
        Icons.menu_book_outlined,
        kIsWeb
            ? () => unawaited(openWebManualPage(context))
            : () => context.router.push(const ManualBrowserRoute()),
      ),
      WorkspaceEntry(
        loc.workspaceTabReportTitle,
        Icons.feedback_outlined,
        () => context.router.push(ReportFeedbackRoute()),
      ),
    ],
  };
}
