import "dart:async";

import "package:eve_fit_assistant/components/data_status_indicator.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/pages/setting/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/page.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeShell extends ConsumerStatefulWidget {
  const MultipurposeShell({super.key});

  @override
  ConsumerState<MultipurposeShell> createState() => _MultipurposeShellState();
}

class _MultipurposeShellState extends ConsumerState<MultipurposeShell> {
  int _currentIndex = 0;
  final _pageController = PageController();
  final _recent = <String>[];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _remember(String route) => setState(() {
    _recent
      ..remove(route)
      ..insert(0, route);
    if (_recent.length > 3) _recent.removeLast();
  });

  void _selectPage(int index) {
    FocusScope.of(context).unfocus();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
      return;
    }
    unawaited(
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final t = EfaTokens.of(context);
    const sidebarInset = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    final unread = kIsWeb ? 0 : ref.watch(unreadAnnouncementCountProvider);
    final tools = workspaceTools(context, ref, onOpen: _remember);
    final destinations = [
      WorkspaceEntry(loc.workspaceHome, Icons.dashboard_rounded, () => _selectPage(0)),
      WorkspaceEntry(
        loc.workspaceCommunity,
        Icons.groups_rounded,
        () => _selectPage(1),
        count: unread,
      ),
      WorkspaceEntry(loc.frontPageTitleSetting, Icons.settings_rounded, () => _selectPage(2)),
    ];
    Widget icon(WorkspaceEntry item) =>
        Badge(isLabelVisible: item.count > 0, child: Icon(item.icon));
    NavigationDrawerDestination destination(WorkspaceEntry item) =>
        NavigationDrawerDestination(icon: icon(item), label: Text(item.title));
    return Layout(
      title: switch (_currentIndex) {
        2 => loc.frontPageTitleSetting,
        1 when !t.wide => loc.workspaceCommunityTitle,
        _ => loc.workspaceBrand,
      },
      actions: const [SizedBox(width: 52, child: DataStatusIndicator())],
      notificationPredicate: Layout.pageScroll,
      bottomNavigationBar: t.wide
          ? null
          : AppBottomNavigationBar(
              items: [
                for (final item in destinations)
                  NavigationDestination(icon: icon(item), label: item.title),
              ],
              selectedIndex: _currentIndex,
              onSelect: _selectPage,
            ),
      child: Row(
        children: [
          if (t.wide)
            SizedBox(
              width: 214,
              child: NavigationDrawer(
                elevation: 0,
                backgroundColor: t.navigation,
                indicatorColor: t.selected,
                tilePadding: sidebarInset,
                selectedIndex: _currentIndex,
                onDestinationSelected: _selectPage,
                children: [
                  const SizedBox(height: 8),
                  destination(destinations.first),
                  for (final group in tools.entries) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 12, 6),
                      child: Semantics(
                        header: true,
                        child: Text(group.key.toUpperCase(), style: t.groupLabel),
                      ),
                    ),
                    for (final entry in group.value)
                      Padding(
                        padding: sidebarInset,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          minLeadingWidth: 24,
                          horizontalTitleGap: 12,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
                          ),
                          leading: Icon(entry.icon),
                          title: Text(entry.title),
                          titleTextStyle: t.body,
                          onTap: entry.open,
                        ),
                      ),
                  ],
                  const Divider(),
                  for (final entry in destinations.skip(1)) destination(entry),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              children: [
                MultipurposeWorkspacePage(tools: tools, recent: _recent),
                CommunityPage(unread: unread),
                const SettingPage(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
