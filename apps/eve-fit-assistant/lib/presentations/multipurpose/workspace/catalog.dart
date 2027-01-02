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

/// Stable names for desktop links. Compact navigation uses the existing routes.
enum WorkspaceTool {
  fitting,
  items,
  market,
  map,
  assistant;

  PageRouteInfo<void> get route => switch (this) {
    fitting => const FittingWorkspaceRoute(),
    items => const TypeDatabaseRoute(),
    market => const MarketCenterRoute(),
    map => StarMapRoute(),
    assistant => const AiRoute(),
  };
}

class WorkspaceEntry {
  const WorkspaceEntry(this.title, this.icon, this.open, {this.hint, this.count = 0, this.tool});

  final String title;
  final IconData icon;
  final VoidCallback open;
  final String? hint;
  final int count;
  final WorkspaceTool? tool;
  String? get routeName => tool?.route.routeName;
}

typedef WorkspaceGroups = Map<String, List<WorkspaceEntry>>;

// The rail, search results and recent tools must all honor the same availability gates.
WorkspaceGroups workspaceTools(
  BuildContext context,
  WidgetRef ref, {
  ValueChanged<WorkspaceTool>? onOpen,
}) {
  final loc = context.l10n;
  WorkspaceEntry tool(String title, IconData icon, WorkspaceTool target, {required String hint}) =>
      WorkspaceEntry(
        title,
        icon,
        () {
          if (onOpen != null) {
            onOpen(target);
          } else {
            unawaited(context.router.push(target.route));
          }
        },
        hint: hint,
        tool: target,
      );
  return {
    loc.workspaceShips: [
      tool(
        loc.frontPageTitleFitting,
        Icons.precision_manufacturing_outlined,
        WorkspaceTool.fitting,
        hint: loc.workspaceFittingHint,
      ),
      if (NativeEngineAvailability.available)
        tool(
          loc.workspaceTabAiChatTitle,
          Icons.smart_toy_outlined,
          WorkspaceTool.assistant,
          hint: loc.workspaceAssistantHint,
        ),
    ],
    if (!kIsWeb && ref.watch(marketPriceServerProvider).asData?.value != null)
      loc.workspaceTrade: [
        tool(
          loc.marketCenter,
          Icons.storefront_outlined,
          WorkspaceTool.market,
          hint: loc.workspaceMarketHint,
        ),
      ],
    loc.workspaceUniverse: [
      tool(
        loc.workspaceTabTypeDatabaseTitle,
        Icons.inventory_2_outlined,
        WorkspaceTool.items,
        hint: loc.workspaceDatabaseHint,
      ),
      if (ref.watch(hasStarMapProvider))
        tool(loc.starMap, Icons.hub_outlined, WorkspaceTool.map, hint: loc.workspaceMapHint),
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
