import "dart:async";

import "package:eve_fit_assistant/components/list/search/type_searcher.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Debounce delay applied to picker search input.
const Duration _debounceDelay = Duration(milliseconds: 300);

/// A debounced search field resolving matching EVE type ids through an
/// [EveTypeSearcher].
///
/// Reports `null` through [onResults] while the field is empty (browse mode)
/// and the matching type ids once a query settles. Rendering and selecting
/// results is left to the caller, so any item picker can embed this field.
class EveTypeSearchField extends StatefulWidget {
  const EveTypeSearchField({
    required this.searcher,
    required this.onResults,
    super.key,
    this.decoration,
    this.style,
    this.controller,
  });

  final EveTypeSearcher searcher;
  final InputDecoration? decoration;
  final TextStyle? style;

  /// Optional externally owned controller, used to preserve the visible query
  /// when adaptive layouts move the search field in the widget tree.
  final TextEditingController? controller;

  /// Called with matching type ids, or `null` when the search is inactive.
  final void Function(List<int>? typeIds) onResults;

  @override
  State<EveTypeSearchField> createState() => _EveTypeSearchFieldState();
}

class _EveTypeSearchFieldState extends State<EveTypeSearchField> {
  late TextEditingController _controller;
  Timer? _debounce;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    // A collection reload can unmount the field while its debounce is pending.
    if (_controller.text.trim().isNotEmpty) _onQueryChanged(_controller.text);
  }

  @override
  void didUpdateWidget(covariant EveTypeSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    if (oldWidget.controller == null) _controller.dispose();
    _controller = widget.controller ?? TextEditingController();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    // Invalidate any in-flight search up front; a stale result arriving while
    // the new query still debounces must not be reported.
    final generation = ++_generation;
    if (value.trim().isEmpty) {
      // Back to browse mode; any in-flight search was invalidated above.
      widget.onResults(null);
      return;
    }
    _debounce = Timer(_debounceDelay, () => unawaited(_runSearch(value, generation)));
  }

  Future<void> _runSearch(String query, int generation) async {
    final hits = await widget.searcher(query);
    // Drop results overtaken by a newer query or a cleared field.
    if (!mounted || generation != _generation) return;
    widget.onResults(hits);
  }

  @override
  Widget build(BuildContext context) {
    final decoration =
        widget.decoration ??
        InputDecoration(
          isDense: true,
          hintText: context.l10n.typeSearchHint,
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
        );
    return TextField(
      controller: _controller,
      onChanged: _onQueryChanged,
      style: widget.style,
      decoration: decoration.copyWith(
        suffixIcon: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => _controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: context.l10n.typeSearchClear,
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    _onQueryChanged("");
                  },
                ),
        ),
      ),
    );
  }
}
