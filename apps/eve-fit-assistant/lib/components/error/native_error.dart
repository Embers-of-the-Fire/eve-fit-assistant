import "dart:convert";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/native/api/error.dart" as native_error;

/// Converts a generated FRB [native_error.NativeError] into the
/// framework-independent [ErrorInfo] used across the app.
///
/// The conversion is purely numeric: the registry ID and tag pass through
/// unchanged, so IDs unknown to this build stay representable, and no message
/// matching is involved. Attributes decode from the canonical JSON payload;
/// malformed or non-object payloads degrade to an empty attribute map instead
/// of breaking error presentation. The generated FRB class stays on the app
/// side of this boundary and never leaks into `efa_error`.
ErrorInfo errorInfoFromNativeError(native_error.NativeError error) {
  try {
    return ErrorInfo(
      id: error.id,
      tag: error.tag,
      attributes: Map<String, Object?>.from(jsonDecode(error.attributesJson) as Map),
    );
  } on Object {
    return ErrorInfo(id: error.id, tag: error.tag);
  }
}
