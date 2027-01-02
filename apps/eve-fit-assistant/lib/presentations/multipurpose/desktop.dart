import "dart:async";
import "dart:math" as math;
import "dart:ui" show lerpDouble;

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/data_status_indicator.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Only the current destination handles Back. Inactive destinations stay
/// mounted so their search, filters and scroll positions survive a switch.
class DestinationScope extends InheritedWidget {
  const DestinationScope({
    required this.active,
    required this.showBack,
    required super.child,
    super.key,
  });

  final bool active;
  final bool showBack;

  static DestinationScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DestinationScope>();

  @override
  bool updateShouldNotify(DestinationScope oldWidget) =>
      active != oldWidget.active || showBack != oldWidget.showBack;
}

double _headerHeight(BuildContext context) => math.max(
  MediaQuery.sizeOf(context).height < 700 ? 68 : 80,
  MediaQuery.textScalerOf(context).scale(36) + 16,
);

// A pushed settings detail shares the rail preference with the route below.
final _railPreference = Provider.autoDispose((ref) {
  final expanded = ValueNotifier<bool?>(null);
  ref.onDispose(expanded.dispose);
  return expanded;
});

class DesktopNavigation extends ConsumerWidget {
  const DesktopNavigation({required this.destinations, required this.selected, super.key});

  static const _collapsedWidth = 92.0;
  static const _iconCenter = _collapsedWidth / 2;
  static const _gap = 12.0;

  final List<WorkspaceEntry> destinations;
  final int selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(_railPreference);
    final width = MediaQuery.sizeOf(context).width;
    return ValueListenableBuilder(
      valueListenable: preference,
      builder: (context, value, _) {
        final expanded = value ?? width >= 1200;
        // Match NavigationRail's extension motion while retaining the short
        // labels below the icons and the two separate destination groups.
        return TweenAnimationBuilder<double>(
          tween: Tween(end: expanded ? 1.0 : 0.0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : kThemeAnimationDuration,
          curve: Curves.easeInOut,
          builder: (context, extension, _) =>
              _rail(context, extension, expanded, () => preference.value = !expanded),
        );
      },
    );
  }

