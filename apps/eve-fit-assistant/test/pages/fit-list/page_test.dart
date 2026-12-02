import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/fit_io/share_operation.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";

import "../../test_helpers.dart";

const String _fitId = "fit-list-test";
const FitMetadata _metadata = FitMetadata(
  fitId: _fitId,
  shipTypeId: 1234,
  name: "Source Fit",
  lastModified: 0,
  description: "",
  checkoutRef: CheckoutRef(checkoutId: "", serverId: ""),
);

class _FakeFitRegistryManager extends FitRegistryManager {
  @override
  FitRegistry build() => FitRegistry(fits: IMap(const {_fitId: _metadata}));
}

Widget _subject({required bool canShare}) => ProviderScope(
  overrides: [
    fitRegistryManagerProvider.overrideWith(_FakeFitRegistryManager.new),
    repoCollectionProvider.overrideWithValue(null),
    activeCheckoutProvider.overrideWithValue(const None()),
    activeCheckoutIdProvider.overrideWithValue(const None()),
    fitShareEligibilityProvider.overrideWith((ref) => canShare),
  ],
  child: testApp(const Scaffold(body: FitListPage())),
);

Future<void> _openStartPane(WidgetTester tester) async {
  await tester.drag(find.text(_metadata.name), const Offset(300, 0));
  await tester.pumpAndSettle();
}

void main() {
  final l10n = lookupAppLocalizations(const Locale("zh"));

  testWidgets("copy stays visible while export and share fold into overflow", (tester) async {
    await tester.pumpWidget(_subject(canShare: true));
    await _openStartPane(tester);

    expect(find.text(l10n.copy), findsOneWidget);
    expect(find.text(l10n.fitListActionExport), findsNothing);
    expect(find.text(l10n.fitListActionShare), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text(l10n.fitListActionExport), findsOneWidget);
    expect(find.text(l10n.fitListActionShare), findsOneWidget);
  });

  testWidgets("export folds into overflow when share is unavailable", (tester) async {
    await tester.pumpWidget(_subject(canShare: false));
    await _openStartPane(tester);

    expect(find.text(l10n.copy), findsOneWidget);
    expect(find.text(l10n.fitListActionExport), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text(l10n.fitListActionExport), findsOneWidget);
    expect(find.text(l10n.fitListActionShare), findsNothing);
  });
}
