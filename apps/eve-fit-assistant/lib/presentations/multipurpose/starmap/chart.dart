import "dart:math" as math;
import "dart:ui" as ui;

import "package:efa_universe/efa_universe.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";

enum MapColor {
  security,
  region,
  constellation,
  faction;

  String label(BuildContext context) => switch (this) {
    security => context.l10n.starMapSecurity,
    region => context.l10n.starMapRegion,
    constellation => context.l10n.starMapConstellation,
    faction => context.l10n.starMapFaction,
  };

  Color forGroup(List<StarSystem> stars, ColorScheme scheme) {
    // Retain the data hues, but darken bright markers on light canvases.
    final light = scheme.brightness == Brightness.light;
    Color marker(Color color) => light ? Color.lerp(color, scheme.onSurface, .42)! : color;
    if (this == security) {
      final rating = stars.fold<double>(0, (sum, s) => sum + s.security) / stars.length;
      if (rating <= 0) return marker(const Color(0xffff606b));
      if (rating < .45) return marker(const Color(0xffffab52));
      return marker(
        Color.lerp(
          const Color(0xffe6ed78),
          const Color(0xff42deff),
          (rating - .45).clamp(0, .55) / .55,
        )!,
      );
    }
    final star = stars.first;
    final id = switch (this) {
      region => star.regionId,
      constellation => star.constellationId,
      _ => star.factionId,
    };
    if (id == 0) return scheme.onSurfaceVariant;
    return HSLColor.fromAHSL(1, (id * 137.508) % 360, .72, light ? .35 : .68).toColor();
  }
}

Offset _offset(Position point) => Offset(point.x, point.y);

class MapCamera extends ChangeNotifier {
  Size size = Size.zero;
  Offset center = Offset.zero;
  double scale = 1;
  double base = 1;
  Rect universe = Rect.zero;
  int? hovered;
  double get zoomLevel => scale / base;

  void hover(int? id) {
    if (id == hovered) return;
    hovered = id;
    notifyListeners();
  }

  Offset project(Position p) => (_offset(p) - center) * scale + size.center(Offset.zero);

  void fit(Rect rect, {double minimumZoom = 1}) {
    center = rect.center;
    scale = math
        .min(
          (size.width * .84) / math.max(rect.width, .001),
          (size.height * .72) / math.max(rect.height, .001),
        )
        .clamp(base * minimumZoom, base * 65536);
  }

  void reset() {
    center = universe.center;
    scale = base;
    notifyListeners();
  }

  void zoom(double factor, {Offset? anchor, Offset delta = Offset.zero}) {
    hovered = null;
    final local = (anchor ?? size.center(Offset.zero)) - size.center(Offset.zero);
    final next = (scale * factor).clamp(base * .6, base * 65536);
    center += (local - delta) / scale - local / next;
    scale = next;
    notifyListeners();
  }
}

class StarChart extends StatefulWidget {
  const StarChart({
    required this.atlas,
    required this.space,
    required this.schematic,
    required this.selected,
    required this.camera,
    required this.focusRevision,
    required this.showLines,
    required this.showLabels,
    required this.color,
    required this.onSelect,
    super.key,
  });
  final StarAtlas atlas;
  final int space;
  final bool schematic;
  final int? selected;
  final MapCamera camera;
  final int focusRevision;
  final bool showLines;
  final bool showLabels;
  final MapColor color;
  final ValueChanged<int?> onSelect;

  @override
  State<StarChart> createState() => _StarChartState();
}

class _StarChartState extends State<StarChart> {
  late StarLayout layout;
  ColorScheme? scheme;
  late Map<int, Color> colors;
  final labels = _LabelCache();
  bool reset = true;
  bool focus = false;
  double gestureScale = 1;
  MapCamera get camera => widget.camera;

  @override
  void initState() {
    super.initState();
    _layout();
  }

  void _layout() {
    layout = StarLayout(widget.atlas.spaces[widget.space]!, schematic: widget.schematic);
    camera.universe = _bounds(layout.points.values);
    camera.hovered = null;
    reset = true;
    focus = widget.selected != null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Theme.of(context).colorScheme;
    if (scheme == next) return;
    scheme = next;
    labels.clear();
    _colors();
  }

  void _colors() {
    colors = {
      for (final layer in layout.layers.values)
        for (final e in layer.members.entries) e.key: widget.color.forGroup(e.value, scheme!),
    };
  }

