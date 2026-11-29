import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "../../test_helpers.dart";

void main() {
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
}
