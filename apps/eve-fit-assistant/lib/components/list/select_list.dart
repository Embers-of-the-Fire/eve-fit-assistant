import "package:eve_fit_assistant/config/type_list.dart";
import "package:flutter/material.dart";
import "package:flutter_breadcrumb/flutter_breadcrumb.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

// Generic, reusable nested select list with breadcrumb support.

/// A function that, given a root key and a WidgetRef, returns the list of its child roots.
typedef ChildrenFetcher<R> = List<R> Function(R root, WidgetRef ref);

/// A predicate that validates whether a root should be visible/selectable.
typedef RootValidator<R> = bool Function(R root);

/// A function that maps a root to a user-visible widget used in the breadcrumb.
typedef BreadcrumbBuilder<R> = Widget Function(R root);

/// A function that maps a root to a list item widget displayed in the list.
/// onTap should be invoked when the item is selected.
typedef ItemBuilder<R> = Widget Function(R root, VoidCallback onTap);
typedef SelectListBuilder =
    Widget Function({required int itemCount, required IndexedWidgetBuilder itemBuilder});

Widget _defaultList({required int itemCount, required IndexedWidgetBuilder itemBuilder}) =>
    ListView.builder(itemCount: itemCount, itemBuilder: itemBuilder);

/// A generic nested select list.
/// R - the type representing a node in the selection tree (e.g., int id or a model).
class SelectList<R> extends ConsumerStatefulWidget {
  const SelectList({
    required this.root,
    required this.fetchChildren,
    required this.breadcrumbBuilder,
    required this.itemBuilder,
    this.listBuilder,
    super.key,
    this.initialChild,
    this.initialPath,
    this.onRootChanged,
    this.validator,
    this.shallSelect,
    this.onSelect,
    this.returnBehavior = TypeListReturnBehavior.previousPage,
  });

  /// The initial root node to display.
  final R root;

  /// Open this child on mount, keeping [root] as the first breadcrumb.
  final R? initialChild;

  /// Open an existing ancestry path on mount. The path must start with [root].
  /// When omitted, [initialChild] retains its original two-level behavior.
  final List<R>? initialPath;

  final ValueChanged<R>? onRootChanged;

  /// Fetch children for a given node. Must return synchronously.
  final ChildrenFetcher<R> fetchChildren;

  /// Build a breadcrumb widget for a node.
  final BreadcrumbBuilder<R> breadcrumbBuilder;

  /// Build a list item widget for a node. The provided onTap should be used to
  /// select or drill into the node.
  final ItemBuilder<R> itemBuilder;
  final SelectListBuilder? listBuilder;

  /// Optional validator to filter nodes. If null, all nodes are allowed.
  final RootValidator<R>? validator;

  /// Predicate that indicates whether selecting this node should cause the
  /// widget to treat it as a final selection (true) or drill into it (false).
  /// If null, defaults to false (drill until leaf).
  final RootValidator<R>? shallSelect;

  /// Callback when a node is selected (and not drilled into).
  final void Function(R node)? onSelect;

  /// Controls how system back behaves inside nested list levels.
  final TypeListReturnBehavior returnBehavior;

  @override
  ConsumerState<SelectList<R>> createState() => _SelectListState<R>();
}

class _SelectListState<R> extends ConsumerState<SelectList<R>> {
  final List<R> _history = [];
  late R _currentRoot;

  // Current (synchronously loaded) children for _currentRoot.
  List<R> _children = [];

  @override
  void initState() {
    super.initState();
    _resetRoot();
    _loadChildrenForCurrentRoot();
  }

  void _resetRoot() {
    _history.clear();
    final path = widget.initialPath;
    if (path != null && path.isNotEmpty && path.first == widget.root) {
      _history.addAll(path.take(path.length - 1));
      _currentRoot = path.last;
      return;
    }
    if (widget.initialChild != null) _history.add(widget.root);
    _currentRoot = widget.initialChild ?? widget.root;
  }

  @override
  void didUpdateWidget(covariant SelectList<R> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If parent changed the root, reset navigation state.
    if (oldWidget.root != widget.root) _resetRoot();
    // Fetch/validator closures may have changed; refresh children in place.
    _loadChildrenForCurrentRoot();
  }

