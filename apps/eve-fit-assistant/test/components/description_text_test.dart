@TestOn("vm")
library;

import "dart:io";

import "package:eve_fit_assistant/components/description_text.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";

import "../test_helpers.dart";

void main() {
  setUpAll(() {
    final directory = Directory.systemTemp.createTempSync("efa_description_log_");
    GlobalLogger.init(directory.path, enableDebugLog: false);
  });

  testWidgets("description launch failure uses registered inline copy without raw details", (
    tester,
  ) async {
    const channel = MethodChannel("plugins.flutter.io/url_launcher");
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: "private-path-and-server-detail"),
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    });
    await tester.pumpWidget(
      testApp(
        const Scaffold(
          body: DescriptionText(text: '<a href="https://example.com/private">Open link</a>'),
        ),
      ),
    );

    final richText = tester.widget<RichText>(
      find.descendant(of: find.byType(DescriptionText), matching: find.byType(RichText)),
    );
    TapGestureRecognizer? recognizer;
    richText.text.visitChildren((span) {
      if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
        recognizer = span.recognizer! as TapGestureRecognizer;
      }
      return true;
    });
    expect(recognizer, isNotNull);
    recognizer!.onTap!();
    await tester.pumpAndSettle();

    expect(find.textContaining("[E24006] "), findsOneWidget);
    expect(find.textContaining("private-path-and-server-detail"), findsNothing);
    expect(find.textContaining("https://example.com/private"), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
