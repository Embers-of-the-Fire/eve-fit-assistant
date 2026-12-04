import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/efa_platform_client.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Maps an auth flow failure to a localized, user-facing message.
String accountErrorMessage(BuildContext context, Object error) {
  final info = switch (error) {
    AccountApiException(errorInfo: final info?) => info,
    AccountApiException(statusCode: null) => Errors.networkUnavailable(),
    AccountApiException() => Errors.unexpected(),
    _ => Errors.unexpected(),
  };
  return formatInlineError(info, locale: context.locale.languageCode);
}

final _emailPattern = RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$");

/// Client-side email shape check (the server validates authoritatively).
bool isValidAccountEmail(String email) => _emailPattern.hasMatch(email.trim());

/// Mirrors the server-side password policy (`min(10).max(128)`).
bool isValidAccountPassword(String password) => password.length >= 10 && password.length <= 128;

final _codePattern = RegExp(r"^[0-9]{6}$");

/// Verification codes are exactly 6 ASCII digits (the input field already restricts input
/// accordingly). `int.tryParse` would also accept signed and hexadecimal literals, so a regex
/// is used instead.
bool isValidAccountCode(String code) => _codePattern.hasMatch(code);
