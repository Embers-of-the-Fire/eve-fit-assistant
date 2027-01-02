import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/browse_data.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Only the visible branches contribute rows. Expansion belongs to the browser
/// so switching to a flat query or an inspector never loses the browse tree.
class TypeDatabaseTreeSidebar extends StatelessWidget {
  const TypeDatabaseTreeSidebar({
    required this.data,
    required this.selectedCategoryId,
    required this.selectedGroupId,
    required this.expandedCategories,
    required this.flat,
    required this.onCategorySelect,
    required this.onGroupSelect,
    required this.onExpansionChanged,
    required this.onCollapse,
    super.key,
  });

  final TypeDatabaseBrowseData data;
  final int? selectedCategoryId;
  final int? selectedGroupId;
  final Set<int> expandedCategories;
  final bool flat;
  final ValueChanged<int?> onCategorySelect;
  final ValueChanged<int> onGroupSelect;
  final void Function(int id, {required bool expanded}) onExpansionChanged;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colorScheme;
    final rows = <(int?, int?)>[
      (null, null),
      for (final category in data.categories) ...[
        (category.categoryId, null),
        if (!flat && expandedCategories.contains(category.categoryId))
          for (final group in data.groups(category.categoryId))
            (category.categoryId, group.groupId),
      ],
    ];
    return Column(
      key: const ValueKey("type-database-sidebar"),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l10n.typeDatabaseCategories,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              if (!flat)
                IconButton(
                  tooltip: context.l10n.typeDatabaseCollapse,
                  onPressed: expandedCategories.isEmpty ? null : onCollapse,
                  icon: const Icon(Icons.unfold_less),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: PageStorageKey(("type-database-tree", flat)),
            primary: false,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final (category, group) = rows[index];
              final selected = selectedCategoryId == category && selectedGroupId == group;
              final expanded = expandedCategories.contains(category);
              final toggle = category != null && !flat && data.groups(category).isNotEmpty;
              final key = group != null
                  ? "group-$group"
                  : category != null
                  ? "category-$category"
                  : "all";
              final foreground = selected ? colors.onSecondaryContainer : colors.onSurface;
              return Material(
                color: selected ? colors.secondaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: Semantics(
                  key: ValueKey("type-database-tree-$key"),
                  selected: selected,
                  button: true,
                  child: InkWell(
                    onTap: () => group == null ? onCategorySelect(category) : onGroupSelect(group),
                    child: Row(
                      children: [
                        if (group == null && toggle)
                          Semantics(
                            expanded: expanded,
                            child: IconButton(
                              key: ValueKey("type-database-tree-toggle-$category"),
                              tooltip: expanded
                                  ? MaterialLocalizations.of(context).expandedIconTapHint
                                  : MaterialLocalizations.of(context).collapsedIconTapHint,
                              onPressed: () => onExpansionChanged(category, expanded: !expanded),
                              icon: Icon(
                                expanded ? Icons.expand_more : Icons.chevron_right,
                                size: 20,
                              ),
                            ),
                          )
                        else if (!flat)
                          SizedBox(
                            width: 48,
                            child: category == null
                                ? const Icon(Icons.grid_view_outlined, size: 18)
                                : null,
                          )
                        else
                          const SizedBox(width: 12),
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: DefaultTextStyle(
                                      style:
                                          (group == null
                                                  ? theme.textTheme.labelLarge
                                                  : theme.textTheme.bodyMedium)!
                                              .copyWith(color: foreground),
                                      child: group != null
                                          ? GroupNameText(groupId: group)
                                          : category == null
                                          ? Text(context.l10n.typeDatabaseCategoryAll)
                                          : CategoryNameText(categoryId: category),
                                    ),
                                  ),
                                  if (group != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      "${data.count(group)}",
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: selected ? foreground : colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
