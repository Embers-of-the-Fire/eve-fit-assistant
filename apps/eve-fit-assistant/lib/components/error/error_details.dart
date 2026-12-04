import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/constant/colors.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Icon paired with a registered error's severity.
IconData appErrorSeverityIcon(ErrorSeverity severity) => switch (severity) {
  ErrorSeverity.info => Icons.info_outline,
  ErrorSeverity.warning => Icons.warning_amber_outlined,
  ErrorSeverity.error => Icons.error_outline,
};

/// Semantic color paired with a registered error's severity.
Color appErrorSeverityColor(ErrorSeverity severity, ColorScheme colorScheme) => switch (severity) {
  ErrorSeverity.info => colorScheme.primary,
  ErrorSeverity.warning => colorSkillAlphaLimited,
  ErrorSeverity.error => colorScheme.error,
};

/// Expandable technical-details section for a registered error.
///
/// Details expose the numeric ErrorID, tag, declared safe attributes, and the
/// central manual entry; raw exceptions, stack traces, and undeclared
/// attributes stay in logs. Shared by `AppErrorView` and `AppErrorDialog` so
/// every registered-error surface presents the same identity block.
class AppErrorDetails extends StatefulWidget {
  const AppErrorDetails({required this.error, super.key});

  final ErrorInfo error;

  @override
  State<AppErrorDetails> createState() => _AppErrorDetailsState();
}

class _AppErrorDetailsState extends State<AppErrorDetails> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final content = resolveErrorContent(widget.error, locale: context.locale.languageCode);
    final visibleAttributes = [
      for (final attribute in content.definition.attributes)
        if (!content.isFallback && widget.error.attributes.containsKey(attribute.name))
          MapEntry(attribute.name, widget.error.attributes[attribute.name]),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _showDetails = !_showDetails),
          icon: Icon(_showDetails ? Icons.expand_less : Icons.expand_more),
          label: Text(
            _showDetails ? context.l10n.errorHideDetailsAction : context.l10n.errorDetailsAction,
          ),
        ),
        if (_showDetails)
          SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "ErrorID ${widget.error.id} · ${widget.error.tag}",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                for (final entry in visibleAttributes)
                  Text("${entry.key}=${entry.value}", style: Theme.of(context).textTheme.bodySmall),
                Text(
                  "${context.l10n.errorManualEntry}: ${content.manualId}",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
