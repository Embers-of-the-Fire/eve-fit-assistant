import "dart:async";

import "package:eve_fit_assistant/components/data_status_indicator.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/pages/setting/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/page.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

class MultipurposeShell extends StatefulWidget {
  const MultipurposeShell({super.key});

  @override
  State<MultipurposeShell> createState() => _MultipurposeShellState();
}

class _MultipurposeShellState extends State<MultipurposeShell> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final pageTitles = [loc.frontPageTitleWorkspace, loc.frontPageTitleSetting];
    const pages = <Widget>[MultipurposeWorkspacePage(), SettingPage()];
    final navigationItems = [
      AppNavigationItem(label: pageTitles[0], icon: Icons.dashboard_rounded),
      AppNavigationItem(label: pageTitles[1], icon: Icons.settings_rounded),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const DataStatusIndicator(),
        title: Text(pageTitles[_currentIndex]),
        titleTextStyle: context.theme.appBarTheme.titleTextStyle?.copyWith(letterSpacing: 5),
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        children: pages,
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        items: navigationItems,
        selectedIndex: _currentIndex,
        onSelect: _selectPage,
      ),
    );
  }

  void _selectPage(int index) {
    unawaited(
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      ),
    );
  }
}
