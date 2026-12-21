import "package:eve_fit_assistant/components/inspector.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

Widget _content(String label) =>
    Column(children: [for (var i = 0; i < 40; i++) SizedBox(height: 80, child: Text("$label $i"))]);

void main() {
  for (final perspectiveCount in [0, 1]) {
    testWidgets("overview reading offset survives both resize directions with "
        "$perspectiveCount perspectives", (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1280, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Inspector(
              overview: InspectorSection("overview", "Overview", _content("Overview")),
              perspectives: [
                if (perspectiveCount == 1) InspectorSection("detail", "Detail", _content("Detail")),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      ScrollPosition visiblePosition() =>
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;

      visiblePosition().jumpTo(640);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();
      expect(find.byType(Scrollable), findsOneWidget);
      expect(visiblePosition().pixels, closeTo(640, 1));

      visiblePosition().jumpTo(880);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1280, 640);
      await tester.pumpAndSettle();
      expect(visiblePosition().pixels, closeTo(880, 1));
      expect(tester.takeException(), isNull);
    });
  }
}
