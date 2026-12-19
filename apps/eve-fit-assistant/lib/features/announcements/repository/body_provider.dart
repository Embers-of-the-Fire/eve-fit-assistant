import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/announcements/remote/remote.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

final announcementBodyProvider = FutureProvider.family<String?, String>((
  Ref ref,
  String bodyHash,
) async {
  if (bodyHash.isEmpty) return null;
  try {
    final cached = await AnnouncementBodyCache.get(bodyHash);
    if (cached != null) return cached;

    final repo = ref.read(announcementRepositoryProvider);
    final body = await repo.fetchAnnouncementBody(bodyHash);
    if (body != null) {
      await AnnouncementBodyCache.put(bodyHash, body);
    }
    return body;
  } on Object catch (error, stackTrace) {
    warning("Announcement body loading failed: $error", stackTrace: stackTrace);
    if (error is ErrorInfo) rethrow;
    throw Errors.unexpected();
  }
});