  void _pushRoot(R newRoot, {bool? ensureNonRedundantSingleChild}) {
    setState(() {
      _history.add(_currentRoot);
      _currentRoot = newRoot;
    });
    _loadChildrenForCurrentRoot();
    if (ensureNonRedundantSingleChild ?? true) {
      _ensureNonRedundantSingleChild();
      widget.onRootChanged?.call(_currentRoot);
    }
  }

  List<R> _loadChildrenForRoot(R root) {
    final result = widget.fetchChildren(root, ref);
    final filtered = (widget.validator == null) ? result : result.where(widget.validator!).toList();
    // Only keep children that are selectable themselves or have selectable
    // descendants (recursively). This prunes branches that lead nowhere.
    final visible = <R>[];
    for (final child in filtered) {
      final selfSelectable = widget.shallSelect?.call(child) ?? false;
      if (selfSelectable || _hasDescendantOrSelectable(child, <R>{})) {
        visible.add(child);
      }
    }
    return visible;
  }

  /// Returns true when [node] is itself selectable (via `shallSelect`) or it
  /// has at least one descendant (after applying `validator`) that is
  /// selectable. Uses [visited] to protect against cycles.
  bool _hasDescendantOrSelectable(R node, [Set<R>? visited]) {
    visited ??= <R>{};
    if (visited.contains(node)) return false;
    visited.add(node);
    try {
      final children = widget.fetchChildren(node, ref);
      final filteredChildren = (widget.validator == null)
          ? children
          : children.where(widget.validator!).toList();
      for (final c in filteredChildren) {
        final childSelectable = widget.shallSelect?.call(c) ?? false;
        if (childSelectable) return true;
        if (_hasDescendantOrSelectable(c, visited)) return true;
      }
      // If no child is selectable, check whether the node itself is selectable.
      return widget.shallSelect?.call(node) ?? false;
    } catch (_) {
      // On error assume not having selectable descendants; fall back to
      // whether this node itself is selectable.
      return widget.shallSelect?.call(node) ?? false;
    }
  }

  void _ensureNonRedundantSingleChild() {
    while (_children.length == 1) {
      final singleChild = _children.first;
      final shallSelect = widget.shallSelect?.call(singleChild) ?? false;
      if (shallSelect) {
        break;
      }
      _pushRoot(singleChild, ensureNonRedundantSingleChild: false);
    }
  }

  void _loadChildrenForCurrentRoot() {
    final children = _loadChildrenForRoot(_currentRoot);
    setState(() {
      _children = children;
    });
  }

  void _popToRoot(int index) {
    setState(() {
      _currentRoot = _history[index];
      _history.removeRange(index, _history.length);
    });
    _loadChildrenForCurrentRoot();
    widget.onRootChanged?.call(_currentRoot);
  }

  void _clearHistory() {
    if (_history.isNotEmpty) _popToRoot(0);
  }

  Widget _buildBreadcrumbItem(R node) => widget.breadcrumbBuilder(node);

  List<BreadCrumbItem> _buildBreadcrumbItems() {
    final items = <BreadCrumbItem>[];
    for (var i = 0; i < _history.length; i++) {
      final node = _history[i];
      items.add(BreadCrumbItem(content: _buildBreadcrumbItem(node), onTap: () => _popToRoot(i)));
    }
    // current root as last item; tapping it clears history (go to root)
    items.add(BreadCrumbItem(content: _buildBreadcrumbItem(_currentRoot), onTap: _clearHistory));
    return items;
  }

  bool get _canPopRoute => widget.returnBehavior == TypeListReturnBehavior.exit || _history.isEmpty;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _canPopRoute,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop || _canPopRoute) return;
      _popToRoot(_history.length - 1);
    },
    child: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const .symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: BreadCrumb(
            items: _buildBreadcrumbItems(),
            divider: const Icon(Icons.chevron_right, size: 18),
            overflow: ScrollableOverflow(keepLastDivider: true),
          ),
        ),
        Expanded(
          child: (widget.listBuilder ?? _defaultList)(
            itemCount: _children.length,
            itemBuilder: (ctx, i) {
              final node = _children[i];
              return widget.itemBuilder(node, () {
                final shallSelect = widget.shallSelect?.call(node) ?? false;
                if (shallSelect) {
                  widget.onSelect?.call(node);
                  return;
                }
                _pushRoot(node);
              });
            },
          ),
        ),
      ],
    ),
  );
}
