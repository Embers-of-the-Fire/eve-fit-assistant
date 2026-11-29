import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Shared full-page/panel presentation for a registered application error.
///
/// Feature code supplies recovery actions; the registry supplies content and
/// identity. Inline forms may use [resolveErrorContent] directly when a panel
/// would be too heavy.
class AppErrorView extends StatefulWidget {
  const AppErrorView({required this.error, this.actions = const [], super.key});

  final ErrorInfo error;
  final List<Widget> actions;

  @override
  State<AppErrorView> createState() => _AppErrorViewState();
}

class _AppErrorViewState extends State<AppErrorView> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final content = resolveErrorContent(widget.error, locale: context.locale.languageCode);
    final visibleAttributes = [
      for (final attribute in content.definition.attributes)
        if (!content.isFallback && widget.error.attributes.containsKey(attribute.name))
          MapEntry(attribute.name, widget.error.attributes[attribute.name]),
    ];
    final icon = switch (content.definition.severity) {
      ErrorSeverity.info => Icons.info_outline,
      ErrorSeverity.warning => Icons.warning_amber_outlined,
      ErrorSeverity.error => Icons.error_outline,
    };

    return Center(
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
                  Icon(icon, size: 40, color: colorScheme.error),
                  const SizedBox(height: 16),
                  Text(content.title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(content.short, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() => _showDetails = !_showDetails),
                    icon: Icon(_showDetails ? Icons.expand_less : Icons.expand_more),
                    label: Text(
                      _showDetails
                          ? context.l10n.errorHideDetailsAction
                          : context.l10n.errorDetailsAction,
                    ),
                  ),
                  if (_showDetails) ...[
                    SelectionArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "ErrorID ${widget.error.id} · ${widget.error.tag}",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          for (final entry in visibleAttributes)
                            Text(
                              "${entry.key}=${entry.value}",
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          Text(
                            "${context.l10n.errorManualEntry}: ${content.manualId}",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (widget.actions.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: widget.actions,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
