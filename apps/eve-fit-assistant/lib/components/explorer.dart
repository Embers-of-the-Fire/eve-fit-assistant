import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/components/reading_list.dart";
import "package:flutter/material.dart";

/// Keeps the scope and result controls outside the results viewport.
/// Supply a scrollable scope on wide layouts and a selector in [controls]
/// on compact layouts. [collection] identifies the same rows across both.
class Explorer extends StatefulWidget {
  const Explorer({
    required this.collection,
    required this.controls,
    required this.results,
    this.scope,
    this.filters,
    this.framed = true,
    super.key,
  });

  final Object collection;
  final Widget? scope;
  final Widget controls;
  final Widget? filters;
  final bool framed;
  final Widget results;

  @override
  State<Explorer> createState() => _ExplorerState();
}

class _ExplorerState extends State<Explorer> {
  // Move the same lazy list between the scoped and drill-down viewports.
  GlobalKey listKey = GlobalKey();

  @override
  void didUpdateWidget(Explorer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collection != widget.collection) listKey = GlobalKey();
  }

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final controls = widget.controls;
    final filters = widget.filters;
    final region = LayoutBuilder(
      builder: (context, constraints) {
        // Leave room for results and a drill-down path, even with a keyboard.
        final short = constraints.maxHeight < 180 + 6 * MediaQuery.textScalerOf(context).scale(14);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.framed)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: constraints.maxHeight * .62),
                child: SingleChildScrollView(primary: false, child: controls),
              )
            else if (short)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [controls, ?filters]),
              )
            else ...[
              controls,
              ?filters,
            ],
            Expanded(
              child: KeyedSubtree(key: PageStorageKey(widget.collection), child: widget.results),
            ),
          ],
        );
      },
    );
    if (!t.wide || !widget.framed) return region;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.scope != null) ...[
          SizedBox(
            width: EfaTokens.explorerScopeWidth,
            child: ConsolePanel(child: widget.scope!),
          ),
          SizedBox(width: t.panelGap),
        ],
        Expanded(child: ConsolePanel(child: region)),
      ],
    );
  }
}

/// A lazy list whose row heights can change between the two presentations.
/// The collection key fixes the row order. Preserve the activated row, or
/// the first visible one if the user is still browsing.
class ExplorerList extends StatelessWidget {
  const ExplorerList({
    required this.itemCount,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    primary: false,
    slivers: [
      SliverPadding(
        padding: padding,
        sliver: ReadingList(
          key: context.findAncestorStateOfType<_ExplorerState>()?.listKey,
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        ),
      ),
    ],
  );
}
