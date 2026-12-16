import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/dialog/confirm_dialog.dart";
import "package:eve_fit_assistant/components/dialog/info_dialog.dart";
import "package:eve_fit_assistant/components/error/app_error_dialog.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/components/list/dropdown_list_tile.dart";
import "package:eve_fit_assistant/config/list_tile_anti_scroll.dart";
import "package:eve_fit_assistant/config/loading.dart";
import "package:eve_fit_assistant/config/locale.dart" show Locale;
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/config/storage_root.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/config/workspace_layout.dart";
import "package:eve_fit_assistant/features/app_update/platform/update_platform.dart";
import "package:eve_fit_assistant/features/locale_switch/locale_switch_dialog.dart";
import "package:eve_fit_assistant/features/remote_content/cadence.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/features/remote_content/channel_switch_dialog.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/model_asset.dart" show ShipModelVariant;
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:file_picker/file_picker.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:path/path.dart" as p;
import "package:restart_app/restart_app.dart";

part "anti_scroll.dart";
part "data_channel.dart";
part "font_scale.dart";
part "impact_warning.dart";
part "locale.dart";
part "market_price.dart";
part "select_list.dart";
part "ship_model.dart";
part "storage_root.dart";
part "update_strategy.dart";
part "workspace.dart";

@RoutePage()
class AppSettingsPage extends ConsumerWidget {
  const AppSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Layout(
    title: context.l10n.appSettingsPageTitle,
    child: ConfigListView(
      children: [
        ConfigListTile.title(context.l10n.appSettingsPageSectionGeneral),
        const ConfigListTile.custom(LocaleTile()),
        const ConfigListTile.custom(PresentationTile()),
        const ConfigListTile.custom(FontScaleTile()),
        const ConfigListTile.custom(ListTileAntiScrollTile()),
        ConfigListTile.title(context.l10n.appSettingsPageSectionWorkspace),
        const ConfigListTile.custom(WorkspaceTileStyleTile()),
        const ConfigListTile.custom(WorkspaceColumnModeTile()),
        // The configured storage root is honored on every native platform,
        // but only Windows exposes editing.
        if (storageRootEditable) ...[
          ConfigListTile.title(context.l10n.appSettingsPageSectionStorage),
          const ConfigListTile.custom(StorageRootTile()),
        ],
        ConfigListTile.title(context.l10n.appSettingsPageSectionSelectList),
        const ConfigListTile.custom(ShipCreateListTile()),
        const ConfigListTile.custom(ListReturnBehaviorTile()),
        const ConfigListTile.custom(ShipModelVariantTile()),
        ConfigListTile.title(context.l10n.appSettingsPageSectionCheckout),
        const ConfigListTile.custom(CheckoutImpactWarningTile()),
        ConfigListTile.title(context.l10n.appSettingsPageSectionDataUpdates),
        const ConfigListTile.custom(DataChannelTile()),
        const ConfigListTile.custom(DataCadenceTile()),
        // Market price is disabled at the provider root on web, so its
        // settings do not apply there.
        if (!kIsWeb) ...[
          ConfigListTile.title(context.l10n.appSettingsPageSectionMarket),
          const ConfigListTile.custom(MarketServerFallbackTile()),
        ],
        // App update detection is not served on web, so its settings do not
        // apply there.
        if (!kIsWeb) ...[
          ConfigListTile.title(context.l10n.appSettingsPageSectionUpdate),
          const ConfigListTile.custom(UpdateIgnoreBugfixTile()),
          if (ref.watch(appUpdatePlatformAdapterProvider).supportsSelfUpdate)
            const ConfigListTile.custom(UpdateSilentTile()),
        ],
      ],
    ),
  );
}
