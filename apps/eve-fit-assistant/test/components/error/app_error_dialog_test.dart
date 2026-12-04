import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_dialog.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "../../test_helpers.dart";

Widget _opener(ErrorInfo error, {List<Widget> actions = const []}) => testApp(
  Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showAppErrorDialog(context, error: error, actions: actions),
        child: const Text("open"),
      ),
    ),
  ),
);

void main() {
  testWidgets("registered error dialog renders resolved content and technical details", (
    tester,
  ) async {
    await tester.pumpWidget(
      _opener(
        const ErrorInfo(
          id: ErrorIds.fitImportUnknownType,
          tag: "fit.import.unknown-type",
          attributes: {"type_name": "测试物品", "undeclared": "sensitive"},
        ),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    // Resolved bilingual registry content is the primary copy.
    expect(find.text("未知物品类型"), findsOneWidget);
    expect(find.textContaining("测试物品"), findsOneWidget);
    // Dialog surfaces do not carry a mandatory inline errno prefix.
    expect(find.textContaining("[E12002]"), findsNothing);
    // Technical details stay collapsed until requested.
    expect(find.textContaining("ErrorID 12002"), findsNothing);

    await tester.tap(find.text("错误详情"));
    await tester.pump();

    expect(find.textContaining("ErrorID 12002"), findsOneWidget);
    expect(find.textContaining("fit.import.unknown-type"), findsOneWidget);
    expect(find.textContaining("type_name=测试物品"), findsOneWidget);
    // Undeclared attributes never surface in technical details.
    expect(find.textContaining("sensitive"), findsNothing);
    expect(find.textContaining("reference/errors/12002"), findsOneWidget);

    // The default dismiss action closes the dialog.
    await tester.tap(find.text("好的"));
    await tester.pumpAndSettle();
    expect(find.byType(AppErrorDialog), findsNothing);
  });

  testWidgets("unknown error ID renders fallback content and keeps its identity", (tester) async {
    await tester.pumpWidget(
      _opener(
        const ErrorInfo(id: 4294967295, tag: "future.unknown", attributes: {"secret": "sensitive"}),
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    // Generic fallback copy from the registry, no raw attribute leakage.
    expect(find.text("出现问题"), findsOneWidget);
    expect(find.textContaining("sensitive"), findsNothing);

    await tester.tap(find.text("错误详情"));
    await tester.pump();

    // Unknown IDs keep their original numeric identity in the details.
    expect(find.textContaining("ErrorID 4294967295"), findsOneWidget);
    expect(find.textContaining("future.unknown"), findsOneWidget);
    expect(find.textContaining("sensitive"), findsNothing);
  });

  testWidgets("caller actions render before the dismiss button", (tester) async {
    var retried = false;
    await tester.pumpWidget(
      _opener(
        const ErrorInfo(id: ErrorIds.unexpected, tag: "common.unexpected"),
        actions: [
          Builder(
            builder: (context) => TextButton(
              onPressed: () {
                retried = true;
                Navigator.of(context).pop();
              },
              child: const Text("retry"),
            ),
          ),
        ],
      ),
    );

    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();

    expect(find.text("retry"), findsOneWidget);
    expect(find.text("好的"), findsOneWidget);

    await tester.tap(find.text("retry"));
    await tester.pumpAndSettle();
    expect(retried, isTrue);
    expect(find.byType(AppErrorDialog), findsNothing);
  });
}
