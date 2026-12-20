import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/constant/assets.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MarketTypeIcon extends ConsumerWidget {
  const MarketTypeIcon({required this.typeId, super.key, this.size = 40, this.iconSize = 30});

  final int typeId;
  final double size;
  final double iconSize;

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
    return Container(
      decoration: tokens.wide
          ? BoxDecoration(
              color: tokens.icon,
              borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
            )
          : null,
      width: size,
      height: size,
      child: Center(
        child: type == null
            ? Image(image: ImageAssets.unknownIcon, width: iconSize, height: iconSize)
            : EveIcon(
                icon: type.icon,
                overlayIcon: overlay,
                size: iconSize,
                overlaySize: iconSize / 2,
              ),
      ),
    );
  }
}
