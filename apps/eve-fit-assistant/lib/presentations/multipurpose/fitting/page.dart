import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

@RoutePage()
class FittingWorkspacePage extends ConsumerStatefulWidget {
  const FittingWorkspacePage({super.key});

  @override
  ConsumerState<FittingWorkspacePage> createState() => _FittingWorkspacePageState();
}

class _FittingWorkspacePageState extends ConsumerState<FittingWorkspacePage> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _selectPage(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      unawaited(
        _pages.animateToPage(
          index,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  void _openImport() => unawaited(showFitImportDialog(context, ref));
  void _createFit() => unawaited(context.router.push(const FitCreationRoute()));

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    const importIcon = Icon(Icons.file_download_outlined);
    if (tokens.wide) {
      return Layout(
        title: loc.frontPageTitleFitting,
        actions: [
          OutlinedButton.icon(
            onPressed: _openImport,
            icon: importIcon,
            label: Text(loc.fitListActionImport),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: _createFit,
            icon: const Icon(Icons.add),
            label: Text(loc.workspaceTabActionCreateFitName),
          ),
          const SizedBox(width: 16),
        ],
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width * .05,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: _WorkspacePanel(
                      title: loc.frontPageTitleFitList,
                      icon: Icons.list_alt_rounded,
                      child: const FitListPage(),
                    ),
                  ),
                  SizedBox(width: tokens.panelGap),
                  Expanded(
                    flex: 2,
                    child: _WorkspacePanel(
                      title: loc.frontPageTitleCharacter,
                      icon: Icons.account_circle_rounded,
                      child: const CharacterPage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Layout(
      title: _index == 0 ? loc.frontPageTitleFitList : loc.frontPageTitleCharacter,
      notificationPredicate: Layout.pageScroll,
      actions: [
        IconButton(onPressed: _openImport, tooltip: loc.fitImportDialogTitle, icon: importIcon),
      ],
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: GestureDetector(
        onDoubleTap: _openImport,
        child: FloatingActionButton(
          onPressed: _createFit,
          tooltip: loc.workspaceTabActionCreateFitName,
          shape: const CircleBorder(),
          child: const Icon(Icons.add),
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        hasCenterAction: true,
        selectedIndex: _index,
        onSelect: _selectPage,
        items: [
          NavigationDestination(
            icon: const Icon(Icons.list_alt_rounded),
            label: loc.frontPageTitleFitList,
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_circle_rounded),
            label: loc.frontPageTitleCharacter,
          ),
        ],
      ),
      child: PageView(
        key: const PageStorageKey<String>("fitting-pages"),
        controller: _pages,
        onPageChanged: (index) => setState(() => _index = index),
        children: const [
          FitListPage(key: PageStorageKey<String>("fits"), bottomPadding: 40),
          CharacterPage(key: PageStorageKey<String>("characters")),
        ],
      ),
    );
  }
}

class _WorkspacePanel extends StatelessWidget {
  const _WorkspacePanel({required this.title, required this.icon, required this.child});

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: tokens.panel,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: Icon(icon, size: 20, color: tokens.accent),
            title: Semantics(header: true, child: Text(title, style: tokens.sectionTitle)),
          ),
          const Divider(height: 1),
          Expanded(child: PrimaryScrollController.none(child: child)),
        ],
      ),
    );
  }
}
