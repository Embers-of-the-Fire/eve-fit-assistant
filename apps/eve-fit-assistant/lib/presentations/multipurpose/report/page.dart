import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/pages/report/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/multipurpose/report/form.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

Widget buildMultipurposeReportFeedback(BuildContext context, ReportFeedbackView view) =>
    MultipurposeReportFeedbackPage(view: view);

class MultipurposeReportFeedbackPage extends StatelessWidget {
  const MultipurposeReportFeedbackPage({required this.view, super.key});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Layout(
      title: context.l10n.reportPageTitle,
      actions: [_ExternalChannelsAction(view: view, wide: tokens.wide)],
      bottom: tokens.wide
          ? null
          : TabBar(
              controller: view.tabController,
              tabs: [
                Tab(text: context.l10n.reportTabBug),
                Tab(text: context.l10n.reportTabFeature),
                Tab(text: context.l10n.reportTabAgent),
              ],
            ),
      notificationPredicate: tokens.wide ? defaultScrollNotificationPredicate : Layout.pageScroll,
      child: tokens.wide ? _WideWorkspace(view: view) : _CompactWorkspace(view: view),
    );
  }
}

class _ExternalChannelsAction extends StatelessWidget {
  const _ExternalChannelsAction({required this.view, required this.wide});

  final ReportFeedbackView view;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    void open() => unawaited(context.router.push(const ReportExternalLinksRoute()));
    if (!wide) {
      return IconButton(
        icon: const Icon(Icons.open_in_new),
        tooltip: context.l10n.reportExternalChannelsTitle,
        onPressed: view.submitting ? null : open,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: EfaTokens.of(context).control),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
          ),
        ),
        icon: const Icon(Icons.open_in_new, size: 18),
        label: Text(context.l10n.reportExternalChannelsTitle),
        onPressed: view.submitting ? null : open,
      ),
    );
  }
}

class _CompactWorkspace extends StatelessWidget {
  const _CompactWorkspace({required this.view});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: TabBarView(
          controller: view.tabController,
          children: [
            for (final kind in ReportFormKind.values)
              ListView(
                key: PageStorageKey("report-compact-${kind.name}"),
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                children: [buildMultipurposeReportForm(view, view.form(kind), wide: false)],
              ),
          ],
        ),
      ),
      _SubmitBar(view: view, wide: false),
    ],
  );
}

class _WideWorkspace extends StatelessWidget {
  const _WideWorkspace({required this.view});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width * .05),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 236, child: _ReportTypeRail(view: view)),
              const SizedBox(width: 16),
              Expanded(child: _WideFormPanel(view: view)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Material(
      color: tokens.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: child,
    );
  }
}

class _ReportTypeRail extends StatelessWidget {
  const _ReportTypeRail({required this.view});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l10n.reportTypeLabel.toUpperCase(),
                      style: tokens.groupLabel,
                    ),
                  ),
                ),
                Text(
                  ReportFormKind.values.length.toString().padLeft(2, "0"),
                  style: tokens.support.copyWith(
                    fontFamily: "monospace",
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Column(
                children: [
                  for (final kind in ReportFormKind.values)
                    _ReportTypeButton(
                      key: ValueKey("report-type-${kind.name}"),
                      view: view,
                      kind: kind,
                    ),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tokens.border.withValues(alpha: 0),
                  tokens.border,
                  tokens.border.withValues(alpha: 0),
                ],
              ),
            ),
            child: const SizedBox(height: 1),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.info_outline, size: 17, color: tokens.secondaryText),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.l10n.reportTrackedIssueNote,
                    style: tokens.support.copyWith(fontSize: 12, height: 1.55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTypeButton extends StatelessWidget {
  const _ReportTypeButton({required this.view, required this.kind, super.key});

  final ReportFeedbackView view;
  final ReportFormKind kind;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final selected = view.activeForm.kind == kind;
    final foreground = selected ? tokens.accent : tokens.primaryText;
    final (icon, label, description) = switch (kind) {
      ReportFormKind.bug => (
        Icons.bug_report_outlined,
        context.l10n.reportTabBug,
        context.l10n.reportTypeBugDescription,
      ),
      ReportFormKind.feature => (
        Icons.lightbulb_outline,
        context.l10n.reportTabFeature,
        context.l10n.reportTypeFeatureDescription,
      ),
      ReportFormKind.agent => (
        Icons.auto_awesome_outlined,
        context.l10n.reportTabAgent,
        context.l10n.reportTypeAgentDescription,
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Semantics(
        button: true,
        selected: selected,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? tokens.selected : null,
            border: Border.all(color: selected ? tokens.control : Colors.transparent),
            borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
          ),
          child: InkWell(
            onTap: view.submitting ? null : () => view.tabController.animateTo(kind.index),
            hoverColor: tokens.hover,
            borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      color: tokens.icon,
                      borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected ? tokens.accent : tokens.navigationText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 1),
                        Text(label, style: tokens.rowTitle.copyWith(color: foreground)),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: tokens.support.copyWith(fontSize: 12, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WideFormPanel extends StatelessWidget {
  const _WideFormPanel({required this.view});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) {
    final content = view.activeForm;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FormHeader(view: view),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey("report-wide-scroll-${content.kind.name}"),
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
              child: buildMultipurposeReportForm(view, content, wide: true),
            ),
          ),
          _SubmitBar(view: view, wide: true),
        ],
      ),
    );
  }
}

