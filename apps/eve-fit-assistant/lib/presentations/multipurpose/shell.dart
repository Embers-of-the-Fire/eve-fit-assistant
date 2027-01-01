import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/data_status_indicator.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/pages/ai/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/setting/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/fitting/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/starmap/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/page.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeShell extends ConsumerStatefulWidget {
  const MultipurposeShell({this.tool, this.routedPage, super.key});

  final String? tool;
  final Widget? routedPage;

  @override
  ConsumerState<MultipurposeShell> createState() => _MultipurposeShellState();
}

class _MultipurposeShellState extends ConsumerState<MultipurposeShell> {
  static const _bottom = ["home", "community", "settings"];
  late String _current = widget.tool ?? _bottom.first;
  final _recent = <String>[];
  final _visited = <String>{};
  final _workspaceKey = GlobalKey();
  LocalHistoryEntry? _history;

  // Let a tool's own PopScope (e.g. market groups) handle Back first. Only
  // the final pop inside the front route returns to Workspace.
  void _syncHistory(bool needed) {
    if (needed == (_history != null)) return;
    if (!needed) {
      _clearHistory();
      return;
    }
    final route = ModalRoute.of(context)!;
    final entry = LocalHistoryEntry(
      onRemove: () {
        if (_history == null) return;
        _history = null;
        _back();
      },
    );
    _history = entry;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_history == entry && route.isActive) route.addLocalHistoryEntry(entry);
    });
  }

  void _clearHistory() {
    final entry = _history;
    _history = null;
    entry?.remove();
  }

  @override
  void dispose() {
    _clearHistory();
    super.dispose();
  }

  @override
  void didUpdateWidget(MultipurposeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tool != widget.tool) _current = widget.tool ?? _bottom.first;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AutoRoute shares query parameters across the stack and clears them
    // on pop. Restore the visible destination without adding a history step.
    if (ModalRoute.isCurrentOf(context) != true || widget.tool == null) return;
    final data = context.routeData;
    if (data.name != FrontRoute.name || data.queryParams.optString("tool") != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || context.router.current != data || widget.tool == null) return;
      unawaited(context.router.replace(FrontRoute(tool: widget.tool)));
    });
  }

  // Updating the existing front route keeps the shell mounted. Details still
  // push their normal routes and return to the invoking destination.
  void _navigate(String? tool) {
    FocusManager.instance.primaryFocus?.unfocus();
    final router = context.router;
    if (context.routeData.name == FrontRoute.name && widget.tool == tool) {
      // Compact swipes change the selected tab without changing the URL.
      setState(() => _current = tool ?? _bottom.first);
      return;
    }
    final target = FrontRoute(tool: tool);
    if (router.stack.any((page) => page.name == FrontRoute.name)) {
      unawaited(router.navigate(target));
    } else {
      unawaited(router.replace(target));
    }
  }

  void _back() => _navigate(null);

  void _remember(String route) => setState(() {
    _recent
      ..remove(route)
      ..insert(0, route);
    if (_recent.length > 3) _recent.removeLast();
  });

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final t = EfaTokens.of(context);
    final unread = kIsWeb ? 0 : ref.watch(unreadAnnouncementCountProvider);
    final tools = workspaceTools(
      context,
      ref,
      onOpen: (tool) {
        _remember(tool.route.routeName);
        if (t.wide) {
          _navigate(tool.name);
        } else {
          unawaited(context.router.push(tool.route));
        }
      },
    );
    final available = {
      for (final entry in tools.values.expand((group) => group)) entry.tool!: entry,
    };
    final workspace = MultipurposeWorkspacePage(key: _workspaceKey, tools: tools, recent: _recent);
    final entries = {
      "home": WorkspaceEntry(loc.workspaceHome, Icons.dashboard_rounded, _back),
      for (final tool in WorkspaceTool.values) tool.name: ?available[tool],
      "community": WorkspaceEntry(
        loc.workspaceCommunity,
        Icons.groups_rounded,
        () => _navigate("community"),
        count: unread,
      ),
      "settings": WorkspaceEntry(
        loc.frontPageTitleSetting,
        Icons.settings_rounded,
        () => _navigate("settings"),
      ),
    };
    final active = entries.containsKey(_current) ? _current : _bottom.first;
    final compact = !t.wide && _bottom.contains(active);
    _syncHistory(!compact && active != "home" && ModalRoute.isFirstOf(context) == true);
    if (compact) {
      return _CompactShell(
        selected: _bottom.indexOf(active),
        onChanged: (index) => setState(() => _current = _bottom[index]),
        unread: unread,
        workspace: workspace,
      );
    }

    _visited.add(active);
    Widget content(String id) {
      if (id == widget.tool && widget.routedPage != null) return widget.routedPage!;
      return switch (entries[id]!.tool) {
        WorkspaceTool.fitting => const FittingWorkspacePage(),
        WorkspaceTool.items => const MultipurposeTypeDatabasePage(),
        WorkspaceTool.market => const MultipurposeMarketCenterPage(),
        WorkspaceTool.map => const StarMapPage(),
        WorkspaceTool.assistant =>
          t.wide ? DesktopPane(title: loc.aiHubTitle, child: const AiHub()) : const AiPage(),
        null when id == "home" => workspace,
        null when id == "settings" => DesktopPane(
          title: loc.frontPageTitleSetting,
          child: const SettingPage(),
        ),
        null => CommunityPage(unread: unread),
      };
    }

    return Scaffold(
      backgroundColor: t.wide ? Theme.of(context).colorScheme.surface : null,
      body: SafeArea(
        child: Row(
          children: [
            if (t.wide)
              DesktopNavigation(
                destinations: entries.values.toList(),
                selected: entries.keys.toList().indexOf(active),
              ),
            Expanded(
              key: const ValueKey("destinations"),
              // Key the outermost widget so adding/removing a gated tool
              // doesn't move other destinations into new state slots.
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final id in entries.keys)
                    if (_visited.contains(id) && (t.wide || active == id))
                      Visibility(
                        key: ValueKey(id),
                        visible: active == id,
                        maintainState: true,
                        child: DestinationScope(
                          active: active == id,
                          showBack: id != "home" || ModalRoute.isFirstOf(context) == false,
                          child: content(id),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactShell extends StatefulWidget {
  const _CompactShell({
    required this.selected,
    required this.onChanged,
    required this.workspace,
    required this.unread,
  });
  final int selected;
  final ValueChanged<int> onChanged;
  final Widget workspace;
  final int unread;

  @override
  State<_CompactShell> createState() => _CompactShellState();
}

class _CompactShellState extends State<_CompactShell> {
  late final _pageController = PageController(initialPage: widget.selected, keepPage: false);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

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
    final destinations = [
      WorkspaceEntry(loc.workspaceHome, Icons.dashboard_rounded, () => _selectPage(0)),
      WorkspaceEntry(
        loc.workspaceCommunity,
        Icons.groups_rounded,
        () => _selectPage(1),
        count: widget.unread,
      ),
      WorkspaceEntry(loc.frontPageTitleSetting, Icons.settings_rounded, () => _selectPage(2)),
    ];
    Widget icon(WorkspaceEntry item) =>
        Badge(isLabelVisible: item.count > 0, child: Icon(item.icon));
    return Layout(
      title: switch (widget.selected) {
        2 => loc.frontPageTitleSetting,
        1 => loc.workspaceCommunityTitle,
        _ => loc.workspaceBrand,
      },
      actions: const [SizedBox(width: 52, child: DataStatusIndicator())],
      notificationPredicate: Layout.pageScroll,
      bottomNavigationBar: AppBottomNavigationBar(
        items: [
          for (final item in destinations)
            NavigationDestination(icon: icon(item), label: item.title),
        ],
        selectedIndex: widget.selected,
        onSelect: _selectPage,
      ),
      child: PageView(
        controller: _pageController,
        onPageChanged: widget.onChanged,
        children: [
          widget.workspace,
          CommunityPage(unread: widget.unread),
          const SettingPage(),
        ],
      ),
    );
  }
}
