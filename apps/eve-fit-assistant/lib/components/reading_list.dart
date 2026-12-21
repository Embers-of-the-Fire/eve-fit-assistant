import "package:flutter/material.dart";
import "package:flutter/rendering.dart";

/// A lazy sliver for a stable collection. Remember which row was opened (or
/// first visible), since wrapping and preceding sections change pixel offsets.
/// Give a different collection a different key.
class ReadingList extends StatefulWidget {
  const ReadingList({required this.itemCount, required this.itemBuilder, super.key});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<ReadingList> createState() => _ReadingListState();
}

class _ReadingListState extends State<ReadingList> {
  int? _anchor;
  ScrollPosition? _position;
  RenderSliverList get _list => context.findRenderObject()! as RenderSliverList;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.of(context).position;
    if (_position != position) {
      _position?.isScrollingNotifier.removeListener(_remember);
      _position = position;
      position.isScrollingNotifier.addListener(_remember);
    }
    MediaQuery.sizeOf(context);
    MediaQuery.textScalerOf(context);
    if (ModalRoute.isCurrentOf(context) == false) return;
    final anchor = _anchor;
    if (anchor != null && anchor < widget.itemCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore(anchor));
    }
  }

  @override
  void dispose() {
    _position?.isScrollingNotifier.removeListener(_remember);
    super.dispose();
  }

  void _remember() {
    final position = _position!;
    if (position.isScrollingNotifier.value) return;
    final list = _list;
    final pixels = position.pixels - list.constraints.precedingScrollExtent;
    _anchor = null;
    if (pixels < 0) return;
    for (var row = list.firstChild; row != null; row = list.childAfter(row)) {
      if (list.childScrollOffset(row)! + row.size.height > pixels) {
        _anchor = list.indexOf(row);
        break;
      }
    }
  }

  void _restore(int index, [int attempts = 4]) {
    if (!mounted || _anchor != index) return;
    final position = _position!;
    if (!position.hasContentDimensions || position.isScrollingNotifier.value) return;
    final list = _list;
    final start = list.constraints.precedingScrollExtent;
    final first = list.firstChild;
    var target = start;
    if (first != null) {
      for (RenderBox? row = first; row != null; row = list.childAfter(row)) {
        if (list.indexOf(row) != index) continue;
        final top = start + list.childScrollOffset(row)!;
        if (top >= position.pixels &&
            top + row.size.height <= position.pixels + position.viewportDimension) {
          return;
        }
        position.jumpTo(top.clamp(0, position.maxScrollExtent));
        return;
      }
      // A large reflow can put the anchor outside the lazy cache. Estimate
      // from the measured rows, then refine when its neighborhood is built.
      final last = list.lastChild!;
      final offset = list.childScrollOffset(first)!;
      final extent = list.childScrollOffset(last)! + last.size.height - offset;
      final average = extent / (list.indexOf(last) - list.indexOf(first) + 1);
      target += offset + (index - list.indexOf(first)) * average;
    }
    target = target.clamp(0.0, position.maxScrollExtent);
    if (attempts == 0 || (position.pixels - target).abs() < 1) return;
    position.jumpTo(target);
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore(index, attempts - 1));
  }

  @override
  Widget build(BuildContext context) => SliverList.builder(
    itemCount: widget.itemCount,
    itemBuilder: (context, index) => Listener(
      onPointerDown: (_) => _anchor = index,
      child: Focus(
        canRequestFocus: false,
        onFocusChange: (focused) {
          if (focused) _anchor = index;
        },
        child: widget.itemBuilder(context, index),
      ),
    ),
  );
}
