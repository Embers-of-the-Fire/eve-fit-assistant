import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/announcements/remote/remote.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

Future<void> refreshAnnouncements(BuildContext context, WidgetRef ref) async {
  // If the initial load is already in progress (the provider was watched in
  // build and a fetch is in-flight), don't invalidate it. Invalidating here
  // would cancel or supersede the existing request and trigger a duplicate
  // network call. Instead, just await the existing future.
  final current = ref.read(announcementFeedProvider);
  if (current.isLoading && !current.hasValue) {
    await ref.read(announcementFeedProvider.future).then((_) => null).catchError((Object _) {});
    return;
  }

  // Clear the remote service's in-memory cache so the next fetch hits the
  // network, then invalidate the raw feed provider. The derived feed
  // provider re-runs as a consequence.
  try {
    await ref.read(announcementRemoteServiceProvider).invalidateCache();
  } on Object catch (error, stackTrace) {
    warning("Announcement cache refresh failed: $error", stackTrace: stackTrace);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            formatInlineError(
              error is ErrorInfo ? error : Errors.unexpected(),
              locale: context.locale.languageCode,
            ),
          ),
        ),
      );
    }
  }
  if (!context.mounted) return;
  ref.invalidate(announcementRawFeedProvider);
  // Wait for the next feed resolution so the indicator dismisses once data
  // is available again. Errors are intentionally swallowed — the provider
  // will surface them via its AsyncValue.
  await ref.read(announcementFeedProvider.future).then((_) => null).catchError((Object _) {});
}
