import "dart:async";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/features/app_update/app_update_gate.dart";
import "package:eve_fit_assistant/features/app_update/check_updates.dart";
import "package:eve_fit_assistant/features/app_update/errors.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart" show appReleaseCheckStatusProvider;
import "package:eve_fit_assistant/storage/repo/release_sync.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// A tile on the version page that reports the app update status and lets the
/// user trigger a fresh check against the remote release index.
///
/// Shows one of three primary states:
/// - a newer release is available (tap to open the update dialog),
/// - the app is already on the latest release,
/// - the installed version is newer than the latest remote release, or the
///   latest release carries a lower build number after a track switch
///   (informational only — it cannot be installed).
class AppUpdateCheckTile extends ConsumerStatefulWidget {
  const AppUpdateCheckTile({super.key});

  @override
  ConsumerState<AppUpdateCheckTile> createState() => _AppUpdateCheckTileState();
}

class _AppUpdateCheckTileState extends ConsumerState<AppUpdateCheckTile> {
  bool _checking = false;
  ErrorInfo? _checkError;

  Future<void> _check() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _checkError = null;
    });
    final failure = await checkAppReleaseUpdates(ref);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checkError = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(appReleaseCheckStatusProvider);
    final status = statusAsync.value;
    final busy = _checking || statusAsync.isLoading;
    final failure =
        _checkError ?? (statusAsync.hasError ? appUpdateCheckError(statusAsync.error!) : null);
    final hasError = failure != null;

    if (!hasError && status is ReleaseCheckUpdateAvailable) {
      return _UpdateAvailableCard(
        status: status,
        onTap: () async {
          await showDialog<void>(
            context: context,
            builder: (context) => AppReleaseUpdateDialog(release: status.release),
          );
        },
      );
    }

    final theme = context.theme;
    final l10n = context.l10n;
    final isWarning = status is ReleaseCheckAheadOfRemote || status is ReleaseCheckDowngradeGuarded;

    final subtitle = switch (status) {
      _ when busy => l10n.versionPageCheckUpdateChecking,
      _ when failure != null => formatInlineError(failure, locale: context.locale.languageCode),
      ReleaseCheckUpToDate() => l10n.versionPageCheckUpdateUpToDate,
      ReleaseCheckAheadOfRemote(:final remoteVersion) => l10n.versionPageCheckUpdateAhead(
        version: remoteVersion,
      ),
      ReleaseCheckDowngradeGuarded(:final release) => l10n.versionPageCheckUpdateDowngradeGuarded(
        version: release.version,
      ),
      _ => l10n.versionPageCheckUpdateUnavailable,
    };

    final trailing = busy
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
          )
        : hasError
        ? Text(
            l10n.versionPageCheckUpdateActionRetry,
            style: TextStyle(color: theme.colorScheme.error),
          )
        : Text(
            l10n.versionPageCheckUpdateActionCheck,
            style: TextStyle(color: theme.colorScheme.primary),
          );

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: busy ? null : () => unawaited(_check()),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                isWarning ? Icons.warning_amber_outlined : Icons.update,
                color: isWarning ? theme.colorScheme.error : theme.colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.versionPageCheckUpdateTitle,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isWarning || hasError
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateAvailableCard extends StatelessWidget {
  const _UpdateAvailableCard({required this.status, required this.onTap});

  final ReleaseCheckUpdateAvailable status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Card.filled(
      color: theme.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.system_update_alt, color: theme.colorScheme.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.versionPageUpdateAvailable(version: status.release.version),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.versionPageUpdateManualDownloadHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}
