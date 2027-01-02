import "dart:async";

import "package:efa_constant/eve.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/localized_text.dart";
import "package:eve_fit_assistant/constant/assets.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class TypeDatabaseTypeIcon extends ConsumerWidget {
  const TypeDatabaseTypeIcon({required this.typeId, this.well = true, super.key});

  final int typeId;
  final bool well;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    final overlay = ref.watch(
      repoCollectionProvider.select((c) {
        final info = c?.getType(typeId);
        return info == null ? null : c?.getMetaGroup(info.metaGroupId)?.icon;
      }),
    );
    final size = well ? 46.0 : 30.0;
    final icon = type == null
        ? Image(image: ImageAssets.unknownIcon, width: size, height: size)
        : EveIcon(icon: type.icon, overlayIcon: overlay, size: size, overlaySize: well ? 18 : 15);
    if (!well) return SizedBox(width: 40, height: 40, child: Center(child: icon));
    return ClipRRect(borderRadius: BorderRadius.circular(12), child: icon);
  }
}

class TypeDatabaseTypeSubtitle extends ConsumerWidget {
  const TypeDatabaseTypeSubtitle({
    required this.typeId,
    this.includeCategory = false,
    this.includeMeta = false,
    this.includeMarket = false,
    super.key,
  });

  final int typeId;
  final bool includeCategory;
  final bool includeMeta;
  final bool includeMarket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    if (type == null) return const SizedBox.shrink();
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getGroup(type.groupId)));
    final category = includeCategory
        ? ref.watch(repoCollectionProvider.select((c) => c?.getCategory(group?.categoryId ?? -1)))
        : null;
    final meta = includeMeta
        ? ref.watch(repoCollectionProvider.select((c) => c?.getMetaGroup(type.metaGroupId)))
        : null;
    return Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (includeMarket && type.hasMarketGroupId()) ...[
          MarketGroupNameText(marketGroupId: type.marketGroupId),
          const Text("·"),
        ],
        if (category != null) ...[
          CategoryNameText(categoryId: category.categoryId),
          const Text("·"),
        ],
        if (group != null) GroupNameText(groupId: group.groupId),
        if (meta != null) ...[const Text("·"), LocalizedText(localizationKey: meta.metaGroupName)],
      ],
    );
  }
}

class TypeDatabaseCompactTypeTile extends ConsumerWidget {
  const TypeDatabaseCompactTypeTile({required this.typeId, super.key});

  final int typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    return TypeListTile(
      typeId: typeId,
      leading: TypeDatabaseTypeIcon(typeId: typeId, well: false),
      subtitle: type == null ? null : TypeDatabaseTypeSubtitle(typeId: typeId, includeMeta: true),
      trailing: const Icon(Icons.chevron_right),
      fallbackLeading: const Image(image: ImageAssets.unknownIcon, height: 32),
      onTap: () => unawaited(showItemDetailPage(context, typeId: typeId)),
    );
  }
}

class TypeDatabaseCategoryRow extends ConsumerWidget {
  const TypeDatabaseCategoryRow({
    required this.categoryId,
    required this.groupCount,
    required this.onTap,
    super.key,
  });

  final int groupCount;

  final int categoryId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(repoCollectionProvider.select((c) => c?.getCategory(categoryId)));
    if (category == null) {
      return ListTile(
        title: Text(context.l10n.fallbackCategoryUnavailable(categoryId: categoryId)),
      );
    }
    return _WideRow(
      onTap: onTap,
      icon: EveIcon(
        icon: category.icon,
        acceptGraphic: false,
        size: 22,
        fallbackIcon: const Icon(Icons.list),
      ),
      name: CategoryNameText(categoryId: categoryId),
      trailingText: context.l10n.typeDatabaseGroups(count: groupCount),
    );
  }
}

class TypeDatabaseGroupRow extends ConsumerWidget {
  const TypeDatabaseGroupRow({
    required this.groupId,
    required this.count,
    required this.onTap,
    super.key,
  });

  final int count;

