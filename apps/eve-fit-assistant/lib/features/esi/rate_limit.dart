import "package:dio/dio.dart";

/// ESI's error budget covers a whole server. Token limits apply to a
/// route group; remember the group advertised by each path.
class EsiRateLimit {
  final _groups = <String, String>{};
  final _blocked = <String, DateTime>{};
  DateTime? _serverReset;

  DateTime? retryAt(String path, DateTime now) {
    final group = _blocked[_groups[path] ?? path];
    final server = _serverReset;
    final deadline = group == null || (server != null && server.isAfter(group)) ? server : group;
    return deadline != null && deadline.isAfter(now) ? deadline : null;
  }

  void observe(String path, int? status, Headers headers, DateTime now) {
    int? number(String name) => int.tryParse(headers.value(name) ?? "");
    final group = headers.value("x-ratelimit-group");
    if (group != null) _groups[path] = group;
    final remaining = number("x-esi-error-limit-remain");
    final reset = number("x-esi-error-limit-reset");
    final retry = number("retry-after");
    // Leave headroom for requests already in flight.
    if (status == 420 || (remaining != null && remaining <= 5 && reset != null)) {
      final until = now.add(Duration(seconds: reset ?? retry ?? 60));
      if (_serverReset == null || until.isAfter(_serverReset!)) _serverReset = until;
    }
    if (status == 429 || (number("x-ratelimit-remaining") == 0 && retry != null)) {
      final key = _groups[path] ?? path;
      final until = now.add(Duration(seconds: retry ?? reset ?? 60));
      if (!(_blocked[key]?.isAfter(until) ?? false)) _blocked[key] = until;
    }
  }
}
