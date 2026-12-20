import "dart:async";

import "package:animated_tree_view/animated_tree_view.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/browse_data.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show setEquals;
import "package:flutter/material.dart";

class TypeDatabaseTreeSidebar extends StatefulWidget {
  const TypeDatabaseTreeSidebar({
    required this.data,
    required this.selectedCategoryId,
    required this.selectedGroupId,
    required this.expandedCategories,
    required this.onCategorySelect,
    required this.onGroupSelect,
    required this.onExpansionChanged,
    super.key,
  });

  final TypeDatabaseBrowseData data;
  final int? selectedCategoryId;
  final int? selectedGroupId;
  final Set<int> expandedCategories;
  final ValueChanged<int?> onCategorySelect;
  final ValueChanged<int> onGroupSelect;
  final void Function(int id, {required bool expanded}) onExpansionChanged;

  @override
  State<TypeDatabaseTreeSidebar> createState() => _TypeDatabaseTreeSidebarState();
}

class _TypeNode {
  const _TypeNode.category(this.id) : isGroup = false;
  const _TypeNode.group(this.id) : isGroup = true;

  final int id;
  final bool isGroup;
}

class _TypeDatabaseTreeSidebarState extends State<TypeDatabaseTreeSidebar> {
  late final TreeNode<_TypeNode> _root;
  final _nodes = <TreeNode<_TypeNode>>[];
  final _categoryNodes = <int, TreeNode<_TypeNode>>{};
  final _groupNodes = <int, TreeNode<_TypeNode>>{};
  TreeViewController<_TypeNode, TreeNode<_TypeNode>>? _controller;

  @override
  void initState() {
    super.initState();
    _root = TreeNode<_TypeNode>.root(data: const _TypeNode.category(-1));
    _nodes.add(_root);
    for (final category in widget.data.categories) {
      _root.add(_categoryNode(category.categoryId));
    }
  }

  TreeNode<_TypeNode> _categoryNode(int categoryId) {
    final node = TreeNode<_TypeNode>(
      key: "type-database-category-$categoryId",
      data: _TypeNode.category(categoryId),
    );
    _nodes.add(node);
    _categoryNodes[categoryId] = node;
    node.expansionNotifier.addListener(() {
      widget.onExpansionChanged(categoryId, expanded: node.isExpanded);
    });
    for (final group in widget.data.groups(categoryId)) {
      final child = TreeNode<_TypeNode>(
        key: "type-database-group-${group.groupId}",
        data: _TypeNode.group(group.groupId),
      );
      _nodes.add(child);
      _groupNodes[group.groupId] = child;
      node.add(child);
    }
    return node;
  }

  void _onTreeReady(TreeViewController<_TypeNode, TreeNode<_TypeNode>> controller) {
    _controller = controller;
    _syncExpansion(scrollToSelection: true);
  }

  void _syncExpansion({required bool scrollToSelection}) {
    final controller = _controller;
    if (controller == null) return;
    for (final categoryId in widget.expandedCategories) {
      final node = _categoryNodes[categoryId];
      if (node != null && !node.isExpanded) controller.expandNode(node);
    }
    if (!scrollToSelection) return;
    final selected = widget.selectedGroupId == null
        ? _categoryNodes[widget.selectedCategoryId]
        : _groupNodes[widget.selectedGroupId];
    if (selected != null) unawaited(controller.scrollToItem(selected));
  }

  @override
  void didUpdateWidget(covariant TypeDatabaseTreeSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selectionChanged =
        oldWidget.selectedCategoryId != widget.selectedCategoryId ||
        oldWidget.selectedGroupId != widget.selectedGroupId;
    if (!selectionChanged && setEquals(oldWidget.expandedCategories, widget.expandedCategories)) {
      return;
    }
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
    final allSelected = widget.selectedCategoryId == null;
    return Card.outlined(
      key: const ValueKey("type-database-sidebar"),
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
                child: Text(
                  context.l10n.typeDatabaseCategories.toUpperCase(),
                  style: tokens.groupLabel,
                ),
              ),
            ),
          ),
          Semantics(
            key: const ValueKey("type-database-tree-all"),
            button: true,
            selected: allSelected,
            child: InkWell(
              onTap: () => widget.onCategorySelect(null),
              child: DecoratedBox(
                decoration: BoxDecoration(color: allSelected ? tokens.selected : null),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.grid_view_outlined,
                        size: 18,
                        color: allSelected ? tokens.accent : tokens.secondaryText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.l10n.typeDatabaseCategoryAll,
                          style: tokens.body.copyWith(
                            color: allSelected ? tokens.accent : tokens.primaryText,
                            fontWeight: allSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TreeView.simpleTyped<_TypeNode, TreeNode<_TypeNode>>(
              tree: _root,
              showRootNode: false,
              focusToNewNode: false,
              padding: const EdgeInsets.only(top: 6, bottom: 12),
              indentation: Indentation(width: 12, style: IndentStyle.none, color: tokens.border),
              animation: MediaQuery.disableAnimationsOf(context)
                  ? const AlwaysStoppedAnimation<double>(1)
                  : null,
              expansionIndicatorBuilder: (context, node) => ChevronIndicator.rightDown(
                key: ValueKey("type-database-tree-toggle-${(node.data as _TypeNode).id}"),
                tree: node,
                alignment: Alignment.topLeft,
                padding: const EdgeInsets.all(8),
                color: tokens.secondaryText,
              ),
              onTreeReady: _onTreeReady,
              onItemTap: (node) {
                final data = node.data!;
                if (data.isGroup) {
                  widget.onGroupSelect(data.id);
                } else {
                  widget.onCategorySelect(data.id);
                }
              },
              builder: (context, node) => _TypeTreeNode(
                data: widget.data,
                node: node.data!,
                selected: node.data!.isGroup
                    ? node.data!.id == widget.selectedGroupId
                    : widget.selectedGroupId == null && node.data!.id == widget.selectedCategoryId,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeTreeNode extends StatelessWidget {
  const _TypeTreeNode({required this.data, required this.node, required this.selected});

  final TypeDatabaseBrowseData data;
  final _TypeNode node;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final category = node.isGroup ? null : data.collection.getCategory(node.id);
    final group = node.isGroup ? data.collection.getGroup(node.id) : null;
    if (category == null && group == null) return const SizedBox.shrink();
    final foreground = selected ? tokens.accent : tokens.primaryText;
    final icon = node.isGroup ? group!.icon : category!.icon;
    return Semantics(
      key: ValueKey("type-database-tree-${node.isGroup ? "group" : "category"}-${node.id}"),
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
                  child: node.isGroup
                      ? GroupNameText(groupId: node.id)
                      : CategoryNameText(categoryId: node.id),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
