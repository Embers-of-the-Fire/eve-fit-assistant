import "dart:async";

import "package:efa_compat/io.dart" show Platform;
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/dialog/dialog.dart";
import "package:eve_fit_assistant/components/error/app_error_dialog.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/report/report_api.dart";
import "package:eve_fit_assistant/features/report/report_schema.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:url_launcher/url_launcher.dart";

enum ReportFormKind { bug, feature, agent }

enum ReportField {
  title,
  summary,
  steps,
  expected,
  actual,
  problem,
  proposal,
  impact,
  alternatives,
  extra,
  body,
}

class ReportFieldDefinition {
  const ReportFieldDefinition({
    required this.id,
    required this.label,
    required this.controller,
    this.minLines = 1,
    this.maxLines,
    this.hint,
    this.requiredMessage,
  });

  final String id;
  final String label;
  final TextEditingController controller;
  final int minLines;
  final int? maxLines;
  final String? hint;
  final String? requiredMessage;
}

class ReportFormContent {
  const ReportFormContent({
    required this.kind,
    required this.formKey,
    required this.fields,
    required this.metadata,
  });

  final ReportFormKind kind;
  final GlobalKey<FormState> formKey;
  final Map<ReportField, ReportFieldDefinition> fields;
  final Widget metadata;

  Widget field(ReportField field, {bool markRequired = false}) {
    final definition = fields[field]!;
    final effectiveMaxLines = definition.maxLines ?? definition.minLines;
    return TextFormField(
      key: ValueKey("report-field-${definition.id}"),
      controller: definition.controller,
      minLines: definition.minLines,
      maxLines: effectiveMaxLines == 1 ? 1 : null,
      decoration: InputDecoration(
        labelText: markRequired && definition.requiredMessage != null
            ? "${definition.label} *"
            : definition.label,
        hintText: definition.hint,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final required = definition.requiredMessage;
        if (required != null && (value == null || value.trim().isEmpty)) {
          return required;
        }
        return null;
      },
    );
  }
}

class ReportFeedbackView {
  const ReportFeedbackView({
    required this.tabController,
    required this.bug,
    required this.feature,
    required this.agent,
    required this.submitting,
    required this.dialogAttached,
    required this.onSubmit,
    required this.onDialogDetached,
  });

  final TabController tabController;
  final ReportFormContent bug;
  final ReportFormContent feature;
  final ReportFormContent agent;
  final bool submitting;
  final bool dialogAttached;
  final Future<void> Function() onSubmit;
  final VoidCallback? onDialogDetached;

  ReportFormContent form(ReportFormKind kind) => switch (kind) {
    ReportFormKind.bug => bug,
    ReportFormKind.feature => feature,
    ReportFormKind.agent => agent,
  };

  ReportFormContent get activeForm => form(ReportFormKind.values[tabController.index]);
}

typedef ReportFeedbackBuilder = Widget Function(BuildContext context, ReportFeedbackView view);

/// Owns report input and submission independently of the selected presentation.
class ReportFeedbackForm extends StatefulWidget {
  const ReportFeedbackForm({required this.builder, super.key, this.initialTab = 0, this.dialog});

  final ReportFeedbackBuilder builder;
  final int initialTab;

  /// Pre-attached chat dialog transcript (markdown) for in-dialog AI feedback.
  final String? dialog;

  @override
  State<ReportFeedbackForm> createState() => _ReportFeedbackFormState();
}

class _ReportFeedbackFormState extends State<ReportFeedbackForm> with TickerProviderStateMixin {
  static const _githubIssuesUrl = "https://github.com/Embers-of-the-Fire/eve-fit-assistant/issues";
  static const _tencentFormUrl = "https://docs.qq.com/form/page/DV0JsUURRU054Y3pY";

  late final TabController _tabController;
  late int _activeTab;

