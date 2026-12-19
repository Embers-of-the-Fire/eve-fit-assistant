import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/localized_text.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/fp.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class GroupListTile extends ConsumerWidget {
  const GroupListTile({
    required this.groupId,
    super.key,
    this.trailing,
    this.leading,
    this.fallbackLeading,
    this.onTap,
  });

  final int groupId;
  final Widget? trailing;
  final Widget? leading;
  final Widget? fallbackLeading;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupInfo = ref.watch(repoCollectionProvider.select((c) => c?.getGroup(groupId)));

    if (groupInfo == null) {
      return ListTile(title: Text(context.l10n.fallbackGroupUnavailable(groupId: groupId)));
    }

    return ListTile(
      leading: leading.orElse(
        () => EveIcon(icon: groupInfo.icon, acceptGraphic: false, fallbackIcon: fallbackLeading),
      ),
      title: LocalizedText(localizationKey: groupInfo.groupName, formatter: (t) => "$t[$groupId]"),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class GroupNameText extends ConsumerWidget {
  const GroupNameText({required this.groupId, super.key});

  final int groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupNameId = ref.watch(
      repoCollectionProvider.select((c) => c?.getGroup(groupId)?.groupName),
    );
    if (groupNameId == null) {
      return Text(context.l10n.fallbackGroupUnavailable(groupId: groupId));
    }
    return LocalizedText(localizationKey: groupNameId);
  }
}

class CategoryListTile extends ConsumerWidget {
  const CategoryListTile({
    required this.categoryId,
    super.key,
    this.trailing,
    this.leading,
    this.fallbackLeading,
    this.onTap,
  });

  final int categoryId;
  final Widget? trailing;
  final Widget? leading;
  final Widget? fallbackLeading;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryInfo = ref.watch(
      repoCollectionProvider.select((c) => c?.getCategory(categoryId)),
    );

    if (categoryInfo == null) {
      return ListTile(
        title: Text(context.l10n.fallbackCategoryUnavailable(categoryId: categoryId)),
      );
    }

    return ListTile(
      leading: leading.orElse(
        () => EveIcon(icon: categoryInfo.icon, acceptGraphic: false, fallbackIcon: fallbackLeading),
      ),
      title: LocalizedText(localizationKey: categoryInfo.categoryName),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class CategoryNameText extends ConsumerWidget {
  const CategoryNameText({required this.categoryId, super.key, this.overflow});

  final int categoryId;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryNameId = ref.watch(
      repoCollectionProvider.select((c) => c?.getCategory(categoryId)?.categoryName),
    );
    if (categoryNameId == null) {
      return Text(context.l10n.fallbackCategoryUnavailable(categoryId: categoryId));
    }
    return LocalizedText(
      localizationKey: categoryNameId,
      overflow: overflow,
      maxLines: overflow == null ? null : 1,
    );
  }
}

class MarketGroupListTile extends ConsumerWidget {
  const MarketGroupListTile({
    required this.marketGroupId,
    super.key,
    this.trailing,
    this.leading,
    this.fallbackLeading,
    this.onTap,
  });

  final int marketGroupId;
  final Widget? trailing;
  final Widget? leading;
  final Widget? fallbackLeading;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marketGroupInfo = ref.watch(
      repoCollectionProvider.select((c) => c?.getMarketGroup(marketGroupId)),
    );

    if (marketGroupInfo == null) {
      return ListTile(
        title: Text(context.l10n.fallbackMarketGroupUnavailable(marketGroupId: marketGroupId)),
      );
    }

    return ListTile(
      leading: leading.orElse(
        () => EveIcon(
          icon: marketGroupInfo.icon,
          acceptGraphic: false,
          fallbackIcon: fallbackLeading,
        ),
      ),
      title: LocalizedText(localizationKey: marketGroupInfo.marketGroupName),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class MarketGroupNameText extends ConsumerWidget {
  const MarketGroupNameText({required this.marketGroupId, super.key});

  final int marketGroupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marketGroupNameId = ref.watch(
      repoCollectionProvider.select((c) => c?.getMarketGroup(marketGroupId)?.marketGroupName),
    );
    if (marketGroupNameId == null) {
      return Text(context.l10n.fallbackMarketGroupUnavailable(marketGroupId: marketGroupId));
    }
    return LocalizedText(localizationKey: marketGroupNameId);
  }
}

class TypeListTile extends ConsumerWidget {
  const TypeListTile({
    required this.typeId,
    this.subtitle,
    super.key,
    this.trailing,
    this.leading,
    this.fallbackLeading,
    this.onTap,
    this.onLongPress,
  });

  final int typeId;
  final Widget? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final Widget? fallbackLeading;
  final void Function()? onTap;
  final void Function()? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeInfo = ref.watch(repoCollectionProvider.select((c) => c?.getType(typeId)));

    if (typeInfo == null) {
      return ListTile(title: Text(context.l10n.fallbackTypeUnavailable(typeId: typeId)));
    }
    final metaGroupIcon = ref.watch(
      repoCollectionProvider.select((c) => c?.getMetaGroup(typeInfo.metaGroupId)?.icon),
    );

    return ListTile(
      leading: leading.orElse(
        () =>
            EveIcon(icon: typeInfo.icon, overlayIcon: metaGroupIcon, fallbackIcon: fallbackLeading),
      ),
      title: LocalizedText(localizationKey: typeInfo.typeName),
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

class TypeNameText extends ConsumerWidget {
  const TypeNameText({required this.typeId, super.key, this.textAlign});

  final int typeId;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeNameId = ref.watch(
      repoCollectionProvider.select((c) => c?.getType(typeId)?.typeName),
    );
    if (typeNameId == null) {
      return Text(context.l10n.fallbackTypeUnavailable(typeId: typeId), textAlign: textAlign);
    }
    return LocalizedText(localizationKey: typeNameId, textAlign: textAlign);
  }
}
