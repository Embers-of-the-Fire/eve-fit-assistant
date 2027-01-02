import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";

/// Content without a viewport. This lets a single examination and its
/// overview share one scroll owner on compact screens, including lazy lists.
class InspectorSection {
  InspectorSection(Object id, String label, Widget child, {IconData? icon})
    : this.sliver(id, label, SliverToBoxAdapter(child: child), icon: icon);

  const InspectorSection.sliver(this.id, this.label, this.sliver, {this.icon});

  final Object id;
  final String label;
  final Widget sliver;
  final IconData? icon;
}

class Inspector extends StatefulWidget {
  const Inspector({
    required this.perspectives,
    this.overview,
    this.initialView,
    this.singlePane = false,
    super.key,
  });

  final InspectorSection? overview;
  final List<InspectorSection> perspectives;
  final Object? initialView;

  /// Show the overview and perspectives as peers beside a collection.
  final bool singlePane;

  @override
  State<Inspector> createState() => _InspectorState();
}

class _InspectorState extends State<Inspector> {
  // Localized labels and the indices of optional editors can both change.
  // Keep the compact destination separate from the last examination.
  Object? _selected;
  Object? _examination;
  double _drag = 0;
  final _mountedSections = <Object, GlobalKey>{};
  final _sectionControllers = <Object, ScrollController>{};
  final _readingOffsets = <Object, double>{};
  final _combinedController = ScrollController();
  Object? _readingSection;
  bool? _combinedLayout;

  @override
  void initState() {
    super.initState();
    _selected = _examination = widget.initialView;
    _combinedController.addListener(_rememberCombinedOffset);
  }

