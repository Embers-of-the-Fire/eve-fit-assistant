import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/storage/repo/generation_nav.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Recovery for the channel/server browser's asynchronous provider failures.
class WelcomeNavigationError extends StatelessWidget {
  const WelcomeNavigationError({required this.failure, required this.onRetry, super.key});

  final Object failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final navigation = failure is GenerationNavError ? failure as GenerationNavError : null;
    return AppErrorView(
      error: navigation?.error ?? Errors.unexpected(),
      actions: [
        if (navigation?.retryable ?? true)
          FilledButton(onPressed: onRetry, child: Text(context.l10n.fitPageRetryAction)),
      ],
    );
  }
}
