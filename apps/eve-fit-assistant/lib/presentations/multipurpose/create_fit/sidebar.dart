import "dart:async";

import "package:animated_tree_view/animated_tree_view.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/browse_data.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show setEquals;
import "package:flutter/material.dart";
import "package:flutter/services.dart";

Widget shipGroupLabel(BuildContext context, EveSelectListRoot node) => switch (node) {
  EveSelectListRootMarketGroup(:final marketGroupId) => MarketGroupNameText(
    marketGroupId: marketGroupId,
  ),
  EveSelectListRootGroup(:final groupId) => GroupNameText(groupId: groupId),
  _ => Text(context.l10n.shipAll),
};

class ShipTreeSidebar extends StatefulWidget {
  const ShipTreeSidebar({
    required this.data,
    required this.selected,
    required this.expanded,
    required this.onSelect,
    required this.onToggle,
    required this.onCollapse,
    super.key,
  });
  final ShipBrowseData data;
  final EveSelectListRoot? selected;
  final Set<EveSelectListRoot> expanded;
  final ValueChanged<EveSelectListRoot> onSelect;
  final ValueChanged<EveSelectListRoot> onToggle;
  final VoidCallback onCollapse;

  @override
  State<ShipTreeSidebar> createState() => _ShipTreeSidebarState();
}

typedef _ShipNode = TreeNode<EveSelectListRoot>;

class _ShipTreeSidebarState extends State<ShipTreeSidebar> {
  final _root = _ShipNode.root();
  final _nodes = <EveSelectListRoot, _ShipNode>{};
  TreeViewController<EveSelectListRoot, _ShipNode>? _controller;

  @override
  void initState() {
    super.initState();
    // "All ships" selects the root scope without collapsing the whole forest.
    _root.add(_makeNode(widget.data.root));
    for (final child in widget.data.children(widget.data.root)) {
      _root.add(_makeNode(child));
    }
  }

  _ShipNode _makeNode(EveSelectListRoot scope) {
    final node = _ShipNode(key: shipBrowseNodeKey(scope), data: scope);
    _nodes[scope] = node;
    if (scope != widget.data.root) {
      for (final child in widget.data.children(scope)) {
        node.add(_makeNode(child));
      }
    }
    return node;
  }

  @override
  void dispose() {
    for (final node in [_root, ..._nodes.values]) {
      node.expansionNotifier.dispose();
      node.listenableData.dispose();
      node.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(ShipTreeSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = oldWidget.selected != widget.selected;
    if (!changed && setEquals(oldWidget.expanded, widget.expanded)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync(reveal: changed);
    });
  }

  // Only the selector changes expansion preferences. The package removes all
  // descendants when collapsing, so restore visible branches parent first.
  void _sync({required bool reveal}) {
    final controller = _controller;
    if (controller == null) return;
    _ShipNode? visibleSelection;
    void visit(EveSelectListRoot scope) {
      for (final child in widget.data.children(scope)) {
        final node = _nodes[child]!;
        if (child == widget.selected) visibleSelection = node;
        if (!widget.expanded.contains(child)) {
          if (node.isExpanded) controller.collapseNode(node);
          continue;
        }
        if (node.isLeaf) continue;
        if (!node.isExpanded) controller.expandNode(node);
        visit(child);
      }
    }

    visit(widget.data.root);
    final selected = visibleSelection;
    if (reveal && selected != null) {
      unawaited(controller.scrollToItem(selected));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ShipTreeSidebar(:data, :selected, :expanded, :onSelect, :onToggle, :onCollapse) = widget;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    Widget row(EveSelectListRoot node) {
      final root = node == data.root;
      final branch = !root && data.children(node).isNotEmpty;
      final open = expanded.contains(node);
      final active = node == selected;
      final key = shipBrowseNodeKey(node);
      final radius = BorderRadius.circular(13);
      return Padding(
        key: ValueKey(node),
        padding: EdgeInsets.only(bottom: root ? 8 : 0),
        child: CallbackShortcuts(
          bindings: {
            if (branch)
              SingleActivator(
                open ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight,
              ): () =>
                  onToggle(node),
          },
          child: Material(
            color: active ? colors.secondaryContainer : Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              key: ValueKey("fit-creation-tree-$key"),
              borderRadius: radius,
              onTap: () => onSelect(node),
              child: Semantics(
                selected: active,
                expanded: branch ? open : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      if (root)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(Icons.handyman_outlined, size: 20),
                        )
                      else if (branch)
                        IconButton(
                          key: ValueKey("fit-creation-tree-toggle-$key"),
                          tooltip: open
                              ? MaterialLocalizations.of(context).expandedIconTapHint
                              : MaterialLocalizations.of(context).collapsedIconTapHint,
                          onPressed: () => onToggle(node),
                          icon: AnimatedRotation(
                            turns: open ? 0.25 : 0,
                            duration: reducedMotion ? Duration.zero : kThemeAnimationDuration,
                            child: const Icon(Icons.chevron_right, size: 20),
                          ),
                          constraints: const BoxConstraints.tightFor(width: 40, height: 44),
                        )
                      else
                        const SizedBox(width: 22),
                      Expanded(
                        child: DefaultTextStyle(
                          style: theme.textTheme.titleSmall!.copyWith(
                            color: active ? colors.onSecondaryContainer : colors.onSurface,
                            fontWeight: branch || root ? FontWeight.w500 : FontWeight.w400,
                          ),
                          child: root ? Text(context.l10n.shipAll) : shipGroupLabel(context, node),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text("${data.ships(node).length}", style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey("fit-creation-sidebar"),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 12, 12),
          child: Row(
            children: [
              Expanded(child: Text(context.l10n.shipGroups, style: theme.textTheme.titleLarge)),
              IconButton(
                tooltip: context.l10n.shipCollapseAll,
                onPressed: onCollapse,
                icon: const Icon(Icons.unfold_less),
              ),
            ],
          ),
        ),
        Expanded(
          child: TreeView.simpleTyped<EveSelectListRoot, _ShipNode>(
            tree: _root,
            showRootNode: false,
            focusToNewNode: false,
            primary: false,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            indentation: Indentation(
              width: 16,
              style: IndentStyle.none,
              color: colors.outlineVariant,
            ),
            animation: reducedMotion ? const AlwaysStoppedAnimation<double>(1) : null,
            expansionIndicatorBuilder: (_, node) => NoExpansionIndicator(tree: node),
            // The package also toggles a branch when its indentation is tapped
            // outside the row's InkWell. Keep that gesture in the selector.
            onItemTap: (node) {
              if (!node.isLeaf) onToggle(node.data!);
            },
            onTreeReady: (controller) {
              if (!mounted) return;
              _controller = controller;
              _sync(reveal: true);
            },
            builder: (_, node) => row(node.data!),
          ),
        ),
      ],
    );
  }
}
