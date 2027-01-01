import "dart:async";

import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/pages/workspace/data_update_banner.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/target_view.dart";
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

typedef WorkspaceTargetOpen = void Function(WorkspaceTarget target, String title, String? subtitle);

class MultipurposeDesktopWorkspacePage extends ConsumerStatefulWidget {
  const MultipurposeDesktopWorkspacePage({required this.tools, required this.onOpen, super.key});

  final WorkspaceGroups tools;
  final WorkspaceTargetOpen onOpen;

  @override
  ConsumerState<MultipurposeDesktopWorkspacePage> createState() => _DesktopWorkspaceState();
}

class _DesktopWorkspaceState extends ConsumerState<MultipurposeDesktopWorkspacePage> {
  final _search = TextEditingController();
  WorkspaceArea? _activityFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim().toLowerCase();

  bool _matches(WorkspaceTargetDetails details) {
    final query = _query;
    if (query.isEmpty) return true;
    return "${details.title} ${details.subtitle ?? ""} ${details.toolLabel}".toLowerCase().contains(
      query,
    );
  }

  Set<WorkspaceArea> get _availableAreas => {
    WorkspaceArea.community,
    for (final tool in widget.tools.values.expand((entries) => entries))
      if (tool.tool != null) workspaceAreaForTool(tool.tool!),
  };

  void _open(WorkspaceTargetDetails details) {
    if (!details.available) return;
    widget.onOpen(details.target, details.title, details.subtitle);
  }

  void _clearSearch() {
    _search.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(workspaceManagerProvider);
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final activities = [
      for (final activity in snapshot.activities)
        workspaceTargetDetails(
          context,
          ref,
          activity.target,
          titleFallback: activity.titleFallback,
          subtitleFallback: activity.subtitleFallback,
          openedAt: activity.openedAt,
        ),
    ];
    final visibleActivities = activities
        .where(
          (activity) =>
              !activity.gated &&
              (_activityFilter == null || activity.target.area == _activityFilter) &&
              _matches(activity),
        )
        .toList();
    final firstVisit = snapshot.activities.isEmpty;

    return DesktopPane(
      title: loc.workspaceHome,
      search: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        style: tokens.body,
        decoration: DesktopPane.decoration(context, loc.workspaceDesktopSearch).copyWith(
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: loc.typeSearchClear,
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear),
                ),
        ),
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            const DataUpdateBanner(),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1480),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final padding = (bounds.maxWidth * .025).clamp(20.0, 38.0);
                    return Padding(
                      padding: EdgeInsets.fromLTRB(padding, 24, padding, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (activities.isNotEmpty)
                            _ActivitySection(
                              activities: visibleActivities,
                              filter: _activityFilter,
                              availableAreas: _availableAreas,
                              searching: _query.isNotEmpty,
                              onFilter: (area) => setState(() => _activityFilter = area),
                              onOpen: _open,
                              onReset: () {
                                _activityFilter = null;
                                _clearSearch();
                              },
                            ),
                          if (firstVisit) _FirstVisitTools(tools: widget.tools, query: _query),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivitySection extends ConsumerWidget {
  const _ActivitySection({
    required this.activities,
    required this.filter,
    required this.availableAreas,
    required this.searching,
    required this.onFilter,
    required this.onOpen,
    required this.onReset,
  });

  final List<WorkspaceTargetDetails> activities;
  final WorkspaceArea? filter;
  final Set<WorkspaceArea> availableAreas;
  final bool searching;
  final ValueChanged<WorkspaceArea?> onFilter;
  final ValueChanged<WorkspaceTargetDetails> onOpen;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                loc.workspaceRecentActivity,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            DropdownButtonHideUnderline(
              child: Semantics(
                label: loc.workspaceFilterActivityLabel,
                child: DropdownButton<WorkspaceArea?>(
                  value: filter,
                  borderRadius: BorderRadius.circular(12),
                  items: [
                    DropdownMenuItem(child: Text(loc.workspaceAllTools)),
                    for (final area in WorkspaceArea.values.where(availableAreas.contains))
                      DropdownMenuItem(
                        value: area,
                        child: Text(workspaceAreaLabel(context, ref, area)),
                      ),
                  ],
                  onChanged: onFilter,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (activities.isEmpty)
          _WorkspaceEmpty(
            icon: Icons.filter_list,
            title: loc.workspaceNoMatchingActivity,
            description: loc.workspaceNoMatchingActivityDescription,
            actionLabel: loc.workspaceResetFilters,
            onAction: onReset,
          )
        else
          for (final details in activities)
            _ActivityRow(details: details, onOpen: () => onOpen(details)),
      ],
    );
  }
}

class _ActivityRow extends ConsumerWidget {
  const _ActivityRow({required this.details, required this.onOpen});

  final WorkspaceTargetDetails details;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final subtitle = details.resolving || details.available
        ? details.subtitle
        : loc.workspaceUnavailableDescription;
    return Material(
      key: ValueKey("workspace-activity-${details.target.key}"),
      color: Colors.transparent,
      child: InkWell(
        onTap: details.available ? onOpen : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              WorkspaceToolIcon(area: details.target.area),
              const SizedBox(width: 14),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      details.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: details.available ? scheme.onSurfaceVariant : scheme.error,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (MediaQuery.sizeOf(context).width >= 1180)
                Expanded(
                  child: Text(
                    details.toolLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              const SizedBox(width: 12),
              if (details.resolving)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (!details.available)
                IconButton(
                  tooltip: loc.workspaceRemoveActivity,
                  onPressed: () => unawaited(
                    ref.read(workspaceManagerProvider.notifier).removeActivity(details.target),
                  ),
                  icon: const Icon(Icons.close, size: 19),
                )
              else ...[
                if (details.openedAt != null)
                  Text(
                    workspaceRelativeTime(context, details.openedAt!),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FirstVisitTools extends StatelessWidget {
  const _FirstVisitTools({required this.tools, required this.query});

  final WorkspaceGroups tools;
  final String query;

  @override
  Widget build(BuildContext context) {
    final entries = [
      for (final group in tools.entries)
        for (final tool in group.value)
          if ("${group.key} ${tool.title} ${tool.hint ?? ""}".toLowerCase().contains(query)) tool,
    ];
    if (entries.isEmpty) return Center(child: Text(context.l10n.workspaceNoResults));
    return LayoutBuilder(
      builder: (context, bounds) {
        final columns = bounds.maxWidth >= 760
            ? 3
            : bounds.maxWidth >= 480
            ? 2
            : 1;
        final width = (bounds.maxWidth - 16 * (columns - 1)) / columns;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final tool in entries)
              SizedBox(
                width: width,
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: tool.open,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          WorkspaceToolIcon(area: workspaceAreaForTool(tool.tool!)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tool.title, style: Theme.of(context).textTheme.titleMedium),
                                if (tool.hint != null)
                                  Text(
                                    tool.hint!,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WorkspaceEmpty extends StatelessWidget {
  const _WorkspaceEmpty({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: scheme.onSurfaceVariant),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
