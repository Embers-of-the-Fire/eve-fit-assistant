import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/type_sort.dart";
import "package:flutter/material.dart";

String typeDatabaseSortKeyLabel(BuildContext context, TypeSortKey? key) => switch (key) {
  null => context.l10n.typeDatabaseSortDefault,
  TypeSortKey.name => context.l10n.typeDatabaseSortName,
  TypeSortKey.typeId => context.l10n.typeDatabaseSortTypeId,
  TypeSortKey.metaLevel => context.l10n.typeDatabaseSortMetaLevel,
  TypeSortKey.group => context.l10n.typeDatabaseSortGroup,
  TypeSortKey.category => context.l10n.typeDatabaseSortCategory,
};

Widget _menuCheckIcon(bool checked) =>
    checked ? const Icon(Icons.check, size: 18) : const SizedBox(width: 18);

Widget _menuAnchorButton({
  required BuildContext context,
  required MenuController controller,
  required IconData icon,
  required Widget label,
  required bool bordered,
}) {
  final tokens = EfaTokens.of(context);
  return TextButton(
    style: TextButton.styleFrom(
      padding: const .symmetric(horizontal: 8),
      visualDensity: VisualDensity.compact,
      side: bordered ? BorderSide(color: tokens.control) : null,
      shape: bordered
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(EfaTokens.controlRadius))
          : null,
    ),
    onPressed: () => controller.isOpen ? controller.close() : controller.open(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final remaining = constraints.maxWidth.isFinite ? constraints.maxWidth - 58 : 200.0;
        final labelWidth = remaining.clamp(0.0, 200.0);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: labelWidth),
              child: label,
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        );
      },
    ),
  );
}

class TypeDatabaseCategorySelector extends StatelessWidget {
  const TypeDatabaseCategorySelector({
    required this.collection,
    required this.categoryId,
    required this.onChanged,
    super.key,
  });

  final RepoCollectionService collection;
  final int? categoryId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final categories = collection.getAllCategories().toList()
      ..sort((a, b) => a.categoryId.compareTo(b.categoryId));
    return MenuAnchor(
      builder: (context, controller, _) => _menuAnchorButton(
        context: context,
        controller: controller,
        icon: Icons.category_outlined,
        bordered: false,
        label: categoryId == null
            ? Text(
                context.l10n.typeDatabaseCategoryAll,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              )
            : CategoryNameText(categoryId: categoryId!, overflow: TextOverflow.ellipsis),
      ),
      menuChildren: [
        MenuItemButton(
          key: const ValueKey("type-database-category-all"),
          onPressed: () => onChanged(null),
          leadingIcon: _menuCheckIcon(categoryId == null),
          child: Text(context.l10n.typeDatabaseCategoryAll),
        ),
        for (final category in categories)
          MenuItemButton(
            key: ValueKey("type-database-category-${category.categoryId}"),
            onPressed: () => onChanged(category.categoryId),
            leadingIcon: _menuCheckIcon(categoryId == category.categoryId),
            child: CategoryNameText(categoryId: category.categoryId),
          ),
      ],
    );
  }
}

class TypeDatabaseSortControls extends StatelessWidget {
  const TypeDatabaseSortControls({
    required this.sortKey,
    required this.direction,
    required this.onSortKeySelected,
    required this.onDirectionToggle,
    this.bordered = false,
    super.key,
  });

  final TypeSortKey? sortKey;
  final TypeSortDirection direction;
  final ValueChanged<TypeSortKey?> onSortKeySelected;
  final VoidCallback onDirectionToggle;
  final bool bordered;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: MenuAnchor(
          builder: (context, controller, _) => _menuAnchorButton(
            context: context,
            controller: controller,
            icon: Icons.sort,
            bordered: bordered,
            label: Text(
              typeDatabaseSortKeyLabel(context, sortKey),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          menuChildren: [
            for (final key in [null, ...TypeSortKey.values])
              MenuItemButton(
                key: ValueKey("type-database-sort-$key"),
                onPressed: () => onSortKeySelected(key),
                leadingIcon: _menuCheckIcon(sortKey == key),
                child: Text(typeDatabaseSortKeyLabel(context, key)),
              ),
          ],
        ),
      ),
      if (sortKey != null)
        IconButton(
          key: const ValueKey("type-database-sort-direction"),
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          tooltip: direction == TypeSortDirection.ascending
              ? context.l10n.typeDatabaseSortAscending
              : context.l10n.typeDatabaseSortDescending,
          icon: Icon(
            direction == TypeSortDirection.ascending ? Icons.arrow_upward : Icons.arrow_downward,
          ),
          onPressed: onDirectionToggle,
        ),
    ],
  );
}
