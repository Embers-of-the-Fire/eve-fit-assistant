@TestOn("vm")
library;

import "dart:convert";
import "dart:io";

import "package:archive/archive.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/locale.dart" as app_locale;
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/fit_io/text_import.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeFitManager extends FitManager {
  final List<FitStorage> imported = [];

  @override
  Future<DateTime> build() async => DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<FitMetadata> importFit(FitStorage importedFit) async {
    imported.add(importedFit);
    return importedFit.metadata.copyWith(fitId: "imported-id");
  }
}

Future<WidgetRef> _pumpRef(WidgetTester tester, {required _FakeFitManager fitManager}) async {
  late WidgetRef captured;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fitManagerProvider.overrideWith(() => fitManager),
        repoCollectionProvider.overrideWithValue(null),
        localeProvider.overrideWithValue(app_locale.Locale.en),
        localizationDbServiceProvider.overrideWith((ref) async => null),
      ],
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) {
            captured = ref;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return captured;
}

String _efaTextPayload(Map<String, dynamic> payload) =>
    "EFA2:${base64Encode(const GZipEncoder().encodeBytes(utf8.encode(jsonEncode(payload))))}";

void main() {
  setUpAll(() {
    final logDir = Directory.systemTemp.createTempSync("efa_text_import_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

  group("FitTextImporter.parse", () {
    testWidgets("rejects empty input with the registered empty-input error", (tester) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());

      expect(
        () => FitTextImporter(ref).parse("   "),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.emptyInput)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportEmptyInput),
        ),
      );
    });

    testWidgets("rejects in-game fitting links with the registered error", (tester) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());

      expect(
        () => FitTextImporter(ref).parse("fitting:638,12789,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0"),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.unsupportedFittingLink)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportFittingLinkUnsupported),
        ),
      );
    });

    testWidgets("rejects unrecognized text with the registered format error", (tester) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());

      expect(
        () => FitTextImporter(ref).parse("hello world"),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.unsupportedFormat)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportFormatError),
        ),
      );
    });

    testWidgets("rejects a damaged EFA payload with the registered error", (tester) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());

      expect(
        () => FitTextImporter(ref).parse("EFA2:not_base64!!!"),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.invalidNativePayload)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportEfaPayloadInvalid),
        ),
      );
    });

    testWidgets("rejects a newer payload version with the registered error", (tester) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());
      final payload = _efaTextPayload(<String, dynamic>{"version": 99, "fit": <String, dynamic>{}});

      expect(
        () => FitTextImporter(ref).parse(payload),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.unsupportedNativeVersion)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportEfaVersionUnsupported)
              .having((e) => e.info.attributes["version"], "info.attributes.version", 99),
        ),
      );
    });

    testWidgets("rejects an unknown EFT ship with the registered unknown-type error", (
      tester,
    ) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());

      expect(
        () => FitTextImporter(ref).parse("[Unknown Ship, Imported fit]\n\n[Empty High slot]"),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.unknownType)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportUnknownType)
              .having((e) => e.info.id, "numeric ID", 12002)
              .having(
                (e) => e.info.attributes["type_name"],
                "info.attributes.type_name",
                "Unknown Ship",
              ),
        ),
      );
    });

    testWidgets("rejects an EFT header missing its comma with the registered EFT error", (
      tester,
    ) async {
      final ref = await _pumpRef(tester, fitManager: _FakeFitManager());

      await expectLater(
        FitTextImporter(ref).parse("[Unknown Ship]\n\n[Empty High slot]"),
        throwsA(
          isA<FitTextImportException>()
              .having((e) => e.code, "code", FitTextImportErrorCode.invalidEft)
              .having((e) => e.info.id, "info.id", ErrorIds.fitImportEftInvalid),
        ),
      );
    });
  });
}