  final _bugFormKey = GlobalKey<FormState>();
  final _featureFormKey = GlobalKey<FormState>();
  final _agentFormKey = GlobalKey<FormState>();

  final _bugTitleCtrl = TextEditingController();
  final _bugSummaryCtrl = TextEditingController();
  final _bugStepsCtrl = TextEditingController();
  final _bugExpectedCtrl = TextEditingController();
  final _bugActualCtrl = TextEditingController();

  final _featureTitleCtrl = TextEditingController();
  final _featureProblemCtrl = TextEditingController();
  final _featureProposalCtrl = TextEditingController();
  final _featureImpactCtrl = TextEditingController();
  final _featureAlternativesCtrl = TextEditingController();
  final _featureExtraCtrl = TextEditingController();

  final _agentTitleCtrl = TextEditingController();
  final _agentBodyCtrl = TextEditingController();

  bool _submitting = false;
  bool _includeMetadata = true;
  late bool _dialogAttached;

  late final _api = ReportApi();

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTab)
      ..addListener(_onTabChanged);
    _dialogAttached = widget.dialog != null && widget.dialog!.isNotEmpty;
  }

  void _onTabChanged() {
    if (!mounted || _activeTab == _tabController.index) return;
    setState(() => _activeTab = _tabController.index);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    _bugTitleCtrl.dispose();
    _bugSummaryCtrl.dispose();
    _bugStepsCtrl.dispose();
    _bugExpectedCtrl.dispose();
    _bugActualCtrl.dispose();
    _featureTitleCtrl.dispose();
    _featureProblemCtrl.dispose();
    _featureProposalCtrl.dispose();
    _featureImpactCtrl.dispose();
    _featureAlternativesCtrl.dispose();
    _featureExtraCtrl.dispose();
    _agentTitleCtrl.dispose();
    _agentBodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_submitting,
    child: widget.builder(
      context,
      ReportFeedbackView(
        tabController: _tabController,
        bug: _buildBugContent(),
        feature: _buildFeatureContent(),
        agent: _buildAgentContent(),
        submitting: _submitting,
        dialogAttached: _dialogAttached,
        onSubmit: _submit,
        onDialogDetached: _submitting ? null : () => setState(() => _dialogAttached = false),
      ),
    ),
  );

  ReportFormContent _buildBugContent() => ReportFormContent(
    kind: ReportFormKind.bug,
    formKey: _bugFormKey,
    fields: {
      ReportField.title: _buildField(
        "bug-title",
        context.l10n.reportFieldTitle,
        _bugTitleCtrl,
        hint: context.l10n.reportFieldTitleHint,
        required: context.l10n.reportFieldTitleRequired,
      ),
      ReportField.summary: _buildField(
        "bug-summary",
        context.l10n.reportFieldSummary,
        _bugSummaryCtrl,
        minLines: 2,
        hint: context.l10n.reportFieldSummaryHint,
        required: context.l10n.reportFieldSummaryRequired,
      ),
      ReportField.steps: _buildField(
        "bug-steps",
        context.l10n.reportFieldSteps,
        _bugStepsCtrl,
        minLines: 3,
        hint: context.l10n.reportFieldStepsHint,
        required: context.l10n.reportFieldStepsRequired,
      ),
      ReportField.expected: _buildField(
        "bug-expected",
        context.l10n.reportFieldExpected,
        _bugExpectedCtrl,
        minLines: 3,
        hint: context.l10n.reportFieldExpectedHint,
        required: context.l10n.reportFieldExpectedRequired,
      ),
      ReportField.actual: _buildField(
        "bug-actual",
        context.l10n.reportFieldActual,
        _bugActualCtrl,
        minLines: 3,
        hint: context.l10n.reportFieldActualHint,
        required: context.l10n.reportFieldActualRequired,
      ),
    },
    metadata: _buildMetadataToggle(),
  );

  ReportFormContent _buildFeatureContent() => ReportFormContent(
    kind: ReportFormKind.feature,
    formKey: _featureFormKey,
    fields: {
      ReportField.title: _buildField(
        "feature-title",
        context.l10n.reportFieldTitle,
        _featureTitleCtrl,
        hint: context.l10n.reportFieldTitleHint,
        required: context.l10n.reportFieldTitleRequired,
      ),
      ReportField.problem: _buildField(
        "feature-problem",
        context.l10n.reportFieldProblem,
        _featureProblemCtrl,
        minLines: 3,
        hint: context.l10n.reportFieldProblemHint,
        required: context.l10n.reportFieldProblemRequired,
      ),
      ReportField.proposal: _buildField(
        "feature-proposal",
        context.l10n.reportFieldProposal,
        _featureProposalCtrl,
        minLines: 3,
        hint: context.l10n.reportFieldProposalHint,
        required: context.l10n.reportFieldProposalRequired,
      ),
      ReportField.impact: _buildField(
        "feature-impact",
        context.l10n.reportFieldImpact,
        _featureImpactCtrl,
        minLines: 3,
        hint: context.l10n.reportFieldImpactHint,
        required: context.l10n.reportFieldImpactRequired,
      ),
      ReportField.alternatives: _buildField(
        "feature-alternatives",
        context.l10n.reportFieldAlternatives,
        _featureAlternativesCtrl,
        minLines: 2,
        hint: context.l10n.reportFieldAlternativesHint,
      ),
      ReportField.extra: _buildField(
        "feature-extra",
        context.l10n.reportFieldExtra,
        _featureExtraCtrl,
        minLines: 2,
        hint: context.l10n.reportFieldExtraHint,
      ),
    },
    metadata: _buildMetadataToggle(),
  );

  ReportFormContent _buildAgentContent() => ReportFormContent(
    kind: ReportFormKind.agent,
    formKey: _agentFormKey,
    fields: {
      ReportField.title: _buildField(
        "agent-title",
        context.l10n.reportFieldTitle,
        _agentTitleCtrl,
        hint: context.l10n.reportFieldTitleHint,
        required: context.l10n.reportFieldTitleRequired,
      ),
      ReportField.body: _buildField(
        "agent-body",
        context.l10n.reportFieldBody,
        _agentBodyCtrl,
        minLines: 4,
        hint: context.l10n.reportFieldBodyHint,
        required: context.l10n.reportFieldBodyRequired,
      ),
    },
    metadata: _buildMetadataToggle(),
  );

  ReportFieldDefinition _buildField(
    String id,
    String label,
    TextEditingController ctrl, {
    int minLines = 1,
    int? maxLines,
    String? hint,
    String? required,
  }) => ReportFieldDefinition(
    id: id,
    label: label,
    controller: ctrl,
    minLines: minLines,
    maxLines: maxLines,
    hint: hint,
    requiredMessage: required,
  );

  Widget _buildMetadataToggle() => CheckboxListTile(
    value: _includeMetadata,
    title: Text(context.l10n.reportFieldIncludeMetadata),
    subtitle: Text(context.l10n.reportFieldIncludeMetadataHint),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
    onChanged: _submitting ? null : (v) => setState(() => _includeMetadata = v ?? true),
  );

  ReportPlatform _detectPlatform() => switch (Platform.operatingSystem) {
    "android" => ReportPlatform.android,
    "ios" => ReportPlatform.ios,
    "windows" => ReportPlatform.windows,
    "linux" => ReportPlatform.linux,
    _ => ReportPlatform.other,
  };

  Future<void> _submit() async {
    final tabIndex = _tabController.index;
    final formKey = switch (tabIndex) {
      0 => _bugFormKey,
      1 => _featureFormKey,
      _ => _agentFormKey,
    };
    if (!formKey.currentState!.validate()) return;

    final includeMetadata = _includeMetadata;
    setState(() => _submitting = true);

    try {
      final locale = Localizations.localeOf(context).languageCode;
      final language = locale.startsWith("zh") ? "zh" : "en";

      final IssueResult result;
      if (tabIndex == 0) {
        result = await _api.submitBugReport(
          BugReport(
            title: _bugTitleCtrl.text.trim(),
            summary: _bugSummaryCtrl.text.trim(),
            steps: _bugStepsCtrl.text.trim(),
            expected: _bugExpectedCtrl.text.trim(),
            actual: _bugActualCtrl.text.trim(),
            platform: _detectPlatform(),
          ),
          language,
          includeMetadata: includeMetadata,
        );
      } else if (tabIndex == 1) {
        result = await _api.submitFeatureRequest(
          FeatureRequest(
            title: _featureTitleCtrl.text.trim(),
            problem: _featureProblemCtrl.text.trim(),
            proposal: _featureProposalCtrl.text.trim(),
            impact: _featureImpactCtrl.text.trim(),
            alternatives: _featureAlternativesCtrl.text.trim(),
            extra: _featureExtraCtrl.text.trim(),
          ),
          language,
          includeMetadata: includeMetadata,
        );
      } else {
        result = await _api.submitAgentFeedback(
          AgentFeedback(
            title: _agentTitleCtrl.text.trim(),
            body: _agentBodyCtrl.text.trim(),
            dialog: _dialogAttached ? widget.dialog : null,
          ),
          language,
          includeMetadata: includeMetadata,
        );
      }

      if (!mounted) return;
      _clearForms();
      setState(() => _submitting = false);
      _showSuccessDialog(result);
    } on ReportApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showErrorDialog(e.error);
    } on Object catch (e, stackTrace) {
      error("Report form submission failed", error: e, stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _submitting = false);
      _showErrorDialog(e is ErrorInfo ? e : Errors.unexpected());
    }
  }

  void _clearForms() {
    _bugTitleCtrl.clear();
    _bugSummaryCtrl.clear();
    _bugStepsCtrl.clear();
    _bugExpectedCtrl.clear();
    _bugActualCtrl.clear();
    _featureTitleCtrl.clear();
    _featureProblemCtrl.clear();
    _featureProposalCtrl.clear();
    _featureImpactCtrl.clear();
    _featureAlternativesCtrl.clear();
    _featureExtraCtrl.clear();
    _agentTitleCtrl.clear();
    _agentBodyCtrl.clear();
    setState(() => _includeMetadata = true);
  }

  void _showSuccessDialog(IssueResult result) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AppDialog(
          title: context.l10n.reportSuccessTitle,
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.reportSuccessBody(issueUrl: result.issueUrl)),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(context.l10n.reportViewIssue),
                    onPressed: () => _openUrl(Uri.parse(result.issueUrl)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => ctx.nav.pop(),
              child: Text(context.l10n.reportDialogClose),
            ),
          ],
        ),
      ),
    );
  }

  void _showErrorDialog(ErrorInfo error) {
    unawaited(
      showAppErrorDialog(
        context,
        error: error,
        actions: [
          TextButton(
            onPressed: () {
              context.nav.pop();
              unawaited(_openUrl(Uri.parse(_githubIssuesUrl)));
            },
            child: Text(context.l10n.reportTileGitHub),
          ),
          TextButton(
            onPressed: () {
              context.nav.pop();
              unawaited(_openUrl(Uri.parse(_tencentFormUrl)));
            },
            child: Text(context.l10n.reportTileTencentForm),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(Uri uri) async {
    try {
      final didLaunch = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!didLaunch && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formatInlineError(Errors.reportOpenLinkFailed(), locale: context.locale.languageCode),
            ),
          ),
        );
      }
    } on Object catch (cause, stackTrace) {
      error("Failed to open report link", error: cause, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formatInlineError(Errors.reportOpenLinkFailed(), locale: context.locale.languageCode),
            ),
          ),
        );
      }
    }
  }
}
