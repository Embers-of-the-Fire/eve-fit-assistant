import "dart:async";

import "package:animated_tree_view/animated_tree_view.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/browse.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MarketGroupSidebar extends StatefulWidget {
  const MarketGroupSidebar({
    required this.data,
    required this.selectedGroupId,
    required this.expandedGroups,
    required this.onSelect,
    required this.onExpansionChanged,
    super.key,
  });

  final MarketBrowseData data;
  final int selectedGroupId;
  final Set<int> expandedGroups;
  final ValueChanged<int> onSelect;
  final void Function(int id, {required bool expanded}) onExpansionChanged;

  @override
  State<MarketGroupSidebar> createState() => _MarketGroupSidebarState();
}

class _MarketGroupSidebarState extends State<MarketGroupSidebar> {
  late final TreeNode<int> _root;
  final _nodes = <int, TreeNode<int>>{};
  TreeViewController<int, TreeNode<int>>? _controller;

  @override
  void initState() {
    super.initState();
    _root = _buildTree();
  }

  TreeNode<int> _buildTree() {
    final root = TreeNode<int>.root(data: 0);
    _nodes[0] = root;
    for (final id in widget.data.roots) {
      root.add(_node(id));
    }
    return root;
  }

  TreeNode<int> _node(int id) {
    final node = TreeNode<int>(key: "$id", data: id);
    _nodes[id] = node;
    node.expansionNotifier.addListener(() {
      widget.onExpansionChanged(id, expanded: node.isExpanded);
    });
    for (final child in widget.data.groups(id)) {
      node.add(_node(child));
    }
    return node;
  }

  void _onTreeReady(TreeViewController<int, TreeNode<int>> controller) {
    _controller = controller;
    _syncExpansion(scrollToSelection: true);
  }

  void _syncExpansion({required bool scrollToSelection}) {
    final controller = _controller;
    if (controller == null) return;
    final nodes = _nodes.values
        .where((node) => widget.expandedGroups.contains(node.data) && !node.isExpanded)
        .toList();
    for (final node in nodes..sort((left, right) => left.level.compareTo(right.level))) {
      controller.expandNode(node);
    }
    final selected = _nodes[widget.selectedGroupId];
    if (scrollToSelection && selected != null && widget.selectedGroupId != 0) {
      unawaited(controller.scrollToItem(selected));
    }
  }

  @override
  void didUpdateWidget(covariant MarketGroupSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selectionChanged = widget.selectedGroupId != oldWidget.selectedGroupId;
    final expansionChanged =
        widget.expandedGroups.length != oldWidget.expandedGroups.length ||
        widget.expandedGroups.any((id) => !oldWidget.expandedGroups.contains(id));
    if (!selectionChanged && !expansionChanged) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncExpansion(scrollToSelection: selectionChanged);
    });
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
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
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: tokens.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: Column(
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
                child: Text(context.l10n.marketGroups.toUpperCase(), style: tokens.groupLabel),
              ),
            ),
          ),
          Expanded(
            child: TreeView.simpleTyped<int, TreeNode<int>>(
              tree: _root,
              showRootNode: false,
              focusToNewNode: false,
              padding: const EdgeInsets.only(top: 6, bottom: 12),
              indentation: Indentation(width: 12, style: IndentStyle.none, color: tokens.border),
              animation: MediaQuery.disableAnimationsOf(context)
                  ? const AlwaysStoppedAnimation<double>(1)
                  : null,
              expansionIndicatorBuilder: (context, node) => ChevronIndicator.rightDown(
                key: ValueKey("market-tree-toggle-${node.data}"),
                tree: node,
                alignment: Alignment.topLeft,
                padding: const EdgeInsets.all(8),
                color: tokens.secondaryText,
              ),
              onTreeReady: _onTreeReady,
              onItemTap: (node) => widget.onSelect(node.data!),
              builder: (context, node) =>
                  _MarketTreeNode(node: node, selected: node.data == widget.selectedGroupId),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketTreeNode extends ConsumerWidget {
  const _MarketTreeNode({required this.node, required this.selected});

  final TreeNode<int> node;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final id = node.data!;
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getMarketGroup(id)));
    if (group == null) return const SizedBox.shrink();
    final foreground = selected ? tokens.accent : tokens.primaryText;
    return Semantics(
      key: ValueKey("market-tree-group-$id"),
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
                  icon: group.icon,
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
                  child: MarketGroupNameText(marketGroupId: id),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
