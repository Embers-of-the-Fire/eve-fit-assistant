import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/pages/report/page.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

Widget buildMultipurposeReportForm(
  ReportFeedbackView view,
  ReportFormContent content, {
  required bool wide,
}) => Form(
  key: content.formKey,
  child: _FormSections(
    wide: wide,
    sections: switch (content.kind) {
      ReportFormKind.bug => _bugSections(content, wide: wide),
      ReportFormKind.feature => _featureSections(content),
      ReportFormKind.agent => _agentSections(view, content, wide: wide),
    },
  ),
);

List<_FormSectionData> _bugSections(ReportFormContent content, {required bool wide}) => [
  _FormSectionData(
    title: (context) => context.l10n.reportSectionIssueSummary,
    support: (context) => context.l10n.reportIssueSummaryHint,
    child: _stack([_field(content, ReportField.title), _field(content, ReportField.summary)]),
  ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionReproduction,
    support: (context) => context.l10n.reportReproductionHint,
    child: _field(content, ReportField.steps),
  ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionBehaviorComparison,
    support: (context) => context.l10n.reportBehaviorComparisonHint,
    child: _BehaviorFields(
      expected: _field(content, ReportField.expected),
      actual: _field(content, ReportField.actual),
      wide: wide,
    ),
  ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionDiagnostics,
    child: content.metadata,
  ),
];

List<_FormSectionData> _featureSections(ReportFormContent content) => [
  _FormSectionData(
    title: (context) => context.l10n.reportSectionRequestOverview,
    support: (context) => context.l10n.reportRequestOverviewHint,
    child: _stack([_field(content, ReportField.title), _field(content, ReportField.problem)]),
  ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionProposalImpact,
    support: (context) => context.l10n.reportProposalImpactHint,
    child: _stack([_field(content, ReportField.proposal), _field(content, ReportField.impact)]),
  ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionAdditionalContext,
    support: (context) => context.l10n.reportAdditionalContextHint,
    child: _stack([_field(content, ReportField.alternatives), _field(content, ReportField.extra)]),
  ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionDiagnostics,
    child: content.metadata,
  ),
];

List<_FormSectionData> _agentSections(
  ReportFeedbackView view,
  ReportFormContent content, {
  required bool wide,
}) => [
  _FormSectionData(
    title: (context) => context.l10n.reportSectionAssistantFeedback,
    support: (context) => context.l10n.reportAssistantFeedbackHint,
    child: _stack([_field(content, ReportField.title), _field(content, ReportField.body)]),
  ),
  if (view.dialogAttached)
    _FormSectionData(
      title: (context) => context.l10n.reportSectionConversationContext,
      support: (context) => context.l10n.reportConversationContextHint,
      child: _ConversationAttachment(view: view, wide: wide),
    ),
  _FormSectionData(
    title: (context) => context.l10n.reportSectionDiagnostics,
    child: content.metadata,
  ),
];

Widget _field(ReportFormContent content, ReportField field) =>
    content.field(field, markRequired: true);

Widget _stack(List<Widget> fields) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (var index = 0; index < fields.length; index++) ...[
      if (index > 0) const SizedBox(height: 18),
      fields[index],
    ],
  ],
);

class _FormSectionData {
  const _FormSectionData({required this.title, required this.child, this.support});

  final String Function(BuildContext context) title;
  final String Function(BuildContext context)? support;
  final Widget child;
}

class _FormSections extends StatelessWidget {
  const _FormSections({required this.sections, required this.wide});

  final List<_FormSectionData> sections;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < sections.length; index++) ...[
          if (index > 0)
            if (wide)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [tokens.border, tokens.border.withValues(alpha: 0)],
                    ),
                  ),
                  child: const SizedBox(height: 1, width: double.infinity),
                ),
              )
            else
              const SizedBox(height: 30),
          _FormSection(data: sections[index], wide: wide),
        ],
      ],
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.data, required this.wide});

  final _FormSectionData data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final support = data.support?.call(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wide ? data.title(context).toUpperCase() : data.title(context),
          style: wide
              ? tokens.groupLabel
              : context.theme.textTheme.labelLarge?.copyWith(color: tokens.primaryText),
        ),
        if (support != null) ...[
          const SizedBox(height: 6),
          Text(
            support,
            style: wide
                ? tokens.support
                : context.theme.textTheme.bodySmall?.copyWith(
                    color: tokens.secondaryText,
                    height: 1.5,
                  ),
          ),
        ],
        SizedBox(height: support == null ? 16 : 18),
        data.child,
      ],
    );
  }
}

class _BehaviorFields extends StatelessWidget {
  const _BehaviorFields({required this.expected, required this.actual, required this.wide});

  final Widget expected;
  final Widget actual;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    if (!wide) return _stack([expected, actual]);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) return _stack([expected, actual]);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: expected),
            const SizedBox(width: 16),
            Expanded(child: actual),
          ],
        );
      },
    );
  }
}

class _ConversationAttachment extends StatelessWidget {
  const _ConversationAttachment({required this.view, required this.wide});

  final ReportFeedbackView view;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    if (!wide) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.forum_outlined),
        title: Text(context.l10n.reportAgentDialogAttached),
        subtitle: Text(context.l10n.reportAgentDialogFormat),
        trailing: TextButton(
          onPressed: view.onDialogDetached,
          child: Text(context.l10n.reportAgentDialogDetach),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.navigation,
        border: Border.all(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.forum_outlined, size: 20, color: tokens.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.reportAgentDialogAttached, style: tokens.rowTitle),
                const SizedBox(height: 2),
                Text(context.l10n.reportAgentDialogFormat, style: tokens.support),
              ],
            ),
          ),
          TextButton(
            onPressed: view.onDialogDetached,
            child: Text(context.l10n.reportAgentDialogDetach),
          ),
        ],
      ),
    );
  }
}
