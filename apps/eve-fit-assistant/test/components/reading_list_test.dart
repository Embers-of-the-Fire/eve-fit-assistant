import "package:eve_fit_assistant/components/reading_list.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("a tall partially visible row remains the restoration anchor", (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              ReadingList(
                itemCount: 3,
                itemBuilder: (context, index) =>
                    SizedBox(height: const [200.0, 500.0, 100.0][index], child: Text("Row $index")),
              ),
            ],
          ),
        ),
      ),
    );

    final scrollable = find.byType(Scrollable);
    await tester.drag(scrollable, const Offset(0, -40));
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.pixels, greaterThan(0));
    expect(position.pixels, lessThan(200));

    tester.view.physicalSize = const Size(400, 300);
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    expect(find.text("Row 0").hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