  @override
  void dispose() {
    _combinedController.dispose();
    for (final controller in _sectionControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(Inspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ids = {for (final view in widget.perspectives) view.id, ?widget.overview?.id};
    _mountedSections.removeWhere((id, _) => !ids.contains(id));
    _readingOffsets.removeWhere((id, _) => !ids.contains(id));
    if (!ids.contains(_selected)) _selected = null;
    if (!ids.contains(_examination)) _examination = null;
    if (!ids.contains(_readingSection)) _readingSection = null;
  }

  void _select(InspectorSection section) {
    setState(() {
      _selected = section.id;
      if (section.id != widget.overview?.id) _examination = section.id;
    });
  }

  // Move the same subtree between panels, tabs and the combined compact
  // scroll view. In particular, keep edit controllers and tree expansion.
  Widget _content(InspectorSection section) => KeyedSubtree(
    key: _mountedSections.putIfAbsent(section.id, GlobalKey.new),
    child: section.sliver,
  );

  ScrollController _sectionController(Object id) => _sectionControllers.putIfAbsent(id, () {
    final controller = ScrollController();
    controller.addListener(() {
      if (!controller.hasClients) return;
      _readingSection = id;
      _readingOffsets[id] = controller.position.pixels;
    });
    return controller;
  });

  double? _precedingScrollExtent(Object id) {
    final render = _mountedSections[id]?.currentContext?.findRenderObject();
    return render is RenderSliver ? render.constraints.precedingScrollExtent : null;
  }

  void _rememberCombinedOffset() {
    if (!_combinedController.hasClients) return;
    final position = _combinedController.position;
    if (!position.hasContentDimensions) return;
    Object? current;
    var preceding = 0.0;
    for (final section in [?widget.overview, ...widget.perspectives]) {
      final start = _precedingScrollExtent(section.id);
      if (start == null || start > position.pixels) continue;
      current = section.id;
      preceding = start;
    }
    if (current == null) return;
    _readingSection = current;
    _readingOffsets[current] = position.pixels - preceding;
  }

  void _restoreCombinedOffset(Object? id, Map<Object, double> offsets) {
    if (id == null || !_combinedController.hasClients) return;
    final position = _combinedController.position;
    final preceding = _precedingScrollExtent(id);
    if (!position.hasContentDimensions || preceding == null) return;
    final target = (preceding + (offsets[id] ?? 0)).clamp(0.0, position.maxScrollExtent);
    if ((position.pixels - target).abs() > 1) position.jumpTo(target);
  }

  void _restoreSectionOffsets(Map<Object, double> offsets) {
    for (final entry in _sectionControllers.entries) {
      final controller = entry.value;
      if (!controller.hasClients || !controller.position.hasContentDimensions) continue;
      final position = controller.position;
      final target = (offsets[entry.key] ?? 0).clamp(0.0, position.maxScrollExtent);
      if ((position.pixels - target).abs() > 1) position.jumpTo(target);
    }
  }

  Widget _body(InspectorSection section) => CustomScrollView(
    key: PageStorageKey(section.id),
    controller: _sectionController(section.id),
    primary: false,
    slivers: [_content(section)],
  );

  Widget _panelBody(InspectorSection section) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(section.label),
      Expanded(child: _body(section)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final overview = widget.overview;
    final views = widget.perspectives;
    final all = [?overview, ...views];
    if (all.isEmpty) return const SizedBox.shrink();
    if (widget.singlePane) {
      _selected ??= all.first.id;
      return all.length == 1 ? _body(all.first) : _switcher(all, _selected!);
    }
    final active = views.where((view) => view.id == _examination).firstOrNull ?? views.firstOrNull;
    _examination = active?.id;
    if (!all.any((view) => view.id == _selected)) {
      _selected = t.wide ? active?.id ?? overview?.id : all.first.id;
    }
    final combined = !t.wide && views.length <= 1;
    final previousCombined = _combinedLayout;
    _combinedLayout = combined;
    if (previousCombined != null && previousCombined != combined) {
      final readingSection = _readingSection ?? overview?.id ?? active?.id;
      final offsets = Map<Object, double>.of(_readingOffsets);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _combinedLayout != combined) return;
        if (combined) {
          _restoreCombinedOffset(readingSection, offsets);
        } else {
          _restoreSectionOffsets(offsets);
        }
      });
    }
    if (!t.wide) {
      if (views.length > 1) return _switcher(all, _selected!);
      return CustomScrollView(
        key: const PageStorageKey("inspector-reading"),
        controller: _combinedController,
        primary: false,
        slivers: [
          for (final section in all) ...[
            if (section != overview) SliverToBoxAdapter(child: _Heading(section.label)),
            _content(section),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (overview != null)
            SizedBox(
              width: constraints.maxWidth * (active == null ? 1 : EfaTokens.overviewFraction),
              child: ConsolePanel(child: _panelBody(overview)),
            ),
          if (overview != null && active != null) SizedBox(width: t.panelGap),
          if (active != null)
            Expanded(
              child: ConsolePanel(
                child: views.length == 1 ? _panelBody(active) : _switcher(views, active.id),
              ),
            ),
        ],
      ),
    );
  }

