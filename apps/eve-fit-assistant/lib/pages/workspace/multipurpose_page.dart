import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/badge/notification_dot.dart";
import "package:eve_fit_assistant/components/card/homepage_link_card.dart";
import "package:eve_fit_assistant/components/card/homepage_link_grid.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/config/engine_availability.dart";
import "package:eve_fit_assistant/constant/links.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/workspace/data_update_banner.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeWorkspacePage extends ConsumerWidget {
  const MultipurposeWorkspacePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = kIsWeb ? 0 : ref.watch(unreadAnnouncementCountProvider);
    final items = <_WorkspaceEntry>[
      _WorkspaceEntry(
        title: context.l10n.frontPageTitleFitting,
        icon: Icons.precision_manufacturing_outlined,
        onTap: () => Navigator.of(
          context,
        ).push<void>(MaterialPageRoute<void>(builder: (_) => const FittingWorkspacePage())),
      ),
      _WorkspaceEntry(
        title: context.l10n.workspaceTabTypeDatabaseTitle,
        icon: Icons.inventory_2_outlined,
        onTap: () => context.router.push(const TypeDatabaseRoute()),
      ),
      if (NativeEngineAvailability.available)
        _WorkspaceEntry(
          title: context.l10n.workspaceTabAiChatTitle,
          icon: Icons.smart_toy_outlined,
          onTap: () => context.router.push(const AiRoute()),
        ),
      if (!kIsWeb)
        _WorkspaceEntry(
          title: context.l10n.workspaceTabAnnouncementTitle,
          icon: Icons.campaign_outlined,
          onTap: () => context.router.push(AnnouncementFeedRoute()),
          isUpdatesCard: true,
        ),
      _WorkspaceEntry(
        title: context.l10n.workspaceTabPlatformTitle,
        icon: Icons.groups_outlined,
        onTap: () => context.router.push(const PlatformFeedRoute()),
      ),
      _WorkspaceEntry(
        title: context.l10n.workspaceTabManualTitle,
        icon: Icons.menu_book_outlined,
        onTap: kIsWeb
            ? () => unawaited(openWebManualPage(context))
            : () => context.router.push(const ManualBrowserRoute()),
      ),
      _WorkspaceEntry(
        title: context.l10n.workspaceTabReportTitle,
        icon: Icons.feedback_outlined,
        onTap: () => context.router.push(ReportFeedbackRoute()),
      ),
    ];
    final grid = HomepageLinkGrid(
      itemCount: items.length,
      itemBuilder: (context, index, {compact = false}) {
        final item = items[index];
        Widget card = HomepageLinkCard(
          title: item.title,
          icon: item.icon,
          onTap: item.onTap,
          compact: compact,
        );
        if (item.isUpdatesCard && unreadCount > 0) {
          card = NotificationDot(count: unreadCount, badgeRadius: 13, child: card);
        }
        return card;
      },
    );
    return Column(
      children: [
        const DataUpdateBanner(),
        Expanded(child: grid),
      ],
    );
  }
}

class FittingWorkspacePage extends StatefulWidget {
  const FittingWorkspacePage({super.key});

  @override
  State<FittingWorkspacePage> createState() => _FittingWorkspacePageState();
}

class _FittingWorkspacePageState extends State<FittingWorkspacePage> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.frontPageTitleFitting)),
    body: PageView(
      controller: _pageController,
      onPageChanged: (index) => setState(() => _selectedIndex = index),
      children: const [FitListPage(), CharacterPage()],
    ),
    floatingActionButton: Consumer(
      builder: (context, ref, _) => GestureDetector(
        onDoubleTap: () => showFitImportDialog(context, ref),
        child: FloatingActionButton(
          onPressed: () => unawaited(context.router.push(const FitCreationRoute())),
          tooltip: context.l10n.workspaceTabActionCreateFitName,
          shape: const CircleBorder(),
          child: const Icon(Icons.add),
        ),
      ),
    ),
    floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    bottomNavigationBar: AppBottomNavigationBar(
      items: [
        AppNavigationItem(label: context.l10n.frontPageTitleFitList, icon: Icons.list_alt_rounded),
        AppNavigationItem(
          label: context.l10n.frontPageTitleCharacter,
          icon: Icons.account_circle_rounded,
        ),
      ],
      selectedIndex: _selectedIndex,
      hasCenterAction: true,
      onSelect: (index) {
        unawaited(
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          ),
        );
      },
    ),
  );
}

class _WorkspaceEntry {
  const _WorkspaceEntry({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isUpdatesCard = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isUpdatesCard;
}
