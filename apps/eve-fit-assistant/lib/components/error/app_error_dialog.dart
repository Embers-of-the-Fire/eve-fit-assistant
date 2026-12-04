import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/dialog/dialog.dart";
import "package:eve_fit_assistant/components/error/error_details.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Shows a dialog presenting a registered error.
///
/// The registry supplies the resolved bilingual title and short text as the
/// primary copy; the ErrorID, tag, declared safe attributes, and manual entry
/// stay in the expandable technical details. Dialog surfaces do not need an
/// inline errno prefix, and raw exceptions, stack traces, or undeclared
/// fields never become primary copy.
///
/// Caller-provided [actions] render before the default dismiss button; give a
/// retry action only when the caller provides a working retry operation.
Future<void> showAppErrorDialog(
  BuildContext context, {
  required ErrorInfo error,
  List<Widget> actions = const [],
}) => showDialog<void>(
  context: context,
  builder: (context) => AppErrorDialog(error: error, actions: actions),
);

/// Dialog counterpart of the full-page `AppErrorView` for blocking surfaces.
class AppErrorDialog extends StatelessWidget {
  const AppErrorDialog({required this.error, this.actions = const [], super.key});

  final ErrorInfo error;

  /// Extra recovery actions rendered before the default dismiss button.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final content = resolveErrorContent(error, locale: context.locale.languageCode);

    return AppDialog(
      title: content.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            appErrorSeverityIcon(content.definition.severity),
            size: 40,
            color: appErrorSeverityColor(content.definition.severity, colorScheme),
          ),
          const SizedBox(height: 16),
          Text(content.short, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          AppErrorDetails(error: error),
        ],
      ),
      actions: [
        ...actions,
        ElevatedButton(onPressed: () => context.nav.pop(), child: Text(context.l10n.ok)),
      ],
    );
  }
}
