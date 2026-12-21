import "dart:async";

import "package:eve_fit_assistant/components/efa_tokens.dart";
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
    final tokens = EfaTokens.of(context);
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    final overlay = ref.watch(
      repoCollectionProvider.select((c) {
        final info = c?.getType(typeId);
        return info == null ? null : c?.getMetaGroup(info.metaGroupId)?.icon;
      }),
    );
    final icon = type == null
        ? const Image(image: ImageAssets.unknownIcon, width: 30, height: 30)
        : EveIcon(icon: type.icon, overlayIcon: overlay, size: 30, overlaySize: 15);
    if (!well) return SizedBox(width: 40, height: 40, child: Center(child: icon));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.icon,
        borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
      ),
      child: SizedBox(
        width: tokens.iconWell,
        height: tokens.iconWell,
        child: Center(child: icon),
      ),
    );
  }
}

class TypeDatabaseTypeSubtitle extends ConsumerWidget {
  const TypeDatabaseTypeSubtitle({
    required this.typeId,
    this.includeCategory = false,
    this.includeMeta = false,
    super.key,
  });

  final int typeId;
  final bool includeCategory;
  final bool includeMeta;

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
  const TypeDatabaseCategoryRow({required this.categoryId, required this.onTap, super.key});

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
    );
  }
}

class TypeDatabaseGroupRow extends ConsumerWidget {
  const TypeDatabaseGroupRow({required this.groupId, required this.onTap, super.key});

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
      trailingText: "[$groupId]",
    );
  }
}

class TypeDatabaseTypeRow extends ConsumerWidget {
  const TypeDatabaseTypeRow({required this.typeId, super.key});

  final int typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final type = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));
    if (type == null) {
      return ListTile(title: Text(context.l10n.fallbackTypeUnavailable(typeId: typeId)));
    }
    final meta = ref.watch(repoCollectionProvider.select((c) => c?.getMetaGroup(type.metaGroupId)));
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: InkWell(
        onTap: () => unawaited(showItemDetailPage(context, typeId: typeId)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              TypeDatabaseTypeIcon(typeId: typeId),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DefaultTextStyle(
                      style: tokens.rowTitle,
                      child: TypeNameText(typeId: typeId),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: DefaultTextStyle(
                        style: tokens.support,
                        child: TypeDatabaseTypeSubtitle(typeId: typeId, includeCategory: true),
                      ),
                    ),
                  ],
                ),
              ),
              if (meta != null) ...[
                const SizedBox(width: 16),
                Flexible(
                  child: DefaultTextStyle(
                    style: tokens.support,
                    child: LocalizedText(localizationKey: meta.metaGroupName),
                  ),
                ),
              ],
              const SizedBox(width: 16),
              Icon(Icons.chevron_right, size: 20, color: tokens.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideRow extends StatelessWidget {
  const _WideRow({required this.onTap, required this.icon, required this.name, this.trailingText});

  final VoidCallback onTap;
  final Widget icon;
  final Widget name;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.icon,
                  borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                ),
                child: SizedBox(
                  width: tokens.iconWell,
                  height: tokens.iconWell,
                  child: Center(child: icon),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: DefaultTextStyle(style: tokens.rowTitle, child: name),
              ),
              if (trailingText case final text?) ...[
                const SizedBox(width: 16),
                Text(text, style: tokens.support),
              ],
              const SizedBox(width: 16),
              Icon(Icons.chevron_right, size: 20, color: tokens.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}
