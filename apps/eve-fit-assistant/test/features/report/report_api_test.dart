@TestOn("vm")
library;

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/manual/repository/manual_feedback_api.dart";
import "package:eve_fit_assistant/features/report/errors.dart";
import "package:eve_fit_assistant/features/report/report_api.dart";
import "package:eve_fit_assistant/features/report/report_schema.dart";
import "package:flutter_test/flutter_test.dart";

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

Dio _response(Object? body, int status) => Dio()
  ..httpClientAdapter = _Adapter(
    (_) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ["application/json"],
      },
    ),
  );

Matcher _failure(int id) =>
    throwsA(isA<ReportApiException>().having((exception) => exception.error.id, "ErrorID", id));

const _feedback = ManualFeedback(
  kind: ManualFeedbackKind.report,
  title: "Title",
  description: "Description",
  locale: "en",
  docId: "reference/example",
);

void main() {
  setUpAll(() {
    GlobalLogger.init(
      Directory.systemTemp.createTempSync("efa_report_errors_").path,
      enableDebugLog: false,
    );
  });

  final clients = <String, Future<IssueResult> Function(Dio)>{
    "app report": (dio) => ReportApi(dio: dio).submitAgentFeedback(
      const AgentFeedback(title: "Title", body: "Body"),
      "en",
      includeMetadata: false,
    ),
    "manual feedback": (dio) =>
        ManualFeedbackApi(dio: dio).submit(_feedback, includeMetadata: false),
  };

  for (final entry in clients.entries) {
    group(entry.key, () {
      test("keeps successful issue results", () async {
        final result = await entry.value(
          _response({"issue_url": "https://example.com/issues/1", "issue_number": 1}, 201),
        );
        expect(result.issueNumber, 1);
        expect(result.issueUrl, "https://example.com/issues/1");
      });

      for (final additive in [false, true]) {
        test("preserves unknown numeric identity with additive=$additive", () async {
          final body = additive
              ? {
                  "error": "Untrusted server text",
                  "error_id": 4294967295,
                  "tag": "future.report",
                  "attributes": {"future": "value"},
                }
              : {
                  "error": {
                    "id": 4294967295,
                    "tag": "future.report",
                    "attributes": {"future": "value"},
                  },
                };
          try {
            await entry.value(_response(body, 400));
            fail("Expected submission failure");
          } on ReportApiException catch (exception) {
            expect(exception.error.id, 4294967295);
            expect(exception.error.tag, "future.report");
            expect(exception.error.attributes, {"future": "value"});
            expect(formatInlineError(exception.error), startsWith("[E4294967295] "));
            expect(formatInlineError(exception.error), isNot(contains("Untrusted server text")));
          }
        });
      }

      final legacy = {
        "Invalid JSON body": 33001,
        "Validation failed": 33002,
        "Server misconfigured": 33003,
      };
      for (final failure in legacy.entries) {
        test("maps legacy ${failure.key} at its worker origin", () async {
          await expectLater(
            entry.value(_response({"error": failure.key, "details": "private"}, 400)),
            _failure(failure.value),
          );
        });
      }

      test("numeric payload wins over legacy code and tag", () async {
        await expectLater(
          entry.value(
            _response({
              "error": "Validation failed",
              "error_id": 33003,
              "tag": "future.changed-tag",
              "attributes": <String, Object?>{},
            }, 500),
          ),
          _failure(33003),
        );
      });

      test("unregistered server failure uses unexpected identity", () async {
        await expectLater(
          entry.value(_response({"error": "sensitive server exception"}, 502)),
          _failure(1000),
        );
      });

      test("missing success fields have an app response identity", () async {
        await expectLater(entry.value(_response({}, 201)), _failure(24026));
      });

      test("invalid JSON has an app response identity", () async {
        final dio = Dio()
          ..httpClientAdapter = _Adapter(
            (_) => ResponseBody.fromString(
              "{",
              201,
              headers: {
                Headers.contentTypeHeader: ["application/json"],
              },
            ),
          );
        await expectLater(entry.value(dio), _failure(24026));
      });

      test("connection failure uses network identity", () async {
        final dio = Dio()
          ..httpClientAdapter = _Adapter(
            (options) => throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              error: const SocketException("private host"),
            ),
          );
        await expectLater(entry.value(dio), _failure(1001));
      });
    });
  }

  test("manual report requires document identity before any request", () async {
    await expectLater(
      ManualFeedbackApi(dio: Dio()).submit(
        const ManualFeedback(
          kind: ManualFeedbackKind.report,
          title: "Title",
          description: "Description",
          locale: "en",
        ),
        includeMetadata: false,
      ),
      _failure(24029),
    );
  });

  test("report decoder preserves ErrorInfo instances", () {
    const unknown = ErrorInfo(id: 4294967295, tag: "future.report");
    expect(ReportErrors.fromCause(unknown), same(unknown));
  });
}
