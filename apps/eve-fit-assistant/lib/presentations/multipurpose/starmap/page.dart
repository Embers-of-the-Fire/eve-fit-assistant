import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_universe/efa_universe.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/features/starmap/data.dart";
import "package:eve_fit_assistant/features/workspace/activity.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/starmap/chart.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

@RoutePage()
class StarMapPage extends ConsumerWidget {
  const StarMapPage({this.initialRoute, this.routeRevision = 0, super.key});

  final WorkspaceRouteTarget? initialRoute;
  final int routeRevision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atlas = ref.watch(starAtlasProvider);
    final data = atlas.asData?.value;
    if (data != null) {
      return _MapView(
        data,
        key: ObjectKey(data),
        initialRoute: initialRoute,
        routeRevision: routeRevision,
      );
    }
    final child = atlas.isLoading
        ? const Center(child: CircularProgressIndicator())
        : AppErrorView(
            error: Errors.starMapLoadFailed(),
            actions: [
              FilledButton(
                onPressed: () => ref.invalidate(starAtlasProvider),
                child: Text(context.l10n.fitPageRetryAction),
              ),
            ],
          );
    final scope = DestinationScope.maybeOf(context);
    if (scope != null && EfaTokens.of(context).wide) {
      return DesktopPane(title: context.l10n.starMap, child: child);
    }
    return Layout(title: context.l10n.starMap, child: child);
  }
}

class _MapView extends ConsumerStatefulWidget {
  const _MapView(this.atlas, {this.initialRoute, this.routeRevision = 0, super.key});
  final StarAtlas atlas;
  final WorkspaceRouteTarget? initialRoute;
  final int routeRevision;

  @override
  ConsumerState<_MapView> createState() => _MapViewState();
}

class _MapViewState extends ConsumerState<_MapView> {
  StarAtlas get atlas => widget.atlas;
  late int space = atlas.spaces.containsKey(MapSpace.known)
      ? MapSpace.known
      : atlas.spaces.keys.first;
  int? selected;
  StarSystem? origin;
  StarSystem? destination;
  int? gateJumps;
  final jumpRange = TextEditingController();
  int focusRevision = 0;
  final camera = MapCamera();

  @override
  void initState() {
    super.initState();
    _restoreRoute(widget.initialRoute);
  }

