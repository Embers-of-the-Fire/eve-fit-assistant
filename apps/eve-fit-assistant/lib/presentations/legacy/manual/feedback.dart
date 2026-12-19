import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

Widget buildLegacyManualFeedback(
  BuildContext context,
  String title,
  String? docId,
  Widget? reportedPage,
  Widget fields,
  Widget submit,
) => Layout(
  title: title,
  child: Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (reportedPage != null) ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 4),
                  child: Text(
                    context.l10n.manualFeedbackReportedPage,
                    style: context.theme.textTheme.labelLarge?.copyWith(
                      color: context.theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Card(child: reportedPage),
              const SizedBox(height: 16),
            ],
            Card(
              child: Padding(padding: const EdgeInsets.all(20), child: fields),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      submit,
    ],
  ),
);
