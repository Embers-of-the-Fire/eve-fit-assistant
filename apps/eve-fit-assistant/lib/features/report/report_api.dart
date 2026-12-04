import "package:dio/dio.dart";
import "package:efa_compat/io.dart" show Platform;
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/dio_factory.dart";
import "package:eve_fit_assistant/features/report/errors.dart";
import "package:eve_fit_assistant/features/report/report_schema.dart";

export "errors.dart" show ReportApiException;

const _workerOrigin = "https://api.efa-tech.dev";

class ReportApi {
  ReportApi({Dio? dio})
    : _dio =
          dio ??
          createRemoteDio(
            connectTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            extraHeaders: {"Content-Type": "application/json"},
          );

  final Dio _dio;

  Future<IssueResult> submitBugReport(
    BugReport report,
    String language, {
    bool includeMetadata = true,
  }) async {
    final data = <String, dynamic>{
      "language": language,
      "title": report.title,
      "summary": report.summary,
      "steps": report.steps,
      "expected": report.expected,
      "actual": report.actual,
      "platform": reportPlatformToJson(report.platform),
      if (includeMetadata) "metadata": await _collectMetadata(),
      if (report.version != null && report.version!.isNotEmpty) "version": report.version,
      if (report.logs != null && report.logs!.isNotEmpty) "logs": report.logs,
    };
    return _post("bug-report", data);
  }

  Future<IssueResult> submitFeatureRequest(
    FeatureRequest req,
    String language, {
    bool includeMetadata = true,
  }) async {
    final data = <String, dynamic>{
      "language": language,
      "title": req.title,
      "problem": req.problem,
      "proposal": req.proposal,
      "impact": req.impact,
      if (includeMetadata) "metadata": await _collectMetadata(),
      if (req.alternatives != null && req.alternatives!.isNotEmpty)
        "alternatives": req.alternatives,
      if (req.extra != null && req.extra!.isNotEmpty) "extra": req.extra,
    };
    return _post("feature-request", data);
  }

  Future<IssueResult> submitAgentFeedback(
    AgentFeedback feedback,
    String language, {
    bool includeMetadata = true,
  }) async {
    final data = <String, dynamic>{
      "language": language,
      "title": feedback.title,
      "body": feedback.body,
      if (includeMetadata) "metadata": await _collectMetadata(),
      if (feedback.dialog != null && feedback.dialog!.isNotEmpty) "dialog": feedback.dialog,
    };
    return _post("agent-feedback", data);
  }

  Future<IssueResult> _post(String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        "$_workerOrigin/issue-redirect/$endpoint",
        data: data,
      );
      return IssueResult.fromJson(response.data!);
    } on Object catch (cause, stackTrace) {
      error("Report submission failed", error: cause, stackTrace: stackTrace);
      Error.throwWithStackTrace(ReportApiException(ReportErrors.fromCause(cause)), stackTrace);
    }
  }

  Future<Map<String, String>> _collectMetadata() async {
    try {
      final appVersion = await readFullAppVersion();
      return {
        "os_version": "${Platform.operatingSystem} ${Platform.operatingSystemVersion}",
        "app_version": appVersion,
      };
    } on Object {
      return {"os_version": "${Platform.operatingSystem} ${Platform.operatingSystemVersion}"};
    }
  }
}
