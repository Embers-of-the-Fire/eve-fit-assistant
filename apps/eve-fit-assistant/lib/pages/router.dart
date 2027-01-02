import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/features/deeplink/deeplink_meta.dart";
import "package:eve_fit_assistant/features/manual/repository/manual_feedback_api.dart";
import "package:eve_fit_assistant/pages/ai/page.dart";
import "package:eve_fit_assistant/pages/ai/settings_page.dart";
import "package:eve_fit_assistant/pages/chat/chat_history_page.dart";
import "package:eve_fit_assistant/pages/chat/chat_page.dart";
import "package:eve_fit_assistant/pages/fit/page.dart";
import "package:eve_fit_assistant/pages/platform/feed_page.dart";
import "package:eve_fit_assistant/pages/platform/post_page.dart";
import "package:eve_fit_assistant/pages/platform/ship_page.dart";
import "package:eve_fit_assistant/pages/platform/ships_page.dart";
import "package:eve_fit_assistant/pages/report/external_links_page.dart";
import "package:eve_fit_assistant/pages/setting/account/login_page.dart";
import "package:eve_fit_assistant/pages/setting/account/page.dart";
import "package:eve_fit_assistant/pages/setting/account/register_page.dart";
import "package:eve_fit_assistant/pages/setting/account/reset_page.dart";
import "package:eve_fit_assistant/pages/setting/app-settings/collect_logs_page.dart";
import "package:eve_fit_assistant/pages/setting/app-settings/page.dart";
import "package:eve_fit_assistant/pages/setting/app-settings/remote_content.dart";
import "package:eve_fit_assistant/pages/setting/channel_overview/page.dart";
import "package:eve_fit_assistant/pages/setting/data/channel_metadata.dart";
import "package:eve_fit_assistant/pages/setting/data/checkout_history.dart";
import "package:eve_fit_assistant/pages/setting/data/checkout_management.dart";
import "package:eve_fit_assistant/pages/setting/data/storage.dart";
import "package:eve_fit_assistant/pages/setting/developer-tools/page.dart";
import "package:eve_fit_assistant/pages/setting/developer/page.dart";
import "package:eve_fit_assistant/pages/view.dart";
import "package:eve_fit_assistant/presentations/multipurpose/fitting/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/shell.dart";
import "package:eve_fit_assistant/presentations/multipurpose/starmap/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

part "router.gr.dart";

