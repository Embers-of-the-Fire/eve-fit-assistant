import "dart:async";
import "dart:convert";

import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/fs/user_store.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

final workspaceStoreProvider = Provider<DocStore>(
  (ref) => createUserDocStore(UserDataDomain.workspace),
);

final workspaceManagerProvider = NotifierProvider<WorkspaceManager, WorkspaceSnapshot>(
  WorkspaceManager.new,
);

/// Owns device-local Workspace recent activity without depending on UI.
class WorkspaceManager extends Notifier<WorkspaceSnapshot> {
  static const _documentKey = "workspace.json";
  static const _activityLimit = 50;

  late final Future<void> _ready = _hydrate();
  Future<void> _pendingWrite = Future<void>.value();
  var _writeBlocked = false;

  Future<void> get ready => _ready;
  Future<void> get synced => _pendingWrite;

  @override
  WorkspaceSnapshot build() {
    unawaited(_ready);
    return WorkspaceSnapshot.empty;
  }

  Future<void> _hydrate() async {
    try {
      final store = ref.read(workspaceStoreProvider);
      await store.init();
      final text = await store.read(_documentKey);
      if (text == null) return;
      final decoded = jsonDecode(text);
      final documentVersion = decoded is Map ? decoded["version"] : null;
      if (documentVersion is int && documentVersion > WorkspaceSnapshot.version) {
        _writeBlocked = true;
        warning("Workspace document belongs to a newer application version; writes are blocked");
        return;
      }
      final snapshot = WorkspaceSnapshot.fromJson(Map<String, dynamic>.from(decoded as Map));
      if (!ref.mounted) return;
      state = snapshot;
    } on Object catch (error, stackTrace) {
      warning("Workspace document could not be loaded: $error", stackTrace: stackTrace);
    }
  }

  Future<void> recordOpen(
    WorkspaceTarget target, {
    required String title,
    String? subtitle,
    DateTime? timestamp,
  }) async {
    await ready;
    final openedAt = (timestamp ?? DateTime.now()).toUtc();
    final activities = <WorkspaceActivity>[
      WorkspaceActivity(
        target: target,
        titleFallback: _title(target, title),
        subtitleFallback: _subtitle(subtitle),
        openedAt: openedAt,
      ),
      for (final existing in state.activities)
        if (existing.target.key != target.key && !_isSupersededToolVisit(target, existing))
          existing,
    ];
    if (activities.length > _activityLimit) {
      activities.removeRange(_activityLimit, activities.length);
    }
    _replace(state.copyWith(activities: activities));
  }

  Future<void> removeActivity(WorkspaceTarget target) async {
    await ready;
    final activities = state.activities.where((entry) => entry.target.key != target.key).toList();
    if (activities.length != state.activities.length) {
      _replace(state.copyWith(activities: activities));
    }
  }

  bool _isSupersededToolVisit(WorkspaceTarget opened, WorkspaceActivity existing) =>
      opened is! WorkspaceToolTarget &&
      existing.target is WorkspaceToolTarget &&
      existing.target.area == opened.area;

  void _replace(WorkspaceSnapshot next) {
    if (_writeBlocked) {
      warning("Workspace mutation ignored because the document belongs to a newer version");
      return;
    }
    if (!ref.mounted) return;
    state = next;
    final store = ref.read(workspaceStoreProvider);
    final text = jsonEncode(next.toJson());
    _pendingWrite = _pendingWrite
        .then((_) => store.write(_documentKey, text))
        .catchError(_logSyncError);
  }

  String _title(WorkspaceTarget target, String title) {
    final trimmed = title.trim();
    return trimmed.isEmpty ? target.key : trimmed;
  }

  String? _subtitle(String? subtitle) {
    final trimmed = subtitle?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  void _logSyncError(Object error, StackTrace stackTrace) {
    warning("Workspace storage sync failed: $error", stackTrace: stackTrace);
  }
}