  @override
  void didUpdateWidget(covariant _MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routeRevision != widget.routeRevision) {
      _restoreRoute(widget.initialRoute);
    }
  }

  void _restoreRoute(WorkspaceRouteTarget? target) {
    if (target == null) return;
    final from = atlas.systems[target.originId];
    final to = atlas.systems[target.destinationId];
    if (from == null || to == null) return;
    final jumps = atlas.gateJumps(from.id, to.id);
    if (jumps == null) return;
    origin = from;
    destination = to;
    gateJumps = jumps;
    selected = from.id;
    space = MapSpace.primary(from.regionId);
    focusRevision++;
  }

  @override
  void dispose() {
    jumpRange.dispose();
    camera.dispose();
    super.dispose();
  }

  String spaceName(int id) => switch (id) {
    MapSpace.known => context.l10n.starMapKnown,
    MapSpace.wormhole => context.l10n.starMapWormhole,
    MapSpace.abyss => context.l10n.starMapAbyss,
    MapSpace.voidSpace => context.l10n.starMapVoid,
    _ => atlas.names[id] ?? "$id",
  };

  void select(int? id, {bool focus = false}) {
    setState(() {
      selected = id;
      if (id == null) return;
      final region = atlas.members(id).first.regionId;
      if (space != MapSpace.pochven || region != MapSpace.pochven) {
        space = MapSpace.primary(region);
      }
      if (focus) focusRevision++;
    });
  }

  Future<void> search() async {
    var query = "";
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final ids = query.trim().isEmpty
              ? atlas.spaces[space]!.map((s) => s.regionId).toSet().toList()
              : atlas.search(query);
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: FractionallySizedBox(
              heightFactor: .8,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: context.l10n.starMapSearch,
                      ),
                      onChanged: (s) => update(() => query = s),
                      onSubmitted: (_) {
                        if (ids.isNotEmpty) Navigator.pop(context, ids.first);
                      },
                    ),
                  ),
                  if (ids.isEmpty) Text(context.l10n.starMapEmpty),
                  Expanded(
                    child: ListView.builder(
                      itemCount: ids.length,
                      itemBuilder: (context, i) {
                        final id = ids[i];
                        final star = atlas.members(id).first;
                        return ListTile(
                          title: Text(atlas.names[id]!),
                          subtitle: Text(
                            [
                              if (atlas.regions.containsKey(id))
                                context.l10n.starMapRegion
                              else if (atlas.constellations.containsKey(id))
                                context.l10n.starMapConstellation
                              else
                                atlas.names[star.constellationId]!,
                              if (id != star.regionId) atlas.names[star.regionId]!,
                              "$id",
                            ].join(" · "),
                          ),
                          onTap: () => Navigator.pop(context, id),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mounted && result != null) select(result, focus: true);
  }

  Future<void> displaySettings() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final settings = ref.watch(appSettingServiceProvider);
          final update = ref.read(appSettingServiceProvider.notifier).update;
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(title: Text(context.l10n.starMapColor)),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final color in MapColor.values)
                      ChoiceChip(
                        label: Text(color.label(context)),
                        selected: settings.starMapColor == color.name,
                        onSelected: (_) => update((s) => s.copyWith(starMapColor: color.name)),
                      ),
                  ],
                ),
                SwitchListTile(
                  title: Text(context.l10n.starMapGates),
                  value: settings.starMapLines,
                  onChanged: (v) => update((s) => s.copyWith(starMapLines: v)),
                ),
                SwitchListTile(
                  title: Text(context.l10n.starMapLabels),
                  value: settings.starMapLabels,
                  onChanged: (v) => update((s) => s.copyWith(starMapLabels: v)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _controlPanel({required Widget child, bool outlined = true}) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: outlined ? BorderSide(color: scheme.outlineVariant) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _spaceSelector() => _controlPanel(
    child: SizedBox(
      width: 200,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, end: 10),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            isExpanded: true,
            value: space,
            items: [
              for (final id in atlas.spaces.keys)
                DropdownMenuItem(
                  value: id,
                  child: Text(spaceName(id), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) {
              if (id != null && id != space) {
                setState(() {
                  space = id;
                  selected = null;
                });
              }
            },
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = ref.watch(appSettingServiceProvider);
    final schematic = settings.starMapSchematic;
    final scope = DestinationScope.maybeOf(context);
    final embedded = scope != null && EfaTokens.of(context).wide;
    final body = LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 840;
        final chart = Stack(
          fit: StackFit.expand,
          children: [
            StarChart(
              atlas: atlas,
              space: space,
              schematic: schematic,
              selected: selected,
              camera: camera,
              focusRevision: focusRevision,
              showLines: settings.starMapLines,
              showLabels: settings.starMapLabels,
              color: MapColor.values.asNameMap()[settings.starMapColor] ?? MapColor.security,
              onSelect: (id) => select(id, focus: id != null && !atlas.systems.containsKey(id)),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: _controlPanel(
                outlined: false,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: true, label: Text(l.starMapSchematic)),
                    ButtonSegment(value: false, label: Text(l.starMapPhysical)),
                  ],
                  selected: {schematic},
                  onSelectionChanged: (v) => ref
                      .read(appSettingServiceProvider.notifier)
                      .update((s) => s.copyWith(starMapSchematic: v.single)),
                ),
              ),
            ),
            Positioned(
              left: 10,
              bottom: 10,
              right: 70,
              child: Align(alignment: Alignment.bottomLeft, child: _spaceSelector()),
            ),
            Positioned(
              right: 10,
              top: 10,
              bottom: 10,
              child: Align(
                alignment: Alignment.bottomRight,
                child: _controlPanel(
                  child: Wrap(
                    direction: Axis.vertical,
                    textDirection: TextDirection.rtl,
                    children: [
                      if (!embedded)
                        IconButton(
                          tooltip: l.starMapSearch,
                          icon: const Icon(Icons.search),
                          onPressed: search,
                        ),
                      IconButton(
                        tooltip: l.starMapSettings,
                        icon: const Icon(Icons.tune),
                        onPressed: displaySettings,
                      ),
                      IconButton(
                        tooltip: l.starMapZoomIn,
                        icon: const Icon(Icons.add),
                        onPressed: () => camera.zoom(1.6),
                      ),
                      IconButton(
                        tooltip: l.starMapZoomOut,
                        icon: const Icon(Icons.remove),
                        onPressed: () => camera.zoom(1 / 1.6),
                      ),
                      IconButton(
                        tooltip: l.starMapFit,
                        icon: const Icon(Icons.fit_screen),
                        onPressed: () {
                          select(null);
                          camera.reset();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        final id = selected;
        return Flex(
          direction: wide ? Axis.horizontal : Axis.vertical,
          children: [
            Expanded(child: chart),
            if (id != null)
              SizedBox(
                width: wide ? 300 : null,
                height: wide ? null : bounds.maxHeight * .32,
                child: _inspector(id),
              ),
          ],
        );
      },
    );
    if (!embedded) {
      return Layout(title: l.starMap, child: body);
    }
    return DesktopPane(
      title: l.starMap,
      search: Autocomplete<int>(
        displayStringForOption: (id) => atlas.names[id]!,
        optionsBuilder: (value) =>
            value.text.trim().isEmpty ? const <int>[] : atlas.search(value.text),
        onSelected: (id) => select(id, focus: true),
        fieldViewBuilder: (context, controller, focus, submit) => TextField(
          controller: controller,
          focusNode: focus,
          decoration: DesktopPane.decoration(context, l.starMapSearch),
          onSubmitted: (_) => submit(),
        ),
      ),
      child: body,
    );
  }

  void setEndpoints(StarSystem? from, StarSystem? to) {
    setState(() {
      origin = from;
      destination = to;
      gateJumps = from == null || to == null ? null : atlas.gateJumps(from.id, to.id);
      final jumps = gateJumps;
      if (from != null && to != null && jumps != null) {
        recordWorkspaceOpen(
          context,
          ref.read(workspaceManagerProvider.notifier),
          WorkspaceRouteTarget(originId: from.id, destinationId: to.id),
          title: "${atlas.names[from.id]} → ${atlas.names[to.id]}",
          subtitle: jumps == 0
              ? context.l10n.workspaceRouteNoGate
              : context.l10n.workspaceRouteSummary(count: jumps),
        );
      }
    });
  }

  Widget _planner(StarSystem star) {
    final l = context.l10n;
    final from = origin;
    final to = destination;
    final distance = from == null || to == null ? null : distanceLightYears(from, to);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          children: [
            TextButton(onPressed: () => setEndpoints(star, to), child: Text(l.starMapSetOrigin)),
            TextButton(
              onPressed: () => setEndpoints(from, star),
              child: Text(l.starMapSetDestination),
            ),
          ],
        ),
        if (from != null || to != null)
          Row(
            children: [
              Expanded(
                child: Text("${atlas.names[from?.id] ?? "…"} → ${atlas.names[to?.id] ?? "…"}"),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                onPressed: () => setEndpoints(null, null),
                icon: const Icon(Icons.clear),
              ),
            ],
          ),
        if (distance != null) ...[
          Text("${distance.toStringAsFixed(3)} ${l.starMapLightYears}"),
          Text(gateJumps == null ? l.starMapNoRoute : "${l.starMapGateJumps}: $gateJumps"),
          TextField(
            controller: jumpRange,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l.starMapJumpRange),
          ),
          ValueListenableBuilder(
            valueListenable: jumpRange,
            builder: (context, value, _) {
              final range = double.tryParse(value.text.replaceAll(",", "."));
              if (range == null || !range.isFinite || range <= 0) return const SizedBox.shrink();
              return Text(distance <= range ? l.starMapInRange : l.starMapOutOfRange);
            },
          ),
        ],
      ],
    );
  }

  Widget _inspector(int id) {
    final l = context.l10n;
    final star = atlas.systems[id];
    final members = atlas.members(id);
    final first = members.first;
    final destinations = star == null
        ? members.map((s) => s.id).toList()
        : star.gates.map((g) => g.destination).toSet().toList();
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Column(
        children: [
          ListTile(
            title: Text(atlas.names[id]!),
            subtitle: Text(
              "$id${star == null ? "" : " · ${l.starMapSecurity} ${star.security.toStringAsFixed(3)}"}",
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.starMapFocus,
                  onPressed: () => select(id, focus: true),
                  icon: const Icon(Icons.my_location),
                ),
                IconButton(
                  tooltip: l.close,
                  onPressed: () => select(null),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              key: ValueKey(id),
              itemCount: destinations.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (star != null) _planner(star),
                        Wrap(
                          children: [
                            for (final parent in [
                              if (star != null) first.constellationId,
                              if (id != first.regionId) first.regionId,
                            ])
                              TextButton(
                                onPressed: () => select(parent, focus: true),
                                child: Text(atlas.names[parent]!),
                              ),
                          ],
                        ),
                        Text(
                          "${star == null ? l.starMapSystems : l.starMapNeighbors} · ${destinations.length}",
                        ),
                      ],
                    ),
                  );
                }
                final target = destinations[i - 1];
                return ListTile(
                  dense: true,
                  title: Text(atlas.names[target]!),
                  trailing: Text(atlas.systems[target]!.security.toStringAsFixed(2)),
                  onTap: () => select(target, focus: true),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
