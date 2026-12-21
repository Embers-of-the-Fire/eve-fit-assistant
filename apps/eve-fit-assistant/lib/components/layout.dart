import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:flutter/material.dart";

/// Centers Console content using the shared wide-layout content rule.
///
/// Wide layouts use 90% of the available width, capped at [maxWidth]. Compact
/// layouts remain full-width. [padding] is applied inside the width constraint.
class ConsoleContentFrame extends StatelessWidget {
  const ConsoleContentFrame({
    required this.child,
    this.maxWidth = EfaTokens.contentMaxWidth,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    // Keep the subtree at the same depth when crossing the window breakpoint.
    final content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: tokens.wide ? maxWidth : double.infinity),
      child: Padding(padding: padding, child: child),
    );
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.wide
              ? MediaQuery.sizeOf(context).width * (1 - EfaTokens.contentWidthFactor) / 2
              : 0,
        ),
        child: content,
      ),
    );
  }
}

/// A pushed tool or object. The scaffold owns Back; the space remaining after
/// the stationary identity and toolbar belongs entirely to [child].
class ViewportWorkspace extends StatelessWidget {
  const ViewportWorkspace({
    required this.title,
    required this.child,
    this.returnLabel,
    this.icon,
    this.supporting,
    this.actions = const [],
    this.toolbar,
    super.key,
  });

  final String title;
  final Widget? returnLabel;
  final Widget? icon;
  final Widget? supporting;
  final List<Widget> actions;
  final Widget? toolbar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return Layout(
      title: title,
      titleWidget: t.wide
          ? DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: returnLabel ?? const SizedBox.shrink(),
            )
          : icon != null && returnLabel != null
          ? DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: returnLabel!,
            )
          : Tooltip(message: title, child: Text(title)),
      actions: t.wide ? null : actions,
      notificationPredicate: (notification) =>
          notification.depth == 0 && notification.metrics.axis == Axis.vertical,
      child: ConsoleContentFrame(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final short = constraints.maxHeight < 440 + scaler.scale(28);
            final inline = t.wide && constraints.maxWidth >= 320 + scaler.scale(240);
            final gap = short ? 6.0 : t.sectionGap;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (t.wide) ...[
                  SizedBox(height: short ? 4 : t.topInset),
                  Row(
                    spacing: 12,
                    children: [
                      if (!short) ?icon,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Tooltip(
                                message: title,
                                child: Text(
                                  title,
                                  style: short ? t.sectionTitle : t.pageTitle,
                                  maxLines: short ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            if (!short && supporting != null)
                              DefaultTextStyle(
                                style: t.support,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                child: supporting!,
                              ),
                          ],
                        ),
                      ),
                      ...actions,
                      if (inline && toolbar != null) SizedBox(width: 320, child: toolbar),
                    ],
                  ),
                  SizedBox(height: gap),
                ],
                if (!t.wide && icon != null)
                  Padding(
                    key: const ValueKey("workspace-compact-identity"),
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: short ? 8 : 12),
                    child: Row(
                      spacing: 16,
                      children: [
                        icon!,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Tooltip(
                                  message: title,
                                  child: Text(
                                    title,
                                    style: short
                                        ? Theme.of(context).textTheme.titleLarge
                                        : Theme.of(context).textTheme.headlineSmall,
                                    maxLines: short ? 1 : 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              if (!short && supporting != null) ...[
                                const SizedBox(height: 2),
                                DefaultTextStyle(
                                  style:
                                      Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ) ??
                                      const TextStyle(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  child: supporting!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!inline && toolbar != null)
                  Padding(
                    padding: t.wide
                        ? EdgeInsets.only(bottom: gap)
                        : const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: toolbar,
                  ),
                Expanded(key: const ValueKey("workspace"), child: child),
                if (t.wide && !short) SizedBox(height: t.sectionGap),
              ],
            );
          },
        ),
      ),
    );
  }
}

class Layout extends StatelessWidget {
  const Layout({
    required this.title,
    required this.child,
    super.key,
    this.leading,
    this.titleWidget,
    this.bottom,
    this.bottomNavigationBar,
    this.notificationPredicate = defaultScrollNotificationPredicate,
    this.actions,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.scaffoldKey,
    this.endDrawer,
    this.onEndDrawerChanged,
  });
  final Widget child;
  final String title;
  final Widget? leading;
  final Widget? titleWidget;
  final PreferredSizeWidget? bottom;
  final Widget? bottomNavigationBar;
  final ScrollNotificationPredicate notificationPredicate;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final GlobalKey<ScaffoldState>? scaffoldKey;
  final Widget? endDrawer;
  final ValueChanged<bool>? onEndDrawerChanged;

  // A vertical list inside a horizontal PageView is one viewport below the scaffold.
  static bool pageScroll(ScrollNotification notification) =>
      notification.depth == 1 && notification.metrics.axis == Axis.vertical;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      key: scaffoldKey,
      appBar: AppBar(
        key: ValueKey(title),
        leading: leading,
        title: titleWidget ?? Text(title),
        bottom: bottom,
        actions: actions,
        notificationPredicate: notificationPredicate,
        backgroundColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.scrolledUnder)
              ? colors.surfaceContainer
              : colors.surfaceContainerLow,
        ),
      ),
      endDrawer: endDrawer,
      onEndDrawerChanged: onEndDrawerChanged,
      body: SafeArea(bottom: bottomNavigationBar == null, child: child),
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}