  @override
  void didUpdateWidget(StarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.space != oldWidget.space ||
        widget.schematic != oldWidget.schematic ||
        widget.atlas != oldWidget.atlas) {
      _layout();
      _colors();
    } else if (widget.color != oldWidget.color) {
      _colors();
    }
    if (widget.focusRevision != oldWidget.focusRevision) focus = true;
  }

  Rect _bounds(Iterable<Position> points) {
    var rect = Rect.fromCircle(center: _offset(points.first), radius: 0);
    for (final p in points) {
      rect = rect.expandToInclude(Rect.fromCircle(center: _offset(p), radius: 0));
    }
    return rect;
  }

  void _resize(Size size) {
    final zoom = camera.zoomLevel;
    camera.size = size;
    final bounds = camera.universe;
    camera.base = math.min(
      size.width * .84 / math.max(1, bounds.width),
      size.height * .72 / math.max(1, bounds.height),
    );
    camera.scale = zoom * camera.base;
    if (reset) {
      camera.center = bounds.center;
      camera.scale = camera.base;
      reset = false;
    }
    final id = widget.selected;
    if (focus && id != null) {
      if (layout.points[id] case final p?) {
        camera.center = _offset(p);
        final focusZoom = math.sqrt(layout.points.length).clamp(2, 32);
        camera.scale = math.max(camera.scale, camera.base * focusZoom);
      } else {
        final members = widget.atlas.members(id);
        camera.fit(
          _bounds(members.map((s) => layout.points[s.id]!)),
          minimumZoom: widget.atlas.regions.containsKey(id) ? 3 : 9,
        );
      }
    }
    focus = false;
  }

  @override
  void dispose() {
    labels.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (size.isEmpty) return const SizedBox.shrink();
      _resize(size);
      final painter = _ChartPainter(
        widget,
        layout,
        scheme!,
        colors,
        labels,
        MediaQuery.textScalerOf(context),
      );
      return MouseRegion(
        onHover: (event) => camera.hover(painter.hit(event.localPosition)),
        onExit: (_) => camera.hover(null),
        child: Listener(
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) {
              GestureBinding.instance.pointerSignalResolver.register(event, (_) {
                camera.zoom(math.exp(-event.scrollDelta.dy * .0025), anchor: event.localPosition);
              });
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (_) => gestureScale = 1,
            onScaleUpdate: (event) {
              if (event.scale <= 0) return;
              camera.zoom(
                event.scale / gestureScale,
                anchor: event.localFocalPoint,
                delta: event.focalPointDelta,
              );
              gestureScale = event.scale;
            },
            onTapUp: (event) => widget.onSelect(painter.hit(event.localPosition)),
            onDoubleTapDown: (event) => camera.zoom(2, anchor: event.localPosition),
            child: RepaintBoundary(child: CustomPaint(painter: painter)),
          ),
        ),
      );
    },
  );
}

class _LabelCache {
  final items = <(String, double), TextPainter>{};

