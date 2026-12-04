import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/native_error.dart";
import "package:eve_fit_assistant/native/api/error.dart";

/// Keeps structured native failures intact, including IDs unknown to this build.
ErrorInfo chatErrorInfo(Object error) => switch (error) {
  NativeError() => errorInfoFromNativeError(error),
  ErrorInfo() => error,
  _ => Errors.unexpected(),
};
