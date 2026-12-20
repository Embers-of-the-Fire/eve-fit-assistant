import "dart:async";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/app_update/errors.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart"
    show appReleaseCheckStatusProvider, repoServiceProvider;
import "package:eve_fit_assistant/storage/setting/setting.dart" show appSettingServiceProvider;
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Refreshes release metadata and re-evaluates the installed app release.
///
/// Returns a registered error when the check fails. A cancelled channel sync
/// returns null because no new check should be started in that case.
Future<ErrorInfo?> checkAppReleaseUpdates(WidgetRef ref) async {
  try {
    final settings = ref.read(appSettingServiceProvider);
    final channel = settings.remoteContent.channel;
    if (settings.remoteContent.enabled && channel.isNotEmpty) {
      // Sync generation metadata first so the release pointer cache is refreshed
      // before the status provider re-reads it.
      final syncResult = await ref.read(repoServiceProvider).syncChannelGeneration(channel);
      if (syncResult.isLeft()) {
        final failure = syncResult.getLeft().toNullable()!;
        if (failure.cancelled) return null;
        error("App update generation refresh failed: $failure");
        return appUpdateCheckError(failure);
      }
    }
    ref.invalidate(appReleaseCheckStatusProvider);
    // Await the fresh check so callers can show real progress. Failures surface
    // through the provider as AsyncError; the timeout bounds the wait since
    // failed providers are retried automatically with backoff.
    await ref
        .read(appReleaseCheckStatusProvider.future)
        .then((_) => null)
        .timeout(const Duration(seconds: 20));
    return null;
  } on Object catch (e, stackTrace) {
    error("App update check failed: $e", stackTrace: stackTrace);
    return appUpdateCheckError(e);
  }
}
