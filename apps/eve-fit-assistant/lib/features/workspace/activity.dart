import "dart:async";

import "package:eve_fit_assistant/features/workspace/scope.dart";
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:flutter/widgets.dart";

/// Records an explicit successful open without changing compact history.
void recordWorkspaceOpen(
  BuildContext context,
  WorkspaceManager manager,
  WorkspaceTarget target, {
  required String title,
  String? subtitle,
}) {
  if (!WorkspaceFeatureScope.enabledOf(context)) return;
  unawaited(manager.recordOpen(target, title: title, subtitle: subtitle));
}
