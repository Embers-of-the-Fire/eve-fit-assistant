import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:eve_fit_assistant/features/manual/repository/manual_feedback_api.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:url_launcher/url_launcher.dart";

List<Widget> manualDocActions(BuildContext context, ManualDocEntry doc, {bool labeled = false}) {
  final localization = doc.resolveLocalization(context.locale.toString());
  final loc = context.l10n;
  Widget action(IconData icon, String tooltip, String label, VoidCallback open) => labeled
      ? Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Tooltip(
            message: tooltip,
            child: OutlinedButton.icon(onPressed: open, icon: Icon(icon), label: Text(label)),
          ),
        )
      : IconButton(icon: Icon(icon), tooltip: tooltip, onPressed: open);

  return [
    action(
      Icons.flag_outlined,
      loc.manualActionReportTooltip,
      loc.manualReportAction,
      () => unawaited(
        context.router.push(
          ManualFeedbackRoute(
            kind: ManualFeedbackKind.report,
            docId: doc.id,
            docTitle: localization?.data.title,
          ),
        ),
      ),
    ),
    action(
      Icons.code,
      loc.manualActionViewSourceTooltip,
      loc.manualSourceAction,
      () => unawaited(_openSource(context, doc.id, localization?.localeCode ?? "en")),
    ),
  ];
}

Future<void> _openSource(BuildContext context, String id, String locale) async {
  const base = "https://github.com/Embers-of-the-Fire/eve-fit-assistant/blob/dev/docs/manual";
  try {
    if (await launchUrl(Uri.parse("$base/$id/$locale.md"), mode: LaunchMode.externalApplication)) {
      return;
    }
  } on Object {
    // Platform launchers can either throw or return false.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          formatInlineError(Errors.reportOpenLinkFailed(), locale: context.locale.languageCode),
        ),
      ),
    );
  }
}
