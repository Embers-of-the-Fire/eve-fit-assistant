import "dart:async";

import "package:animated_tree_view/animated_tree_view.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/browse_data.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show setEquals;
import "package:flutter/material.dart";

class ShipTreeSidebar extends StatefulWidget {
  const ShipTreeSidebar({
    required this.data,
    required this.selectedNode,
    required this.expandedNodes,
    required this.onSelect,
    required this.onExpansionChanged,
    super.key,
  });

  final ShipBrowseData data;
  final EveSelectListRoot selectedNode;
  final Set<EveSelectListRoot> expandedNodes;
  final ValueChanged<EveSelectListRoot> onSelect;
  final void Function(EveSelectListRoot node, {required bool expanded}) onExpansionChanged;

  @override
  State<ShipTreeSidebar> createState() => _ShipTreeSidebarState();
}

class _ShipTreeSidebarState extends State<ShipTreeSidebar> {
  late final TreeNode<EveSelectListRoot> _root;
  final _nodes = <TreeNode<EveSelectListRoot>>[];
  final _nodesByData = <EveSelectListRoot, TreeNode<EveSelectListRoot>>{};
  TreeViewController<EveSelectListRoot, TreeNode<EveSelectListRoot>>? _controller;

  @override
  void initState() {
    super.initState();
    _root = TreeNode<EveSelectListRoot>.root(data: widget.data.root);
    _nodes.add(_root);
    for (final node in widget.data.children(widget.data.root)) {
      if (node is! EveSelectListRootType) _root.add(_node(node));
    }
  }

  TreeNode<EveSelectListRoot> _node(EveSelectListRoot data) {
    final node = TreeNode<EveSelectListRoot>(key: shipBrowseNodeKey(data), data: data);
    _nodes.add(node);
    _nodesByData[data] = node;
    node.expansionNotifier.addListener(() {
      widget.onExpansionChanged(data, expanded: node.isExpanded);
    });
    for (final child in widget.data.children(data)) {
      if (child is! EveSelectListRootType) node.add(_node(child));
    }
    return node;
  }

  void _onTreeReady(TreeViewController<EveSelectListRoot, TreeNode<EveSelectListRoot>> controller) {
    _controller = controller;
    _syncExpansion(scrollToSelection: true);
  }

  void _syncExpansion({required bool scrollToSelection}) {
    final controller = _controller;
    if (controller == null) return;
    final nodes = _nodesByData.values
        .where((node) => widget.expandedNodes.contains(node.data) && !node.isExpanded)
        .toList();
    for (final node in nodes..sort((left, right) => left.level.compareTo(right.level))) {
      controller.expandNode(node);
    }
    final selected = _nodesByData[widget.selectedNode];
    if (scrollToSelection && selected != null) unawaited(controller.scrollToItem(selected));
  }

  @override
  void didUpdateWidget(covariant ShipTreeSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selectionChanged = oldWidget.selectedNode != widget.selectedNode;
    if (!selectionChanged && setEquals(oldWidget.expandedNodes, widget.expandedNodes)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncExpansion(scrollToSelection: selectionChanged);
    });
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.expansionNotifier.dispose();
      node.listenableData.dispose();
      node.dispose();
    }
    _nodes.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Column(
      key: const ValueKey("fit-creation-sidebar"),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          child: Padding(
            padding: tokens.panelPadding.copyWith(bottom: 12),
            child: Semantics(
              header: true,
              child: Text(
                context.l10n.fitCreationPageShips.toUpperCase(),
                style: tokens.groupLabel,
              ),
            ),
          ),
        ),
        Expanded(
          child: TreeView.simpleTyped<EveSelectListRoot, TreeNode<EveSelectListRoot>>(
            tree: _root,
            showRootNode: false,
            focusToNewNode: false,
            padding: const EdgeInsets.only(top: 6, bottom: 12),
            indentation: Indentation(width: 12, style: IndentStyle.none, color: tokens.border),
            animation: MediaQuery.disableAnimationsOf(context)
                ? const AlwaysStoppedAnimation<double>(1)
                : null,
            expansionIndicatorBuilder: (context, node) => ChevronIndicator.rightDown(
              key: ValueKey(
                "fit-creation-tree-toggle-${shipBrowseNodeKey(node.data! as EveSelectListRoot)}",
              ),
              tree: node,
              alignment: Alignment.topLeft,
              padding: const EdgeInsets.all(8),
              color: tokens.secondaryText,
            ),
            onTreeReady: _onTreeReady,
            onItemTap: (node) => widget.onSelect(node.data!),
            builder: (context, node) => _ShipTreeNode(
              data: widget.data,
              node: node.data!,
              selected: node.data == widget.selectedNode,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShipTreeNode extends StatelessWidget {
  const _ShipTreeNode({required this.data, required this.node, required this.selected});

  final ShipBrowseData data;
  final EveSelectListRoot node;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final foreground = selected ? tokens.accent : tokens.primaryText;
    final icon = node.when(
      category: (id) => data.collection.getCategory(id)?.icon,
      group: (id) => data.collection.getGroup(id)?.icon,
      marketGroup: (id) => data.collection.getMarketGroup(id)?.icon,
      type: (_) => null,
    );
    if (icon == null) return const SizedBox.shrink();
    return Semantics(
      key: ValueKey("fit-creation-tree-${shipBrowseNodeKey(node)}"),
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(color: selected ? tokens.selected : null),
        child: Padding(
          padding: const EdgeInsets.only(left: 28, right: 10, top: 9, bottom: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: EveIcon(
                  icon: icon,
                  acceptGraphic: false,
                  size: 18,
                  fallbackIcon: Icon(Icons.list, size: 18, color: foreground),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DefaultTextStyle(
                  style: tokens.body.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  child: node.when(
                    category: (id) => CategoryNameText(categoryId: id),
                    group: (id) => GroupNameText(groupId: id),
                    marketGroup: (id) => MarketGroupNameText(marketGroupId: id),
                    type: (id) => TypeNameText(typeId: id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
