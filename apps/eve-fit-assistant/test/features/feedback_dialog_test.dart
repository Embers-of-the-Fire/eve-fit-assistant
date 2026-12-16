import "dart:async";

import "package:eve_fit_assistant/features/feedback/feedback_dialog.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("feedback dialog uses the keyed navigator overlay context", (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    late BuildContext builderContext;
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (context, child) {
          builderContext = context;
          return child ?? const SizedBox.shrink();
        },
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );

    unawaited(showFeedbackDialog(builderContext, navigatorKey: navigatorKey));
    await tester.pumpAndSettle();

    expect(find.text("How is your experience so far?"), findsOneWidget);
  });
}
