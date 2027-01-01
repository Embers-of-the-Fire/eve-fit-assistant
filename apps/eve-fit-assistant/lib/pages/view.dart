import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/dialog/announcement_dialog.dart";
import "package:eve_fit_assistant/features/app_update/app_update_gate.dart";
import "package:eve_fit_assistant/features/manual/repository/manual_feedback_api.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/pages/manual/feedback_page.dart";
import "package:eve_fit_assistant/pages/report/page.dart";
import "package:eve_fit_assistant/presentations/legacy/announcements/feed_page.dart";
import "package:eve_fit_assistant/presentations/legacy/create_fit/page.dart";
import "package:eve_fit_assistant/presentations/legacy/item_detail/page.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/browser_page.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/feedback.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/node_page.dart";
import "package:eve_fit_assistant/presentations/legacy/market/page.dart";
import "package:eve_fit_assistant/presentations/legacy/report/page.dart";
import "package:eve_fit_assistant/presentations/legacy/shell.dart";
import "package:eve_fit_assistant/presentations/legacy/type_database/page.dart";
import "package:eve_fit_assistant/presentations/legacy/version/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/announcements/dialog.dart";
import "package:eve_fit_assistant/presentations/multipurpose/announcements/feed_page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/item_detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/manual/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/report/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/shell.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/version/page.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

Widget buildItemDetail(WidgetRef ref, ItemDetailData data, {String? origin}) =>
    switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
      AppPresentation.legacy => LegacyItemDetailPage(data),
      AppPresentation.multipurpose => MultipurposeItemDetailPage(data, origin: origin),
    };

Widget buildAttributeDetail(WidgetRef ref, AttributeDetailData data) =>
    switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
      AppPresentation.legacy => LegacyAttributeDetailPage(data),
      AppPresentation.multipurpose => MultipurposeAttributeDetailPage(data),
    };

/// Each shell owns its navigation state and feature entry points. Keep shared
/// pages mode-neutral; when workflows diverge, compose them in their own shell.
@RoutePage()
class FrontPage extends ConsumerWidget {
  const FrontPage({@QueryParam("tool") this.tool, super.key});

  final String? tool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(appSettingServiceProvider.select((s) => s.presentation));
    return AppReleaseUpdateGate(
      child: switch (presentation) {
        AppPresentation.legacy => const LegacyShell(),
        AppPresentation.multipurpose => MultipurposeShell(tool: tool),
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
class FitCreationPage extends ConsumerWidget {
  const FitCreationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => const LegacyFitCreationPage(),
        AppPresentation.multipurpose => const MultipurposeFitCreationPage(),
      };
}

@RoutePage()
class FitCreationDetailsPage extends ConsumerWidget {
  const FitCreationDetailsPage({@PathParam("shipId") required this.shipId, super.key});

  final int shipId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => const LegacyFitCreationPage(),
        AppPresentation.multipurpose => MultipurposeFitCreationDetailsPage(shipId: shipId),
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

@RoutePage()
class VersionPage extends ConsumerWidget {
  const VersionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => const LegacyVersionPage(),
        AppPresentation.multipurpose => const MultipurposeVersionPage(),
      };
}

@RoutePage()
class ReportFeedbackPage extends ConsumerWidget {
  const ReportFeedbackPage({super.key, this.initialTab = 0, this.dialog});

  final int initialTab;

  /// Pre-attached chat dialog transcript (markdown) for in-dialog AI feedback.
  final String? dialog;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ReportFeedbackForm(
    initialTab: initialTab,
    dialog: dialog,
    builder: switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
      AppPresentation.legacy => buildLegacyReportFeedback,
      AppPresentation.multipurpose => buildMultipurposeReportFeedback,
    },
  );
}

@RoutePage()
class AnnouncementFeedPage extends ConsumerWidget {
  const AnnouncementFeedPage({super.key, this.initialRecordId});

  /// Optional record ID to pre-select when the page first loads.
  final String? initialRecordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => LegacyAnnouncementFeedPage(initialRecordId: initialRecordId),
        AppPresentation.multipurpose => MultipurposeAnnouncementFeedPage(
          initialRecordId: initialRecordId,
        ),
      };
}

@RoutePage()
class ManualBrowserPage extends ConsumerWidget {
  const ManualBrowserPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
        AppPresentation.legacy => const LegacyManualBrowserPage(),
        AppPresentation.multipurpose => const MultipurposeManualPage(),
      };
}

@RoutePage()
class ManualNodePage extends ConsumerWidget {
  const ManualNodePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The wildcard route includes the root marker and the manual prefix.
    final path = context.routeData.route.segments.where((s) => s != "/").skip(1).join("/");
    return switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
      AppPresentation.legacy => LegacyManualNodePage(path: path),
      AppPresentation.multipurpose => MultipurposeManualPage(path: path),
    };
  }
}

@RoutePage()
class ManualFeedbackPage extends ConsumerWidget {
  const ManualFeedbackPage({required this.kind, super.key, this.docId, this.docTitle});

  final ManualFeedbackKind kind;
  final String? docId;
  final String? docTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ManualFeedbackForm(
    kind: kind,
    docId: docId,
    docTitle: docTitle,
    builder: switch (ref.watch(appSettingServiceProvider.select((s) => s.presentation))) {
      AppPresentation.legacy => buildLegacyManualFeedback,
      AppPresentation.multipurpose => buildMultipurposeManualFeedback,
    },
  );
}

Future<void> showStartupAnnouncement(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String? informationText,
  required String? bodyMarkdown,
  required AnnouncementDialogDetailCallback onShowDetail,
  required AnnouncementDialogPersistenceCallback onPersistPreference,
}) async {
  if (ref.read(appSettingServiceProvider).presentation == AppPresentation.legacy) {
    return showAnnouncementDialog(
      context,
      title: title,
      informationText: informationText,
      bodyMarkdown: bodyMarkdown,
      onShowDetail: onShowDetail,
      onPersistPreference: onPersistPreference,
    );
  }
  final result = await showDialog<AnnouncementChoice>(
    context: context,
    builder: (_) => StartupNotice(title: title, body: bodyMarkdown ?? informationText ?? ""),
  );
  if (result == null || !ref.context.mounted) return;
  await onPersistPreference(dontShowAgain: result.dismiss);
  if (result.details && ref.context.mounted) await onShowDetail();
}