class _FormHeader extends StatelessWidget {
  const _FormHeader({required this.view});

  final ReportFeedbackView view;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final content = view.activeForm;
    final (label, title) = switch (content.kind) {
      ReportFormKind.bug => (context.l10n.reportTabBug, context.l10n.reportDetailsBugTitle),
      ReportFormKind.feature => (
        context.l10n.reportTabFeature,
        context.l10n.reportDetailsFeatureTitle,
      ),
      ReportFormKind.agent => (context.l10n.reportTabAgent, context.l10n.reportDetailsAgentTitle),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 10,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${(content.kind.index + 1).toString().padLeft(2, "0")} / ${label.toUpperCase()}",
                style: tokens.groupLabel,
              ),
              const SizedBox(height: 3),
              Text(title, style: tokens.sectionTitle),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: tokens.border),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: tokens.secondaryText, shape: BoxShape.circle),
                  child: const SizedBox(width: 5, height: 5),
                ),
                const SizedBox(width: 6),
                Text(
                  context.l10n.reportPublicIssue.toUpperCase(),
                  style: tokens.groupLabel.copyWith(color: tokens.secondaryText, fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar({required this.view, required this.wide});

  final ReportFeedbackView view;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final note = Row(
      mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center,
      children: [
        Icon(Icons.public, size: 16, color: tokens.secondaryText),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            context.l10n.reportCreatesPublicIssue,
            style: tokens.support.copyWith(fontSize: wide ? 12 : 11),
            textAlign: wide ? TextAlign.start : TextAlign.center,
          ),
        ),
      ],
    );
    final button = _SubmitButton(view: view, wide: wide);
    return Container(
      padding: EdgeInsets.fromLTRB(wide ? 22 : 16, wide ? 14 : 12, wide ? 22 : 16, 12),
      decoration: BoxDecoration(
        color: tokens.navigation,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: wide
            ? Row(
                children: [
                  Expanded(child: note),
                  const SizedBox(width: 20),
                  Flexible(child: button),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [note, const SizedBox(height: 8), button],
              ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.view, required this.wide});

  final ReportFeedbackView view;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final label = switch (view.activeForm.kind) {
      ReportFormKind.bug => loc.reportSubmitBug,
      ReportFormKind.feature => loc.reportSubmitFeature,
      ReportFormKind.agent => loc.reportSubmitAgent,
    };
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: Size(0, wide ? 42 : 48),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
        shape: wide
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(EfaTokens.controlRadius))
            : null,
      ),
      onPressed: view.submitting ? null : view.onSubmit,
      icon: view.submitting
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.theme.colorScheme.onPrimary,
              ),
            )
          : const Icon(Icons.send_outlined, size: 17),
      label: Text(view.submitting ? loc.reportSubmitting : label),
    );
  }
}
