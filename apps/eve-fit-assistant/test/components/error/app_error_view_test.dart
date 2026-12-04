import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/components/error/error_details.dart";
import "package:eve_fit_assistant/constant/colors.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "../../test_helpers.dart";

void main() {
  test("severity icons use matching semantic colors", () {
    const colorScheme = ColorScheme.dark();

    expect(appErrorSeverityColor(ErrorSeverity.info, colorScheme), colorScheme.primary);
    expect(appErrorSeverityColor(ErrorSeverity.warning, colorScheme), colorSkillAlphaLimited);
    expect(appErrorSeverityColor(ErrorSeverity.error, colorScheme), colorScheme.error);
  });

  testWidgets("registered error renders central content and expandable identity", (tester) async {
    await tester.pumpWidget(
      testApp(
        const Scaffold(
          body: AppErrorView(
            error: ErrorInfo(
              id: ErrorIds.fitImportUnknownType,
              tag: "fit.import.unknown-type",
              attributes: {"type_name": "测试物品", "undeclared": "sensitive"},
            ),
          ),
        ),
      ),
    );

    expect(find.text("未知物品类型"), findsOneWidget);
    expect(find.textContaining("测试物品"), findsOneWidget);
    expect(find.textContaining("ErrorID 12002"), findsNothing);

    await tester.tap(find.text("错误详情"));
    await tester.pump();

    expect(find.textContaining("ErrorID 12002"), findsOneWidget);
    expect(find.textContaining("type_name=测试物品"), findsOneWidget);
    expect(find.textContaining("sensitive"), findsNothing);
    expect(find.textContaining("reference/errors/12002"), findsOneWidget);
  });

  testWidgets("warning icon uses amber and the panel stays centered when it fits", (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AppErrorView(error: Errors.platformAccountRateLimited(retryAfterSeconds: 30)),
        ),
      ),
    );

    final icon = tester.widget<Icon>(find.byIcon(Icons.warning_amber_outlined));
    expect(icon.color, colorSkillAlphaLimited);
    final content = find
        .descendant(of: find.byType(SingleChildScrollView), matching: find.byType(ConstrainedBox))
        .first;
    expect(tester.getCenter(content), const Offset(400, 300));
  });

  testWidgets("short viewports scroll to recovery actions without overflowing", (tester) async {
    tester.view.physicalSize = const Size(640, 240);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var retried = false;
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: AppErrorView(
            error: const ErrorInfo(
              id: ErrorIds.fitImportUnknownType,
              tag: "fit.import.unknown-type",
              attributes: {"type_name": "测试物品"},
            ),
            actions: [TextButton(onPressed: () => retried = true, child: const Text("重试"))],
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text("重试"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("重试"));

    expect(retried, isTrue);
    expect(tester.takeException(), isNull);
  });
}
