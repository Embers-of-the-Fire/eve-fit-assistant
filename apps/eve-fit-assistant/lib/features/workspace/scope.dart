import "package:flutter/widgets.dart";

/// Marks the part of the tree where desktop Workspace object history is available.
/// Compact and legacy shells never enable this scope.
class WorkspaceFeatureScope extends InheritedWidget {
  const WorkspaceFeatureScope({required this.enabled, required super.child, super.key});

  final bool enabled;

  static WorkspaceFeatureScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkspaceFeatureScope>();

  static bool enabledOf(BuildContext context) => maybeOf(context)?.enabled ?? false;

  @override
  bool updateShouldNotify(WorkspaceFeatureScope oldWidget) => enabled != oldWidget.enabled;
}
