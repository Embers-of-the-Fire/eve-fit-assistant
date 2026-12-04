import "dart:convert";

part "errors.generated.dart";

/// Presentation severity shared by every runtime.
enum ErrorSeverity { info, warning, error }

/// JSON-safe attribute types supported by the registry compiler.
enum ErrorAttributeType { string, boolean, int32, uint32, number }

/// Localized, plain-text application content for an error definition.
final class ErrorLocalizedContent {
  const ErrorLocalizedContent({required this.title, required this.short});

  final String title;
  final String short;
}

/// Schema metadata for one declared error attribute.
final class ErrorAttributeDefinition {
  const ErrorAttributeDefinition({
    required this.name,
    required this.type,
    required this.optional,
    required this.description,
  });

  final String name;
  final ErrorAttributeType type;
  final bool optional;
  final Map<String, String> description;
}

/// Stable metadata associated with a numeric ErrorID.
final class ErrorDefinition {
  const ErrorDefinition({
    required this.id,
    required this.slug,
    required this.tag,
    required this.severity,
    required this.attributes,
    required this.content,
    this.httpStatus,
  });

  final int id;
  final String slug;
  final String tag;
  final ErrorSeverity severity;
  final int? httpStatus;
  final List<ErrorAttributeDefinition> attributes;
  final Map<String, ErrorLocalizedContent> content;

  /// Canonical document ID in the central manual registry.
  String get manualId => "reference/errors/$id";
}

/// A concrete error instance. The ID, not the tag, identifies its definition.
final class ErrorInfo implements Exception {
  const ErrorInfo({
    required this.id,
    required this.tag,
    this.attributes = const {},
  });

  final int id;
  final String tag;
  final Map<String, Object?> attributes;

  ErrorDefinition? get definition => errorDefinitionById(id);

  Map<String, Object?> toJson() => {
    "id": id,
    "tag": tag,
    "attributes": Map<String, Object?>.from(attributes),
  };

  Map<String, Object?> toEnvelope() => {"error": toJson()};

  /// Decodes the canonical envelope without rejecting IDs unknown to this build.
  static ErrorInfo? tryParse(Object? value) {
    try {
      Object? decoded = value;
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is! Map) return null;
      final envelope = Map<String, Object?>.from(decoded);
      final payload = envelope["error"];
      final Map<String, Object?> error;
      if (payload is Map) {
        error = Map<String, Object?>.from(payload);
      } else if (envelope["error_id"] is int && envelope["tag"] is String) {
        // Additive service envelope used while legacy string codes are retired.
        error = envelope;
      } else {
        return null;
      }
      final id = error["id"] ?? error["error_id"];
      final tag = error["tag"];
      if (id is! int || tag is! String) return null;
      final rawAttributes = error["attributes"];
      if (rawAttributes != null && rawAttributes is! Map) return null;
      final attributes = rawAttributes == null
          ? const <String, Object?>{}
          : Map<String, Object?>.from(rawAttributes as Map);
      return ErrorInfo(id: id, tag: tag, attributes: attributes);
    } on Object {
      return null;
    }
  }

  @override
  String toString() => "ErrorInfo($id, $tag, attributes: $attributes)";
}

/// Resolved application content. Unknown IDs use the generic fallback definition.
final class ResolvedErrorContent {
  const ResolvedErrorContent({
    required this.error,
    required this.definition,
    required this.title,
    required this.short,
    required this.isFallback,
  });

  final ErrorInfo error;
  final ErrorDefinition definition;
  final String title;
  final String short;
  final bool isFallback;

  String get manualId => definition.manualId;
}

/// Formats an ErrorID as its display errno: `E` plus the unpadded decimal ID.
String formatErrno(int id) => "E$id";

/// Builds the required non-dialog inline presentation for a registered error.
///
/// Unknown IDs retain their original errno while using generic fallback content.
String formatInlineError(ErrorInfo error, {String locale = "en"}) {
  final content = resolveErrorContent(error, locale: locale);
  return "[${formatErrno(error.id)}] ${content.short}";
}

/// Resolves central registry content without depending on Flutter localization.
ResolvedErrorContent resolveErrorContent(
  ErrorInfo error, {
  String locale = "en",
}) {
  final known = error.definition;
  final definition = known ?? errorDefinitionById(ErrorIds.unexpected)!;
  final localized = definition.content[locale] ?? definition.content["en"]!;
  return ResolvedErrorContent(
    error: error,
    definition: definition,
    title: _interpolate(localized.title, error.attributes),
    short: _interpolate(localized.short, error.attributes),
    isFallback: known == null,
  );
}

String _interpolate(String template, Map<String, Object?> attributes) =>
    template.replaceAllMapped(
      RegExp(r"\{([a-z][a-z0-9]*(?:_[a-z0-9]+)*)\}"),
      (match) => attributes[match.group(1)]?.toString() ?? "?",
    );
