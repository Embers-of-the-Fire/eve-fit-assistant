import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

@RoutePage()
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