  Widget _rail(BuildContext context, double extension, bool expanded, VoidCallback onToggle) {
    final loc = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    double between(double from, double to) => lerpDouble(from, to, extension)!;
    final inset = between(4, 12);
    final indicatorInset = between((_collapsedWidth - 56) / 2, 12);
    final rowHeight = math.max(size.height < 700 ? 48.0 : 52.0, scaler.scale(20) + 12);
    final labelOpacity = const Interval(.5, 1).transform(extension);
    final shortOpacity = const Interval(.5, 1).transform(1 - extension);

    Widget destination(int i) {
      final item = destinations[i];
      final active = i == selected;
      final short = switch (item.tool) {
        WorkspaceTool.items => loc.desktopItems,
        WorkspaceTool.market => loc.desktopMarket,
        WorkspaceTool.map => loc.desktopMap,
        WorkspaceTool.assistant => loc.desktopAssistant,
        WorkspaceTool.fitting => item.title,
        null when i == 0 => loc.desktopHome,
        null when i == destinations.length - 2 => loc.desktopCommunity,
        null => item.title,
      };
      final color = active ? colors.onPrimaryContainer : colors.onSurfaceVariant;
      final indicator = Padding(
        padding: EdgeInsets.symmetric(horizontal: indicatorInset - inset),
        child: Ink(
          height: between(32, rowHeight),
          decoration: ShapeDecoration(
            color: active ? colors.primaryContainer : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: Row(
            children: [
              SizedBox(width: _iconCenter - indicatorInset - 12),
              Badge(
                isLabelVisible: item.count > 0,
                child: Icon(item.icon, size: 24, color: color),
              ),
              if (labelOpacity > 0)
                Expanded(
                  child: Opacity(
                    opacity: labelOpacity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge?.copyWith(color: color),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      return Semantics(
        selected: active,
        button: true,
        label: item.title,
        child: Tooltip(
          message: item.title,
          excludeFromSemantics: true,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(between(20, rowHeight / 2)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: item.open,
              focusColor: colors.primary.withValues(alpha: .25),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    indicator,
                    if (extension < 1)
                      SizedBox(
                        width: _collapsedWidth - 2 * inset,
                        child: Align(
                          heightFactor: 1 - extension,
                          child: Opacity(
                            opacity: shortOpacity,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                short,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelMedium?.copyWith(color: color),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: colors.surface,
      child: SizedBox(
        width: between(_collapsedWidth, (size.width * .18).clamp(228, 272)),
        child: Column(
          children: [
            SizedBox(
              height: _headerHeight(context),
              child: Row(
                children: [
                  const SizedBox(width: _iconCenter - 24),
                  SizedBox.square(
                    dimension: 48,
                    child: IconButton(
                      tooltip: expanded
                          ? loc.desktopCollapseNavigation
                          : loc.desktopExpandNavigation,
                      onPressed: onToggle,
                      icon: const Icon(Icons.menu_rounded),
                    ),
                  ),
                  if (labelOpacity > 0)
                    Flexible(
                      child: Opacity(
                        opacity: labelOpacity,
                        child: Text(loc.workspaceBrand, maxLines: 1, style: text.titleLarge),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                primary: false,
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          destination(0),
                          SizedBox(
                            height: between(16, 24 + scaler.scale(16)),
                            child: labelOpacity > 0
                                ? Padding(
                                    padding: EdgeInsetsDirectional.only(
                                      start: _iconCenter - inset - 12,
                                    ),
                                    child: Align(
                                      alignment: AlignmentDirectional.centerStart,
                                      child: Opacity(
                                        opacity: labelOpacity,
                                        child: Text(
                                          loc.desktopTools,
                                          style: text.labelMedium?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : Opacity(
                                    opacity: shortOpacity,
                                    child: const Divider(indent: 16, endIndent: 16),
                                  ),
                          ),
                          for (var i = 1; i < destinations.length - 2; i++) ...[
                            if (i > 1) const SizedBox(height: _gap),
                            destination(i),
                          ],
                          const Spacer(),
                          const SizedBox(height: 16),
                          destination(destinations.length - 2),
                          const SizedBox(height: _gap),
                          destination(destinations.length - 1),
                        ],
                      ),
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

/// The field stays with its owning page and can keep its existing controller,
/// debouncer and results. The shell supplies the visual treatment and shortcut.
class DesktopPane extends StatefulWidget {
  const DesktopPane({
    required this.title,
    required this.child,
    this.search,
    this.scope,
    this.collection,
    this.onAccount,
    this.actions = const [],
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? search;
  final Widget? scope;
  final Widget? collection;
  final VoidCallback? onAccount;
  final List<Widget> actions;

  static InputDecoration decoration(BuildContext context, String hint) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(48),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.onSurfaceVariant),
      prefixIcon: const Icon(Icons.search),
      filled: true,
      fillColor: colors.surfaceContainerHigh,
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: colors.primary, width: 2)),
    );
  }

  @override
  State<DesktopPane> createState() => _DesktopPaneState();
}

class _DesktopPaneState extends State<DesktopPane> {
  final _search = FocusScopeNode();

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addLateKeyEventHandler(_shortcut);
  }

  @override
  void dispose() {
    FocusManager.instance.removeLateKeyEventHandler(_shortcut);
    _search.dispose();
    super.dispose();
  }

  KeyEventResult _shortcut(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (widget.search == null ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.slash ||
        keyboard.logicalKeysPressed.length != 1 ||
        DestinationScope.maybeOf(context)?.active != true ||
        ModalRoute.isCurrentOf(context) != true ||
        FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>() !=
            null) {
      return KeyEventResult.ignored;
    }
    final field = _search.traversalDescendants.firstOrNull;
    if (field == null) return KeyEventResult.ignored;
    field.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaled = MediaQuery.textScalerOf(context).scale(28) > 32;
    final showBack = DestinationScope.maybeOf(context)?.showBack ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _headerHeight(context),
          child: Row(
            children: [
              if (showBack) const BackButton() else const SizedBox(width: 16),
              Expanded(
                flex: scaled ? 2 : 1,
                child: Semantics(
                  header: true,
                  child: Tooltip(
                    message: widget.title,
                    child: LayoutBuilder(
                      builder: (context, bounds) => Text(
                        widget.title,
                        style: bounds.maxWidth < 210 || scaled
                            ? theme.textTheme.titleLarge
                            : theme.textTheme.headlineMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.search != null) ...[
                const SizedBox(width: 24),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: FocusScope(node: _search, child: widget.search!),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 44, child: DataStatusIndicator()),
              IconButton(
                tooltip: context.l10n.accountPageTitle,
                icon: const Icon(Icons.account_circle_outlined, size: 30),
                onPressed:
                    widget.onAccount ?? () => unawaited(context.router.push(const AccountRoute())),
              ),
              const SizedBox(width: 20),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16, bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.scope case final scope?) ...[
                  _PaneSurface(child: scope),
                  const SizedBox(width: 12),
                ],
                if (widget.collection case final collection?) ...[
                  _PaneSurface(child: collection),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: _PaneSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.actions.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                            child: Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 12,
                              runSpacing: 8,
                              children: widget.actions,
                            ),
                          ),
                        Expanded(child: widget.child),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PaneSurface extends StatelessWidget {
  const _PaneSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainer,
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
