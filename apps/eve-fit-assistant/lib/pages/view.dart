import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/data_status_indicator.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/app_update/app_update_gate.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/setting/page.dart";
import "package:eve_fit_assistant/pages/workspace/multipurpose_page.dart";
import "package:eve_fit_assistant/pages/workspace/page.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

@RoutePage()
class FrontPage extends ConsumerStatefulWidget {
  const FrontPage({super.key});

  @override
  ConsumerState<FrontPage> createState() => _FrontPageState();
}

class _FrontPageState extends ConsumerState<FrontPage> {
  int _currentIndex = 0;
  String _selectedDestinationId = "workspace";
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final presentation = ref.watch(appSettingServiceProvider.select((s) => s.presentation));
    final destinations = _presentations[presentation]!(loc);
    final pageTitles = destinations.map((destination) => destination.title).toList();
    final pages = destinations.map((destination) => destination.page).toList();
    final navigationItems = destinations
        .map((destination) => AppNavigationItem(label: destination.title, icon: destination.icon))
        .toList();
    final selectedIndex = destinations.indexWhere(
      (destination) => destination.id == _selectedDestinationId,
    );
    final resolvedIndex = selectedIndex < 0 ? 0 : selectedIndex;
    if (_currentIndex != resolvedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(resolvedIndex);
        }
        setState(() => _currentIndex = resolvedIndex);
      });
    }

    return AppReleaseUpdateGate(
      child: Scaffold(
        appBar: AppBar(
          leading: const DataStatusIndicator(),
          title: Text(pageTitles[resolvedIndex]),
          titleTextStyle: context.theme.appBarTheme.titleTextStyle?.copyWith(letterSpacing: 5),
        ),
        body: PageView(
          controller: _pageController,
          onPageChanged: (index) => setState(() {
            _currentIndex = index;
            _selectedDestinationId = destinations[index].id;
          }),
          children: pages,
        ),
        // FloatingActionButton: docked in the center (notched BottomAppBar).
        floatingActionButton: destinations[resolvedIndex].showFitActions
            ? Consumer(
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
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: AppBottomNavigationBar(
          items: navigationItems,
          selectedIndex: resolvedIndex,
          onSelect: (index) => _selectPage(index, destinations),
          hasCenterAction: destinations[resolvedIndex].showFitActions,
        ),
      ),
    );
  }

  void _selectPage(int index, List<_Destination> destinations) {
    setState(() {
      _currentIndex = index;
      _selectedDestinationId = destinations[index].id;
    });
    unawaited(
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      ),
    );
  }
}

class _Destination {
  const _Destination({
    required this.id,
    required this.title,
    required this.icon,
    required this.page,
    this.showFitActions = false,
  });

  final String id;
  final String title;
  final IconData icon;
  final Widget page;
  final bool showFitActions;
}

final Map<AppPresentation, List<_Destination> Function(AppLocalizations)> _presentations = {
  AppPresentation.legacy: (loc) => [
    _Destination(
      id: "workspace",
      title: loc.frontPageTitleWorkspace,
      icon: Icons.dashboard_rounded,
      page: const WorkspacePage(),
      showFitActions: true,
    ),
    _Destination(
      id: "fits",
      title: loc.frontPageTitleFitList,
      icon: Icons.list_alt_rounded,
      page: const FitListPage(),
      showFitActions: true,
    ),
    _Destination(
      id: "character",
      title: loc.frontPageTitleCharacter,
      icon: Icons.account_circle_rounded,
      page: const CharacterPage(),
      showFitActions: true,
    ),
    _Destination(
      id: "settings",
      title: loc.frontPageTitleSetting,
      icon: Icons.settings_rounded,
      page: const SettingPage(),
      showFitActions: true,
    ),
  ],
  AppPresentation.multipurpose: (loc) => [
    _Destination(
      id: "workspace",
      title: loc.frontPageTitleWorkspace,
      icon: Icons.dashboard_rounded,
      page: const MultipurposeWorkspacePage(),
    ),
    _Destination(
      id: "settings",
      title: loc.frontPageTitleSetting,
      icon: Icons.settings_rounded,
      page: const SettingPage(),
    ),
  ],
};
