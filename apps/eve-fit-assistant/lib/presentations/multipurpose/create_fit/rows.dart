import "dart:async";

import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/localized_text.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/rows.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class ShipCreationCategoryRow extends ConsumerWidget {
  const ShipCreationCategoryRow({required this.categoryId, required this.onTap, super.key});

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
    return _ShipCreationWideRow(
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

class ShipCreationGroupRow extends ConsumerWidget {
  const ShipCreationGroupRow({required this.groupId, required this.onTap, super.key});

  final int groupId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getGroup(groupId)));
    if (group == null) {
      return ListTile(title: Text(context.l10n.fallbackGroupUnavailable(groupId: groupId)));
    }
    return _ShipCreationWideRow(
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

class ShipCreationMarketGroupRow extends ConsumerWidget {
  const ShipCreationMarketGroupRow({required this.marketGroupId, required this.onTap, super.key});

  final int marketGroupId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getMarketGroup(marketGroupId)));
    if (group == null) {
      return ListTile(
        title: Text(context.l10n.fallbackMarketGroupUnavailable(marketGroupId: marketGroupId)),
      );
    }
    return _ShipCreationWideRow(
      onTap: onTap,
      icon: EveIcon(
        icon: group.icon,
        acceptGraphic: false,
        size: 22,
        fallbackIcon: const Icon(Icons.list),
      ),
      name: MarketGroupNameText(marketGroupId: marketGroupId),
    );
  }
}

class ShipCreationTypeRow extends ConsumerWidget {
  const ShipCreationTypeRow({required this.typeId, required this.onTap, super.key});

  final int typeId;
  final VoidCallback onTap;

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
        onTap: onTap,
        onLongPress: () => unawaited(showItemDetailPage(context, typeId: typeId)),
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

class _ShipCreationWideRow extends StatelessWidget {
  const _ShipCreationWideRow({
    required this.onTap,
    required this.icon,
    required this.name,
    this.trailingText,
  });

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
