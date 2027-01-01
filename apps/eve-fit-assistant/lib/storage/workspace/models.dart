enum WorkspaceArea { fitting, items, market, map, assistant, community }

enum WorkspaceOrderSide { buy, sell }

sealed class WorkspaceTarget {
  const WorkspaceTarget();

  WorkspaceArea get area;
  String get kind;
  String get key;

  Map<String, dynamic> toJson();

  static WorkspaceTarget fromJson(Map<String, dynamic> json) {
    final kind = _string(json, "kind");
    return switch (kind) {
      "tool" => WorkspaceToolTarget(WorkspaceArea.values.byName(_string(json, "area"))),
      "fit" => WorkspaceFitTarget(_string(json, "fitId")),
      "item" => WorkspaceItemTarget(_int(json, "typeId")),
      "market" => WorkspaceMarketTarget(
        typeId: _int(json, "typeId"),
        regionId: _int(json, "regionId"),
        side: WorkspaceOrderSide.values.byName(_string(json, "side")),
      ),
      "route" => WorkspaceRouteTarget(
        originId: _int(json, "originId"),
        destinationId: _int(json, "destinationId"),
      ),
      "conversation" => WorkspaceConversationTarget(_string(json, "conversationId")),
      "community" => WorkspaceCommunityTarget(_nullableString(json, "postId")),
      _ => throw FormatException("Unknown workspace target kind: $kind"),
    };
  }
}

final class WorkspaceToolTarget extends WorkspaceTarget {
  const WorkspaceToolTarget(this.tool);

  final WorkspaceArea tool;

  @override
  WorkspaceArea get area => tool;

  @override
  String get kind => "tool";

  @override
  String get key => "tool:${tool.name}";

  @override
  Map<String, dynamic> toJson() => {"kind": kind, "area": tool.name};
}

final class WorkspaceFitTarget extends WorkspaceTarget {
  const WorkspaceFitTarget(this.fitId);

  final String fitId;

  @override
  WorkspaceArea get area => WorkspaceArea.fitting;

  @override
  String get kind => "fit";

  @override
  String get key => "fit:$fitId";

  @override
  Map<String, dynamic> toJson() => {"kind": kind, "fitId": fitId};
}

final class WorkspaceItemTarget extends WorkspaceTarget {
  const WorkspaceItemTarget(this.typeId);

  final int typeId;

  @override
  WorkspaceArea get area => WorkspaceArea.items;

  @override
  String get kind => "item";

  @override
  String get key => "item:$typeId";

  @override
  Map<String, dynamic> toJson() => {"kind": kind, "typeId": typeId};
}

final class WorkspaceMarketTarget extends WorkspaceTarget {
  const WorkspaceMarketTarget({required this.typeId, required this.regionId, required this.side});

  final int typeId;
  final int regionId;
  final WorkspaceOrderSide side;

  @override
  WorkspaceArea get area => WorkspaceArea.market;

  @override
  String get kind => "market";

  @override
  String get key => "market:$typeId:$regionId:${side.name}";

  @override
  Map<String, dynamic> toJson() => {
    "kind": kind,
    "typeId": typeId,
    "regionId": regionId,
    "side": side.name,
  };
}

final class WorkspaceRouteTarget extends WorkspaceTarget {
  const WorkspaceRouteTarget({required this.originId, required this.destinationId});

  final int originId;
  final int destinationId;

  @override
  WorkspaceArea get area => WorkspaceArea.map;

  @override
  String get kind => "route";

  @override
  String get key => "route:$originId:$destinationId";

  @override
  Map<String, dynamic> toJson() => {
    "kind": kind,
    "originId": originId,
    "destinationId": destinationId,
  };
}

final class WorkspaceConversationTarget extends WorkspaceTarget {
  const WorkspaceConversationTarget(this.conversationId);

  final String conversationId;

  @override
  WorkspaceArea get area => WorkspaceArea.assistant;

  @override
  String get kind => "conversation";

  @override
  String get key => "conversation:$conversationId";

  @override
  Map<String, dynamic> toJson() => {"kind": kind, "conversationId": conversationId};
}

final class WorkspaceCommunityTarget extends WorkspaceTarget {
  const WorkspaceCommunityTarget([this.postId]);

  final String? postId;

  @override
  WorkspaceArea get area => WorkspaceArea.community;

  @override
  String get kind => "community";

  @override
  String get key => "community:${postId ?? "feed"}";

  @override
  Map<String, dynamic> toJson() => {"kind": kind, if (postId != null) "postId": postId};
}

final class WorkspaceActivity {
  const WorkspaceActivity({
    required this.target,
    required this.titleFallback,
    required this.openedAt,
    this.subtitleFallback,
  });

  factory WorkspaceActivity.fromJson(Map<String, dynamic> json) => WorkspaceActivity(
    target: WorkspaceTarget.fromJson(_map(json, "target")),
    titleFallback: _string(json, "titleFallback"),
    subtitleFallback: _nullableString(json, "subtitleFallback"),
    openedAt: _date(json, "openedAt"),
  );

  final WorkspaceTarget target;
  final String titleFallback;
  final String? subtitleFallback;
  final DateTime openedAt;

  Map<String, dynamic> toJson() => {
    "target": target.toJson(),
    "titleFallback": titleFallback,
    if (subtitleFallback != null) "subtitleFallback": subtitleFallback,
    "openedAt": openedAt.toUtc().toIso8601String(),
  };
}

final class WorkspaceSnapshot {
  WorkspaceSnapshot({List<WorkspaceActivity> activities = const []})
    : activities = List.unmodifiable(activities);

  factory WorkspaceSnapshot.fromJson(Map<String, dynamic> json) {
    if (_int(json, "version") != version) {
      throw const FormatException("Unsupported workspace document version");
    }
    return WorkspaceSnapshot(activities: _entries(json["activities"], WorkspaceActivity.fromJson));
  }

  static const version = 1;
  static final empty = WorkspaceSnapshot();

  final List<WorkspaceActivity> activities;

  WorkspaceSnapshot copyWith({List<WorkspaceActivity>? activities}) =>
      WorkspaceSnapshot(activities: activities ?? this.activities);

  Map<String, dynamic> toJson() => {
    "version": version,
    "activities": [for (final activity in activities) activity.toJson()],
  };
}

List<T> _entries<T>(Object? value, T Function(Map<String, dynamic>) decode) {
  if (value is! List) return const [];
  final entries = <T>[];
  for (final item in value) {
    if (item is! Map) continue;
    try {
      entries.add(decode(Map<String, dynamic>.from(item)));
    } on Object {
      // A malformed or newer entry must not hide the remaining valid entries.
    }
  }
  return entries;
}

Map<String, dynamic> _map(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! Map) throw FormatException("Workspace field $key must be an object");
  return Map<String, dynamic>.from(value);
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException("Workspace field $key must be a non-empty string");
  }
  return value;
}

String? _nullableString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String || value.trim().isEmpty) {
    throw FormatException("Workspace field $key must be a non-empty string or null");
  }
  return value;
}

int _int(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException("Workspace field $key must be an integer");
  return value;
}

DateTime _date(Map<String, dynamic> json, String key) {
  final value = DateTime.tryParse(_string(json, key));
  if (value == null) throw FormatException("Workspace field $key must be a timestamp");
  return value.toUtc();
}