/// Keep public paths and generated arguments intact. A direct tool link can
/// enter the desktop shell even when there's no front route underneath it.
/// Simple details opt in to the rail and keep their own Back and app bar.
PageInfo _desktop(PageInfo page, {WorkspaceTool? tool, String section = "settings"}) =>
    page.copyWith(
      builder: (data) => Consumer(
        builder: (context, ref, child) {
          final mode = ref.watch(appSettingServiceProvider.select((s) => s.presentation));
          if (mode == AppPresentation.legacy || !EfaTokens.of(context).wide) return child!;
          return MultipurposeShell(
            tool: tool?.name ?? section,
            // The assistant uses its hub directly inside the desktop header.
            routedPage: page.name == AiRoute.name ? null : child,
          );
        },
        // Move the routed page into or out of the rail without losing its state.
        child: KeyedSubtree(key: GlobalObjectKey(data), child: page.builder(data)),
      ),
    );

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  final List<AutoRoute> routes = [
    AutoRoute(
      path: "/",
      page: FrontRoute.page,
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Workspace",
          usage: "the main workspace and available tools",
        ),
      },
    ),
    AutoRoute(
      path: "/workspace/market",
      page: _desktop(MarketCenterRoute.page, tool: WorkspaceTool.market),
    ),
    AutoRoute(
      path: "/workspace/starmap",
      page: _desktop(StarMapRoute.page, tool: WorkspaceTool.map),
    ),
    AutoRoute(
      path: "/workspace/fitting",
      page: _desktop(FittingWorkspaceRoute.page, tool: WorkspaceTool.fitting),
      guards: [
        AutoRouteGuard.simple((resolver, router) {
          final allowed = AppSettingService.appSetting.presentation == AppPresentation.multipurpose;
          if (!allowed) {
            unawaited(router.navigate(FrontRoute()));
          }
          resolver.next(allowed);
        }),
      ],
    ),
    AutoRoute(
      path: "/workspace/create-fit",
      page: _desktop(FitCreationRoute.page, tool: WorkspaceTool.fitting),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(title: "Create fit", usage: "create a new fit for a ship"),
      },
    ),
    AutoRoute(
      path: "/workspace/create-fit/:shipId",
      page: _desktop(FitCreationDetailsRoute.page, tool: WorkspaceTool.fitting),
      usesPathAsKey: true,
    ),
    AutoRoute(
      path: "/types",
      page: _desktop(TypeDatabaseRoute.page, tool: WorkspaceTool.items),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Item database",
          usage: "browse, search, filter and sort all EVE types",
        ),
      },
    ),
    AutoRoute(
      path: "/setting/app-settings",
      page: _desktop(AppSettingsRoute.page),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "App settings",
          usage: "application preferences such as language and appearance",
        ),
      },
    ),
    AutoRoute(
      path: "/ai",
      page: _desktop(AiRoute.page, tool: WorkspaceTool.assistant),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "AI assistant",
          usage: "the AI assistant hub: chat, history and configuration",
        ),
      },
    ),
    AutoRoute(
      path: "/ai/settings",
      page: _desktop(AiChatSettingsRoute.page, tool: WorkspaceTool.assistant),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "AI chat settings",
          usage: "configure the AI provider: base URL, model and API key",
        ),
      },
    ),
    AutoRoute(path: "/setting/remote-content", page: _desktop(RemoteContentSettingsRoute.page)),
    AutoRoute(
      path: "/setting/account",
      page: _desktop(AccountRoute.page),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Account",
          usage: "platform account: sign in, register, sign out and delete account",
        ),
      },
    ),
    AutoRoute(path: "/setting/account/login", page: AccountLoginRoute.page),
    AutoRoute(path: "/setting/account/register", page: AccountRegisterRoute.page),
    AutoRoute(path: "/setting/account/reset-password", page: AccountResetPasswordRoute.page),
    AutoRoute(path: "/setting/collect-logs", page: CollectLogsRoute.page),
    AutoRoute(
      path: "/setting/data/storage",
      page: _desktop(StorageManagement.page),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Storage management",
          usage: "manage downloaded data snapshots, checkouts and integrity verification",
        ),
      },
    ),
    AutoRoute(path: "/setting/data/channel-metadata", page: ChannelMetadataRoute.page),
    AutoRoute(path: "/setting/data/checkouts", page: CheckoutManagementRoute.page),
    AutoRoute(path: "/setting/data/checkout-history", page: CheckoutHistoryRoute.page),
    AutoRoute(path: "/setting/developer-tools", page: DeveloperToolsRoute.page),
    AutoRoute(path: "/setting/developer-settings", page: DeveloperSettingsRoute.page),
    AutoRoute(path: "/setting/channel-overview", page: ChannelOverviewRoute.page),
    AutoRoute(
      path: "/setting/version",
      page: _desktop(VersionRoute.page),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Version info",
          usage: "app version and update information",
        ),
      },
    ),
    AutoRoute(path: "/setting/report-feedback", page: ReportFeedbackRoute.page),
    AutoRoute(path: "/setting/report-feedback/external", page: ReportExternalLinksRoute.page),
    AutoRoute(
      path: "/announcements",
      page: _desktop(AnnouncementFeedRoute.page, section: "community"),
    ),
    AutoRoute(
      path: "/platform",
      page: _desktop(PlatformFeedRoute.page, section: "community"),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Platform",
          usage: "the platform community feed of shared fits",
        ),
      },
    ),
    AutoRoute(
      path: "/platform/post/:postId",
      page: _desktop(PlatformPostRoute.page, section: "community"),
      usesPathAsKey: true,
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Platform post",
          usage: "a shared-fit post on the platform, with its snapshot and comments",
        ),
      },
    ),
    AutoRoute(
      path: "/platform/ships",
      page: PlatformShipsRoute.page,
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Platform ships",
          usage: "the platform ship directory: ships with shared fits, searchable",
        ),
      },
    ),
    AutoRoute(
      path: "/platform/ship/:shipTypeId",
      page: PlatformShipRoute.page,
      usesPathAsKey: true,
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Platform ship",
          usage: "a ship's page on the platform, with its shared-fit feed",
        ),
      },
    ),
    AutoRoute(
      path: "/manual",
      page: ManualBrowserRoute.page,
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(title: "Manual", usage: "the in-app user manual home"),
      },
    ),
    AutoRoute(path: "/manual/feedback", page: ManualFeedbackRoute.page),
    AutoRoute(
      path: "/manual/*",
      page: ManualNodeRoute.page,
      usesPathAsKey: true,
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Manual topic",
          usage: "a specific manual page; link to efa://manual/<topic-path> for the topic",
        ),
      },
    ),
    AutoRoute(
      path: "/fitting/current",
      page: _desktop(FitRoute.page, tool: WorkspaceTool.fitting),
    ),
    AutoRoute(
      path: "/chat",
      page: _desktop(ChatRoute.page, tool: WorkspaceTool.assistant),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "AI chat",
          usage: "start or continue an AI assistant conversation",
        ),
      },
    ),
    AutoRoute(
      path: "/chat/history",
      page: _desktop(ChatHistoryRoute.page, tool: WorkspaceTool.assistant),
      meta: const {
        DeepLinkMeta.key: DeepLinkMeta(
          title: "Chat history",
          usage: "browse previous AI assistant conversations",
        ),
      },
    ),
  ];
}

extension RouterExtensions on StackRouter {
  Future<void> popToRootAndPush(PageRouteInfo route) => replaceAll([FrontRoute(), route]);
  Future<void> popToRootAndPushAll(List<PageRouteInfo> routes) =>
      replaceAll([FrontRoute(), ...routes]);
}