  Widget _switcher(List<InspectorSection> views, Object selected) {
    final index = views.indexWhere((view) => view.id == selected);
    final t = EfaTokens.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final theme = Theme.of(context);
        final tabStyle = t.wide ? t.rowTitle : theme.textTheme.titleSmall;
        final showIcons = t.wide && !widget.singlePane && views.any((view) => view.icon != null);
        final labelWidths = <Object, double>{};
        var railWidth = EfaTokens.perspectiveRailWidth;
        var railHeight = 0.0;
        for (final view in views) {
          final painter = TextPainter(
            text: TextSpan(text: view.label, style: tabStyle),
            textScaler: scaler,
            textDirection: Directionality.of(context),
          )..layout();
          labelWidths[view.id] = painter.width;
          if (t.wide) {
            if (painter.width + 60 > railWidth) railWidth = painter.width + 60;
            railHeight += (painter.height < 20 ? 20 : painter.height) + 24;
          }
          painter.dispose();
        }
        final tabWidth = constraints.maxWidth / views.length;
        final scrollableTabs =
            widget.singlePane ||
            views.any((view) => (labelWidths[view.id] ?? 0) + (showIcons ? 28 : 0) + 48 > tabWidth);
        // Reserve enough space for two comparable values and a leading icon.
        final rail =
            !widget.singlePane &&
            t.wide &&
            constraints.maxWidth >= railWidth + 37 * scaler.scale(14) &&
            constraints.maxHeight >= railHeight;
        final body = IndexedStack(
          sizing: StackFit.expand,
          index: index,
          children: [
            for (final view in views)
              TickerMode(
                key: ValueKey(view.id),
                enabled: view.id == selected,
                child: ExcludeFocus(
                  excluding: view.id != selected,
                  child: view.id == selected || _mountedSections.containsKey(view.id)
                      ? _body(view)
                      : const SizedBox.shrink(),
                ),
              ),
          ],
        );
        if (rail) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: railWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final view in views)
                      Semantics(
                        selected: view.id == selected,
                        button: true,
                        child: Material(
                          color: view.id == selected ? t.selected : Colors.transparent,
                          child: DecoratedBox(
                            key: view.id == selected
                                ? const ValueKey("inspector-selection-indicator")
                                : null,
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: view.id == selected ? t.accent : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: InkWell(
                              onTap: () => _select(view),
                              hoverColor: t.hover,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                                child: Row(
                                  children: [
                                    if (showIcons) ...[
                                      SizedBox(
                                        width: 20,
                                        child: view.icon == null
                                            ? null
                                            : Icon(
                                                view.icon,
                                                size: 20,
                                                color: view.id == selected
                                                    ? t.accent
                                                    : t.navigationText,
                                              ),
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Expanded(
                                      child: Text(
                                        view.label,
                                        style: t.rowTitle.copyWith(
                                          color: view.id == selected ? t.accent : t.navigationText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              VerticalDivider(width: 1, color: t.border),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Heading(views[index].label),
                    Expanded(child: body),
                  ],
                ),
              ),
            ],
          );
        }
        return DefaultTabController(
          key: ValueKey(Object.hashAll(views.map((view) => view.id))),
          length: views.length,
          initialIndex: index,
          child: Column(
            children: [
              TabBar(
                isScrollable: scrollableTabs,
                tabAlignment: scrollableTabs ? TabAlignment.start : TabAlignment.fill,
                labelPadding: EdgeInsets.symmetric(horizontal: scrollableTabs ? 16 : 24),
                labelColor: t.wide ? t.accent : theme.colorScheme.primary,
                unselectedLabelColor: t.wide
                    ? t.navigationText
                    : theme.colorScheme.onSurfaceVariant,
                labelStyle: tabStyle,
                unselectedLabelStyle: tabStyle,
                indicatorColor: t.wide ? t.accent : theme.colorScheme.primary,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: t.wide ? t.border : theme.colorScheme.outlineVariant,
                dividerHeight: 1,
                onTap: (i) => _select(views[i]),
                tabs: [
                  for (final view in views)
                    Tab(
                      height: 32 + scaler.scale(16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (showIcons) ...[
                            SizedBox(
                              width: 20,
                              child: view.icon == null ? null : Icon(view.icon, size: 20),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(view.label),
                        ],
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Builder(
                  builder: (context) => GestureDetector(
                    onHorizontalDragStart: (_) => _drag = 0,
                    onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity == 0 && _drag.abs() < constraints.maxWidth / 4) return;
                      final reverse = Directionality.of(context) == TextDirection.rtl;
                      final left = (velocity == 0 ? _drag : velocity) < 0;
                      final next = index + (left != reverse ? 1 : -1);
                      if (next < 0 || next >= views.length) return;
                      DefaultTabController.of(context).animateTo(next);
                      _select(views[next]);
                    },
                    child: body,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: t.wide
                ? const EdgeInsets.symmetric(horizontal: 20, vertical: 12)
                : const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              text,
              maxLines: t.wide ? 2 : null,
              overflow: t.wide ? TextOverflow.ellipsis : null,
              style: t.wide
                  ? theme.textTheme.headlineSmall?.copyWith(
                      color: t.primaryText,
                      fontWeight: FontWeight.w700,
                    )
                  : theme.textTheme.labelLarge,
            ),
          ),
          if (t.wide) Divider(height: 1, color: t.border),
        ],
      ),
    );
  }
}
