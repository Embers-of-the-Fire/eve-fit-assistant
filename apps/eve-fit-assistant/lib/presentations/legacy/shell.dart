import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/data_status_indicator.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/setting/page.dart";
import "package:eve_fit_assistant/presentations/legacy/workspace/page.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class LegacyShell extends StatefulWidget {
  const LegacyShell({super.key});

  @override
  State<LegacyShell> createState() => _LegacyShellState();
}

class _LegacyShellState extends State<LegacyShell> {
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
    final pageTitles = [
      loc.frontPageTitleWorkspace,
      loc.frontPageTitleFitList,
      loc.frontPageTitleCharacter,
      loc.frontPageTitleSetting,
    ];
    const pages = <Widget>[WorkspacePage(), FitListPage(), CharacterPage(), SettingPage()];
    final navigationItems = [
      AppNavigationItem(label: pageTitles[0], icon: Icons.dashboard_rounded),
      AppNavigationItem(label: pageTitles[1], icon: Icons.list_alt_rounded),
      AppNavigationItem(label: pageTitles[2], icon: Icons.account_circle_rounded),
      AppNavigationItem(label: pageTitles[3], icon: Icons.settings_rounded),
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
      // FloatingActionButton: docked in the center (notched BottomAppBar).
      floatingActionButton: Consumer(
        builder: (context, ref, _) => GestureDetector(
          onDoubleTap: () => showFitImportDialog(context, ref),
          child: FloatingActionButton(
            onPressed: () async {
              if (context.mounted) {
                unawaited(context.router.push(const FitCreationRoute()));
              }
            },
            tooltip: loc.workspaceTabActionCreateFitName,
            shape: const CircleBorder(),
            child: const Icon(Icons.add),
          ),
        ),
      ),
      // Center docked so BottomAppBar shows a notch for the FAB.
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AppBottomNavigationBar(
        items: navigationItems,
        selectedIndex: _currentIndex,
        hasCenterAction: true,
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
