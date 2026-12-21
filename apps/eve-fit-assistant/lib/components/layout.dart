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
    Widget content = Padding(padding: padding, child: child);
    if (tokens.wide) {
      content = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: content,
      );
    }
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
