import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/features/app_update/app_update_gate.dart";
import "package:eve_fit_assistant/presentations/legacy/market/page.dart";
import "package:eve_fit_assistant/presentations/legacy/shell.dart";
import "package:eve_fit_assistant/presentations/legacy/type_database/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/shell.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/page.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Each shell owns its navigation state and feature entry points. Keep shared
/// pages mode-neutral; when workflows diverge, compose them in their own shell.
@RoutePage()
class FrontPage extends ConsumerWidget {
  const FrontPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(appSettingServiceProvider.select((s) => s.presentation));
    return AppReleaseUpdateGate(
      child: switch (presentation) {
        AppPresentation.legacy => const LegacyShell(),
        AppPresentation.multipurpose => const MultipurposeShell(),
      },
    );
  }
}

@RoutePage()
class MarketCenterPage extends ConsumerWidget {
  const MarketCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => const LegacyMarketCenterPage(),
        AppPresentation.multipurpose => const MultipurposeMarketCenterPage(),
      };
}

@RoutePage()
class TypeDatabasePage extends ConsumerWidget {
  const TypeDatabasePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => const LegacyTypeDatabasePage(),
        AppPresentation.multipurpose => const MultipurposeTypeDatabasePage(),
      };
}
