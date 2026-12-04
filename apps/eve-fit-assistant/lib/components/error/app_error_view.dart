import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/error_details.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Shared full-page/panel presentation for a registered application error.
///
/// Feature code supplies recovery actions; the registry supplies content and
/// identity. Inline forms must use [formatInlineError] when a panel would be
/// too heavy.
class AppErrorView extends StatelessWidget {
  const AppErrorView({required this.error, this.actions = const [], super.key});

  final ErrorInfo error;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final content = resolveErrorContent(error, locale: context.locale.languageCode);

    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Material(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      appErrorSeverityIcon(content.definition.severity),
                      size: 40,
                      color: appErrorSeverityColor(content.definition.severity, colorScheme),
                    ),
                    const SizedBox(height: 16),
                    Text(content.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(content.short, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    AppErrorDetails(error: error),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: actions,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