  TextPainter get(String name, double size, Color color) {
    final key = (name, size);
    final existing = items.remove(key);
    if (existing != null) return items[key] = existing;
    if (items.length >= 512) items.remove(items.keys.first)!.dispose();
    return items[key] = TextPainter(
      text: TextSpan(
        text: name,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: "…",
    )..layout(maxWidth: 190);
  }

  void clear() {
    for (final t in items.values) {
      t.dispose();
    }
    items.clear();
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.chart, this.layout, this.scheme, this.colors, this.labels, this.scaler)
    : super(repaint: chart.camera);
  final StarChart chart;
  final StarLayout layout;
  final ColorScheme scheme;
  final Map<int, Color> colors;
  final _LabelCache labels;
  final TextScaler scaler;
  final hits = <int, Rect>{};
  final labelHits = <int, Rect>{};
  MapCamera get camera => chart.camera;

  int? hit(Offset point) {
    for (final entry in labelHits.entries) {
      if (entry.value.contains(point)) return entry.key;
    }
    int? result;
    var distance = double.infinity;
    for (final e in hits.entries) {
      if (!e.value.contains(point)) continue;
      final d = (e.value.center - point).distanceSquared;
      if (d < distance) {
        distance = d;
        result = e.key;
      }
    }
    return result;
  }

  MapLevel get level {
    if (!chart.schematic || layout.points.length < 100) return MapLevel.system;
    if (camera.zoomLevel < 2.6 && layout.layers[MapLevel.region]!.positions.length > 1) {
      return MapLevel.region;
    }
    if (camera.zoomLevel < 8) return MapLevel.constellation;
    return MapLevel.system;
  }

  @override
  void paint(Canvas canvas, Size size) {
    hits.clear();
    labelHits.clear();
    final viewport = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(viewport)
      ..drawColor(scheme.surface, BlendMode.src);
    final detail = level;
    final layer = layout.layers[detail]!;
    final projected = layer.positions.map((id, p) => MapEntry(id, camera.project(p)));
    final selected = chart.selected;
    final highlighted = <int>{};
    if (selected != null) {
      for (final s in chart.atlas.members(selected)) {
        highlighted.add(switch (detail) {
          MapLevel.region => s.regionId,
          MapLevel.constellation => s.constellationId,
          MapLevel.system => s.id,
        });
      }
    }
    final near = <int>{};
    final paint = Paint();
    final batches = List.generate(4, (_) => <Offset>[]);
    for (final edge in layer.links) {
      final a = projected[edge.from]!;
      final b = projected[edge.to]!;
      final active = highlighted.contains(edge.from) || highlighted.contains(edge.to);
      if (active) near.addAll([edge.from, edge.to]);
      if (!chart.showLines || !viewport.overlaps(Rect.fromPoints(a, b).inflate(1))) continue;
      batches[active ? 3 : edge.kind.clamp(0, 2)]
        ..add(a)
        ..add(b);
    }
    final lineColors = [
      scheme.onSurfaceVariant.withValues(alpha: .25),
      scheme.secondary.withValues(alpha: .5),
      scheme.tertiary.withValues(alpha: .65),
      scheme.primary,
    ];
    for (final (i, batch) in batches.indexed) {
      if (batch.isEmpty) continue;
      paint
        ..color = lineColors[i]
        ..strokeWidth = i == 3
            ? 2
            : chart.schematic
            ? 1.2
            : .7;
      canvas.drawPoints(ui.PointMode.lines, batch, paint);
    }
    final visible = viewport.inflate(24);
    final ids = projected.keys.where((id) => visible.contains(projected[id]!)).toList();
    final groups = detail != MapLevel.system;
    final radius = groups ? 5.0 : (camera.zoomLevel * .3).clamp(1.3, 4.0);
    for (final id in ids) {
      final point = projected[id]!;
      hits[id] = Rect.fromCircle(center: point, radius: 14);
      final color = colors[id]!;
      if (highlighted.contains(id)) {
        canvas
          ..drawCircle(point, radius + 4, paint..color = scheme.primary)
          ..drawCircle(point, radius + 2, paint..color = scheme.surface);
      }
      canvas.drawCircle(
        point,
        radius,
        paint
          ..color = selected == null || near.contains(id) || highlighted.contains(id)
              ? color
              : color.withValues(alpha: .48),
      );
    }
    final boxes = chart.schematic && !groups && (camera.zoomLevel >= 16 || ids.length < 55);
    final occupied = <Rect>[];
    final hovered = camera.hovered;
    if (chart.showLabels || selected != null || hovered != null) {
      // Selection first, then its neighbours, then other visible names.
      final priority = [
        if (hovered != null && hits.containsKey(hovered)) hovered,
        ...ids.where(highlighted.contains),
        ...ids.where((id) => near.contains(id) && !highlighted.contains(id)),
        ...ids.where((id) => !near.contains(id) && !highlighted.contains(id)),
      ];
      for (final id in priority) {
        if (labelHits.containsKey(id)) continue;
        final active = highlighted.contains(id) || hovered == id;
        if (!active && (!chart.showLabels || (!groups && ids.length > 450 && !near.contains(id)))) {
          continue;
        }
        if (occupied.length >= 180) break;
        final point = projected[id]!;
        final name = chart.atlas.names[id]!;
        final star = chart.atlas.systems[id];
        final label = labels.get(
          (boxes || active) && star != null ? "$name  ${star.security.toStringAsFixed(2)}" : name,
          scaler.scale(groups ? 13 : 12),
          scheme.onSurface,
        );
        var rect = Rect.fromCenter(
          center: boxes ? point : point + Offset(0, -radius - label.height / 2 - 4),
          width: label.width + 12,
          height: label.height + 6,
        );
        if (rect.width < size.width) {
          rect = rect.shift(Offset(rect.left.clamp(0, size.width - rect.width) - rect.left, 0));
        }
        if (!active &&
            ids.length < 450 &&
            ids.any((other) => other != id && rect.contains(projected[other]!))) {
          continue;
        }
        if (occupied.any((other) => other.overlaps(rect))) continue;
        occupied.add(rect.inflate(2));
        final shape = RRect.fromRectAndRadius(rect, const Radius.circular(5));
        canvas.drawRRect(shape, paint..color = scheme.surfaceContainer);
        if (boxes || active) {
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = active ? 2 : 1
            ..color = active ? scheme.primary : colors[id]!;
          canvas.drawRRect(shape, paint);
          paint.style = PaintingStyle.fill;
        }
        label.paint(canvas, rect.topLeft + const Offset(6, 3));
        labelHits[id] = rect;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) => true;
}
