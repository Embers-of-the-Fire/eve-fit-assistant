import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/pages/report/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

Widget buildLegacyReportFeedback(BuildContext context, ReportFeedbackView view) =>
    LegacyReportFeedbackPage(view: view);

class LegacyReportFeedbackPage extends StatelessWidget {
  const LegacyReportFeedbackPage({required this.view, super.key});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) => Layout(
    title: context.l10n.reportPageTitle,
    actions: [
      IconButton(
        icon: const Icon(Icons.open_in_new),
        tooltip: context.l10n.reportExternalChannelsTitle,
        onPressed: view.submitting
            ? null
            : () => unawaited(context.router.push(const ReportExternalLinksRoute())),
      ),
    ],
    bottom: TabBar(
      controller: view.tabController,
      tabs: [
        Tab(text: context.l10n.reportTabBug),
        Tab(text: context.l10n.reportTabFeature),
        Tab(text: context.l10n.reportTabAgent),
      ],
    ),
    child: Column(
      children: [
        Expanded(
          child: TabBarView(
            controller: view.tabController,
            children: [
              _buildForm(context, view.bug, const [
                ReportField.title,
                ReportField.summary,
                ReportField.steps,
                ReportField.expected,
                ReportField.actual,
              ]),
              _buildForm(context, view.feature, const [
                ReportField.title,
                ReportField.problem,
                ReportField.proposal,
                ReportField.impact,
                ReportField.alternatives,
                ReportField.extra,
              ]),
              _buildForm(
                context,
                view.agent,
                const [ReportField.title, ReportField.body],
                attachment: view.dialogAttached
                    ? ListTile(
                        leading: const Icon(Icons.forum_outlined),
                        title: Text(context.l10n.reportAgentDialogAttached),
                        trailing: TextButton(
                          onPressed: view.onDialogDetached,
                          child: Text(context.l10n.reportAgentDialogDetach),
                        ),
                        contentPadding: EdgeInsets.zero,
                      )
                    : null,
              ),
            ],
          ),
        ),
        _SubmitButton(view: view),
      ],
    ),
  );

  Widget _buildForm(
    BuildContext context,
    ReportFormContent content,
    List<ReportField> fields, {
    Widget? attachment,
  }) => Form(
    key: content.formKey,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < fields.length; index++) ...[
                  content.field(fields[index]),
                  const SizedBox(height: 16),
                ],
                if (attachment != null) ...[attachment, const SizedBox(height: 16)],
                content.metadata,
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    ),
  );
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.view});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: view.submitting ? null : view.onSubmit,
          child: view.submitting
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                )
              : Text(context.l10n.reportSubmit),
        ),
      ),
    ),
  );
}
