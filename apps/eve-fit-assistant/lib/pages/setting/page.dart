import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/constant/links.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class SettingPage extends ConsumerWidget {
  const SettingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ConfigListView(
    allowColumns: true,
    children: [
      ConfigListTile.title(context.l10n.appSettingsPageSectionGeneral),
      ConfigListTile.item(
        icon: const Icon(Icons.person_outline),
        title: context.l10n.settingTileAccountTitle,
        onTap: () => unawaited(context.router.push(const AccountRoute())),
      ),
      ConfigListTile.item(
        icon: const Icon(Icons.settings),
        title: context.l10n.settingTileAppSettingsTitle,
        onTap: () => unawaited(context.router.push(const AppSettingsRoute())),
      ),
      ConfigListTile.item(
        icon: const Icon(Icons.storage_outlined),
        title: context.l10n.settingTileDataStorageTitle,
        onTap: () => unawaited(context.router.push(const StorageManagement())),
      ),
      ConfigListTile.title(context.l10n.settingsAboutGroup),
      ConfigListTile.item(
        icon: const Icon(Icons.info_outline),
        title: context.l10n.settingTileVersionTitle,
        count: kIsWeb ? 0 : ref.watch(unreadAnnouncementCountProvider),
        onTap: () => unawaited(context.router.push(const VersionRoute())),
      ),
      ConfigListTile.item(
        icon: const Icon(Icons.feedback_outlined),
        title: context.l10n.workspaceTabReportTitle,
        onTap: () => unawaited(context.router.push(ReportFeedbackRoute())),
      ),
      ConfigListTile.item(
        icon: const Icon(Icons.volunteer_activism_outlined),
        title: context.l10n.sponsorshipTileTitle,
        onTap: () => unawaited(openSponsorshipPage(context)),
      ),
    ],
  );
}
