import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/dialog/confirm_dialog.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/slide_action.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/fit_io/export_dialog.dart";
import "package:eve_fit_assistant/features/fit_io/share_dialog.dart";
import "package:eve_fit_assistant/features/fit_io/share_operation.dart";
import "package:eve_fit_assistant/features/workspace/activity.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/storage/fit/compatibility.dart";
import "package:eve_fit_assistant/storage/fit/compatibility_notice.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/datetime.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_slidable/flutter_slidable.dart";

/// The fit list is embedded in the front page, so this widget only owns the
/// list content and leaves top-level navigation chrome to its parent.
class FitListPage extends ConsumerWidget {
  const FitListPage({this.bottomPadding = 20, super.key});

  final double bottomPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fits = ref.watch(
      fitRegistryManagerProvider.select(
        (registry) =>
            registry.fits.values.toList()
              ..sort((left, right) => right.lastModified.compareTo(left.lastModified)),
      ),
    );

    return fits.isEmpty
        ? Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 56,
                    color: context.theme.colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.fitListEmptyTitle,
                    style: context.theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.fitListEmptyHint,
                    style: context.theme.textTheme.bodyMedium?.copyWith(
                      color: context.theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: () async => ref.invalidate(fitRegistryManagerProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(top: 8, bottom: bottomPadding),
              itemCount: fits.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) => _FitListTile(metadata: fits[index]),
            ),
          );
  }
}

class _FitListTile extends ConsumerWidget {
  const _FitListTile({required this.metadata});

  final FitMetadata metadata;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeInfo = ref.watch(
      repoCollectionProvider.select((c) => c?.getType(metadata.shipTypeId)),
    );
    final compatibility = ref.watch(fitCheckoutCompatibilityProvider(metadata.fitId));
    final compatibilityNotice = localizeFitCheckoutCompatibility(context.l10n, compatibility);
    final metaGroupIcon = typeInfo == null
        ? null
        : ref.watch(
            repoCollectionProvider.select((c) => c?.getMetaGroup(typeInfo.metaGroupId)?.icon),
          );
    final lastModified = yMMMMdHmsLocalized(
      context,
    ).format(DateTime.fromMillisecondsSinceEpoch(metadata.lastModified).toLocal());

    final (startActions, endActions) = FitTileActions(metadata).build(context, ref);

    return Slidable(
      key: ValueKey(metadata.fitId),
      startActionPane: buildTileActionPane(startActions, alwaysOverflow: true),
      endActionPane: buildTileActionPane(endActions, overflowFirst: true),
      child: TileSecondaryActionRegion(
        actions: [...startActions, ...endActions],
        child: ListTile(
          leading: typeInfo == null
              ? const Icon(Icons.help_outline)
              : EveIcon(icon: typeInfo.icon, overlayIcon: metaGroupIcon),
          title: Text(metadata.name),
          trailing: compatibilityNotice == null
              ? null
              : Tooltip(
                  message: compatibilityNotice.message,
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: context.theme.colorScheme.tertiary,
                  ),
                ),
          subtitle: Row(
            children: [
              Expanded(child: TypeNameText(typeId: metadata.shipTypeId)),
              if (compatibilityNotice != null) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    compatibilityNotice.label,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.textTheme.bodySmall?.copyWith(
                      color: context.theme.colorScheme.tertiary,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 12),
              Text(lastModified),
            ],
          ),
          onTap: () {
            final shipName = typeInfo == null ? null : resolveLocalization(ref, typeInfo.typeName);
            recordWorkspaceOpen(
              context,
              ref.read(workspaceManagerProvider.notifier),
              WorkspaceFitTarget(metadata.fitId),
              title: metadata.name,
              subtitle: shipName,
            );
            unawaited(context.router.push(FitRoute(fitId: metadata.fitId)));
          },
          onLongPress: () => showItemDetailPage(context, typeId: metadata.shipTypeId),
        ),
      ),
    );
  }
}

/// Commands shared by fit collections and the selected hull's related fits.
class FitTileActions {
  const FitTileActions(this.metadata);
  final FitMetadata metadata;

  (List<TileAction>, List<TileAction>) build(BuildContext context, WidgetRef ref) {
    // The platform share action is only offered to signed-in accounts holding
    // the post:create permission (fail-closed while the ACL resolves).
    final canShare = ref.watch(fitShareEligibilityProvider);

    final startActions = <TileAction>[
      TileAction(
        onPressed: (_) => _duplicate(context, ref),
        backgroundColor: Colors.grey.shade200,
        foregroundColor: Colors.black,
        icon: Icons.copy,
        label: context.l10n.copy,
      ),
      TileAction(
        onPressed: (_) => showFitExportDialog(context, fitId: metadata.fitId),
        backgroundColor: context.theme.colorScheme.secondaryContainer,
        foregroundColor: context.theme.colorScheme.onSecondaryContainer,
        icon: Icons.ios_share_outlined,
        label: context.l10n.fitListActionExport,
      ),
      if (canShare)
        TileAction(
          onPressed: (_) => showFitShareDialog(context, fitId: metadata.fitId),
          backgroundColor: context.theme.colorScheme.tertiaryContainer,
          foregroundColor: context.theme.colorScheme.onTertiaryContainer,
          icon: Icons.share_outlined,
          label: context.l10n.fitListActionShare,
        ),
    ];
    final endActions = <TileAction>[
      TileAction(
        onPressed: (_) async {
          // Deletion stays behind a confirmation step so swipe gestures do
          // not remove local fit files by accident.
          final result = await showConfirmDialog(
            context,
            title: context.l10n.fitCreationPageDialogDeleteFitTitle,
            content: Text(
              context.l10n.fitCreationPageDialogDeleteFitContent(fitName: metadata.name),
            ),
          );
          if (!result) return;
          await ref.read(fitManagerProvider.notifier).deleteFit(metadata.fitId);
        },
        backgroundColor: context.theme.colorScheme.error,
        foregroundColor: context.theme.colorScheme.onError,
        icon: Icons.delete_forever,
        label: context.l10n.delete,
        group: "destructive",
      ),
    ];

    return (startActions, endActions);
  }

  Future<void> _duplicate(BuildContext context, WidgetRef ref) async {
    final FitMetadata duplicated;
    try {
      duplicated = await ref
          .read(fitManagerProvider.notifier)
          .duplicateFit(
            metadata.fitId,
            name: context.l10n.fitListDuplicatedFitName(name: metadata.name),
          );
    } on Object catch (errorValue, stackTrace) {
      error("Failed to duplicate fit ${metadata.fitId}", error: errorValue, stackTrace: stackTrace);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.fitListDuplicateError(
                name: metadata.name,
                message: errorValue.toString(),
              ),
            ),
          ),
        );
      }
      return;
    }
    if (!context.mounted) return;
    await context.router.push(FitRoute(fitId: duplicated.fitId));
  }
}