  final int groupId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getGroup(groupId)));
    if (group == null) {
      return ListTile(title: Text(context.l10n.fallbackGroupUnavailable(groupId: groupId)));
    }
    return _WideRow(
      onTap: onTap,
      icon: EveIcon(
        icon: group.icon,
        acceptGraphic: false,
        size: 22,
        fallbackIcon: const Icon(Icons.list),
      ),
      name: GroupNameText(groupId: groupId),
      trailingText: context.l10n.typeDatabaseCount(count: count),
    );
  }
}

class TypeDatabaseTypeRow extends ConsumerWidget {
  const TypeDatabaseTypeRow({
    required this.typeId,
    required this.categoryId,
    required this.onTap,
    required this.selected,
    super.key,
  });

  const TypeDatabaseTypeRow.heading({required this.categoryId, super.key})
    : typeId = null,
      onTap = null,
      selected = false;

  final int? typeId;
  final int? categoryId;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repoCollectionProvider);
    final id = typeId;
    final type = id == null ? null : repo?.getType(id);
    final ship = id == null ? null : repo?.getShip(id);
    final meta = type == null ? null : repo?.getMetaGroup(type.metaGroupId);
    final l = context.l10n;
    final theme = context.theme;
    final colors = theme.colorScheme;
    final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 3.0);
    return LayoutBuilder(
      builder: (context, bounds) {
        final columns = bounds.maxWidth >= 530 * scale;
        if (id == null && !columns) return const SizedBox.shrink();
        final slots = categoryId == EveConstCategoryId.ship && bounds.maxWidth >= 700 * scale;
        final content = DefaultTextStyle(
          style: (id == null ? theme.textTheme.labelMedium : theme.textTheme.bodyMedium)!.copyWith(
            color: selected ? colors.onSecondaryContainer : colors.onSurfaceVariant,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: columns ? 14 : 8, vertical: 10),
            child: Row(
              children: [
                if (id != null) ...[TypeDatabaseTypeIcon(typeId: id), const SizedBox(width: 12)],
                Expanded(
                  child: id == null
                      ? Text(l.typeDatabaseItem)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DefaultTextStyle(
                              style: theme.textTheme.titleMedium!.copyWith(
                                color: selected ? colors.onSecondaryContainer : colors.onSurface,
                              ),
                              child: TypeNameText(typeId: id),
                            ),
                            TypeDatabaseTypeSubtitle(
                              typeId: id,
                              includeCategory: categoryId == null,
                              includeMarket: categoryId == EveConstCategoryId.ship,
                              includeMeta: !columns,
                            ),
                          ],
                        ),
                ),
                if (slots) ...[
                  for (final (label, value) in [
                    (l.typeDatabaseHigh, ship?.highSlots),
                    (l.typeDatabaseMid, ship?.mediumSlots),
                    (l.typeDatabaseLow, ship?.lowSlots),
                    (l.typeDatabaseRig, ship?.rigSlots),
                  ])
                    SizedBox(
                      width: 44 * scale,
                      child: Text(
                        id == null ? label : value?.toString() ?? "—",
                        semanticsLabel: id == null ? null : "$label ${value ?? "—"}",
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
                if (columns) ...[
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 100 * scale,
                    child: id == null
                        ? Text(l.typeDatabaseMeta)
                        : meta == null
                        ? const Text("—")
                        : LocalizedText(localizationKey: meta.metaGroupName),
                  ),
                  SizedBox(
                    width: 76 * scale,
                    child: Text(id == null ? l.itemDetailTypeId : "$id", textAlign: TextAlign.end),
                  ),
                ],
                const SizedBox(width: 12),
                SizedBox(
                  width: 20,
                  child: id == null
                      ? null
                      : Icon(Icons.chevron_right, size: 20, color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: id == null
              ? Column(children: [content, const Divider(height: 1)])
              : Semantics(
                  button: true,
                  selected: selected,
                  child: Material(
                    color: selected ? colors.secondaryContainer : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(onTap: onTap, child: content),
                  ),
                ),
        );
      },
    );
  }
}

class _WideRow extends StatelessWidget {
  const _WideRow({
    required this.onTap,
    required this.icon,
    required this.name,
    required this.trailingText,
  });

  final VoidCallback onTap;
  final Widget icon;
  final Widget name;
  final String trailingText;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 14),
              Expanded(
                child: DefaultTextStyle(style: theme.textTheme.titleMedium!, child: name),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: Text(
                  trailingText,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.chevron_right, size: 20, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
