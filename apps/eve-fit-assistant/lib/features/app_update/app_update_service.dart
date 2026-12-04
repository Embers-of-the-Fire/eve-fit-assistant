import "dart:async";

import "package:convert/convert.dart";
import "package:crypto/crypto.dart";
import "package:dio/dio.dart";
import "package:efa_compat/io.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_proto/release_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/features/remote_content/dio_factory.dart";
import "package:eve_fit_assistant/storage/repo/hash.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:flutter/services.dart";
import "package:fpdart/fpdart.dart";
import "package:path/path.dart" as p;

/// Failure of an app-update operation.
///
/// Expected failures carry a registered [ErrorInfo] for presentation; raw
/// exceptions stay in the logs. Cancellation is control flow, not an error
/// surface, and never reaches user-facing presentation.
sealed class AppUpdateError implements Exception {
  const AppUpdateError();
}

/// A registered, user-presentable update failure.
final class AppUpdateFailure extends AppUpdateError {
  const AppUpdateFailure(this.info);

  final ErrorInfo info;

  @override
  String toString() => "AppUpdateFailure(${info.id} ${info.tag})";
}

/// Control-flow signal for a user-cancelled download. The partial file is
/// kept for later resume; nothing is presented to the user.
final class AppUpdateCancelled extends AppUpdateError {
  const AppUpdateCancelled();
}

final RegExp _contentRangePattern = RegExp(r"^bytes\s+(\d+)-\d+/(\d+|\*)$");

int? _contentRangeStart(String? header) {
  if (header == null) return null;
  final match = _contentRangePattern.firstMatch(header.trim());
  if (match == null) return null;
  return int.tryParse(match.group(1)!);
}

/// Whether [error] is an actual network-unavailable transport failure
/// (`common.network.unavailable`, 1001): the service could not be reached or
/// the connection dropped before the response completed. HTTP error statuses
/// and other download failures are app-originated and use 23003 instead.
bool _isNetworkUnavailable(DioException error) => switch (error.type) {
  DioExceptionType.connectionError ||
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => true,
  _ => false,
};

/// Platform API for Android install-related operations.
abstract class AppUpdatePlatform {
  const AppUpdatePlatform();

  Future<List<String>> getSupportedAbis();

  Future<bool> canRequestPackageInstalls();

  Future<void> openInstallPermissionSettings();

  Future<void> installApk(String apkPath);
}

/// Information needed to download a specific Android artifact variant.
class AppUpdateArtifact {
  const AppUpdateArtifact({
    required this.variant,
    required this.identifier,
    required this.contentHash,
    required this.size,
  });

  final String variant;
  final String identifier;
  final String contentHash;
  final int size;
}

/// Coordinates download, verification, and installation of Android APK updates.
class AppUpdateService {
  AppUpdateService({
    required this.remoteCatalogService,
    this.platform = const _DefaultPlatform(),
    this.dioFactory = _createDownloadDio,
  });

  final RemoteCatalogService remoteCatalogService;
  final AppUpdatePlatform platform;
  final Dio Function() dioFactory;

  /// Picks the best Android artifact variant for this device.
  ///
  /// Returns [ErrorIds.appUpdateNoArtifact] when no suitable artifact exists.
  Future<Either<ErrorInfo, AppUpdateArtifact>> resolveArtifact(AndroidArtifacts artifacts) async {
    final List<String> supported;
    try {
      supported = await platform.getSupportedAbis();
    } on ErrorInfo catch (e) {
      return Left(e);
    } on Object catch (e, stackTrace) {
      error("App update ABI detection failed: $e", stackTrace: stackTrace);
      return Left(Errors.unexpected());
    }
    if (supported.isEmpty) {
      return Left(Errors.appUpdateNoArtifact());
    }

    final candidates = <_AbiCandidate>[];
    for (final abi in supported) {
      final normalized = abi.toLowerCase();
      if (normalized == "arm64-v8a" && artifacts.hasArm64()) {
        candidates.add(_AbiCandidate(abi: abi, variant: "arm64", artifact: artifacts.arm64));
      } else if ((normalized == "armeabi-v7a" || normalized == "armeabi") && artifacts.hasArmv7()) {
        candidates.add(_AbiCandidate(abi: abi, variant: "armv7", artifact: artifacts.armv7));
      } else if (normalized == "x86_64" && artifacts.hasX64()) {
        candidates.add(_AbiCandidate(abi: abi, variant: "x64", artifact: artifacts.x64));
      }
    }

    if (candidates.isEmpty) {
      if (!artifacts.hasGeneral()) {
        return Left(Errors.appUpdateNoArtifact());
      }
      final general = artifacts.general;
      return Right(
        AppUpdateArtifact(
          variant: "general",
          identifier: general.identifier,
          contentHash: general.contentHash,
          size: general.size.toInt(),
        ),
      );
    }

    final chosen = candidates.first;
    return Right(
      AppUpdateArtifact(
        variant: chosen.variant,
        identifier: chosen.artifact.identifier,
        contentHash: chosen.artifact.contentHash,
        size: chosen.artifact.size.toInt(),
      ),
    );
  }

  /// Resolves the content-addressed download URI for the best-matching
  /// Android artifact variant of [artifacts].
  ///
  /// Intended for manual-download fallbacks: the returned URI can be opened in
  /// a browser on any platform. Returns [ErrorIds.appUpdateNoArtifact] when no
  /// suitable artifact exists.
  Future<Either<ErrorInfo, Uri>> resolveDownloadUri(AndroidArtifacts artifacts) async {
    final result = await resolveArtifact(artifacts);
    return result.map(
      (artifact) => remoteCatalogService.blobUri(
        RepoHash.hashIdent(artifact.identifier),
        artifact.contentHash,
      ),
    );
  }

  /// Downloads and verifies the APK for [artifact] into the app cache.
  ///
  /// Streams the response to disk (never buffering the whole artifact in
  /// memory). A leftover `.part` file from an interrupted attempt is resumed
  /// with an HTTP `Range` request; servers without range support restart the
  /// transfer from scratch. [onProgress] receives cumulative bytes received
  /// and the total artifact size in bytes. Cancelling [cancelToken] aborts the
  /// transfer, keeps the `.part` file for later resume, and returns
  /// [AppUpdateCancelled].
  Future<Either<AppUpdateError, String>> downloadArtifact(
    AppUpdateArtifact artifact, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final dir = Directory(_updatesDirPath());
      if (!dir.existsSync()) dir.createSync(recursive: true);

      final fileName = "update-${artifact.contentHash}.apk";
      final apkPath = p.join(dir.path, fileName);
      final apkFile = File(apkPath);
      if (apkFile.existsSync()) {
        final existingLength = apkFile.lengthSync();
        if (existingLength == artifact.size) {
          final verifyResult = await verifyArtifact(apkFile.path, artifact.contentHash);
          if (verifyResult.isRight()) {
            onProgress?.call(artifact.size, artifact.size);
            return Right(apkFile.path);
          }
        }
        apkFile.deleteSync();
      }

      final tempPath = "$apkPath.part";
      final tempFile = File(tempPath);

      var resumedBytes = 0;
      if (tempFile.existsSync()) {
        final partialLength = tempFile.lengthSync();
        if (partialLength > artifact.size) {
          // Cannot belong to this artifact; start over.
          tempFile.deleteSync();
        } else if (partialLength == artifact.size) {
          // Transfer completed but the rename was interrupted.
          tempFile.renameSync(apkFile.path);
          final verifyResult = await verifyArtifact(apkFile.path, artifact.contentHash);
          if (verifyResult.isRight()) {
            onProgress?.call(artifact.size, artifact.size);
            return Right(apkFile.path);
          }
          apkFile.deleteSync();
        } else {
          resumedBytes = partialLength;
        }
      }

      final dio = dioFactory();
      final uri = remoteCatalogService.blobUri(
        RepoHash.hashIdent(artifact.identifier),
        artifact.contentHash,
      );

      IOSink? sink;
      try {
        Future<Response<ResponseBody>> request({int? rangeStart}) => dio.getUri<ResponseBody>(
          uri,
          options: Options(
            responseType: ResponseType.stream,
            headers: <String, dynamic>{
              "Accept-Encoding": "identity",
              if (rangeStart != null) "Range": "bytes=$rangeStart-",
            },
            followRedirects: true,
            validateStatus: (status) => status != null && status >= 200 && status < 300,
          ),
          cancelToken: cancelToken,
        );

        var response = await request(rangeStart: resumedBytes > 0 ? resumedBytes : null);
        var appending = resumedBytes > 0 && response.statusCode == 206;
        final rangeStart = _contentRangeStart(response.headers.value("content-range"));
        if (appending && rangeStart != resumedBytes) {
          appending = false;
          response = await request();
        }

        final body = response.data;
        if (body == null) {
          warning("App update download returned no data for ${artifact.contentHash}");
          return Left(
            AppUpdateFailure(Errors.appUpdateDownloadFailed(statusCode: response.statusCode)),
          );
        }
        var received = appending ? resumedBytes : 0;
        sink = tempFile.openWrite(mode: appending ? FileMode.append : FileMode.write);
        onProgress?.call(received, artifact.size);

        try {
          await for (final chunk in body.stream) {
            sink.add(chunk);
            received += chunk.length;
            onProgress?.call(received, artifact.size);
          }
        } finally {
          await sink.flush();
          await sink.close();
          sink = null;
        }

        if (received != artifact.size) {
          warning("App update download incomplete: expected ${artifact.size} bytes, got $received");
          return Left(
            AppUpdateFailure(
              Errors.appUpdateDownloadIncomplete(
                expectedBytes: artifact.size,
                receivedBytes: received,
              ),
            ),
          );
        }

        tempFile.renameSync(apkFile.path);

        final verifyResult = await verifyArtifact(apkFile.path, artifact.contentHash);
        if (verifyResult.isLeft()) apkFile.deleteSync();
        return verifyResult.mapLeft(AppUpdateFailure.new).map((_) => apkFile.path);
      } finally {
        if (sink != null) await sink.close();
        dio.close();
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) return const Left(AppUpdateCancelled());
      if (_isNetworkUnavailable(e)) {
        warning("App update download failed (network unavailable): $e");
        return Left(AppUpdateFailure(Errors.networkUnavailable()));
      }
      warning("App update download failed: $e");
      final serverError = ErrorInfo.tryParse(e.response?.data);
      return Left(
        AppUpdateFailure(
          serverError ??
              (e.type == DioExceptionType.unknown
                  ? Errors.unexpected()
                  : Errors.appUpdateDownloadFailed(statusCode: e.response?.statusCode)),
        ),
      );
    } on FileSystemException catch (e) {
      warning("App update download storage failure: $e");
      return Left(AppUpdateFailure(Errors.appUpdateDownloadStorage()));
    } on ErrorInfo catch (e) {
      return Left(AppUpdateFailure(e));
    } on AppUpdateError catch (e) {
      return Left(e);
    } on Object catch (e, stackTrace) {
      error("App update download unexpected failure: $e", stackTrace: stackTrace);
      return Left(AppUpdateFailure(Errors.unexpected()));
    }
  }

  /// Verifies that the file at [apkPath] matches [expectedContentHash].
  Future<Either<ErrorInfo, Unit>> verifyArtifact(String apkPath, String expectedContentHash) async {
    try {
      return await _verifyApk(apkPath, expectedContentHash);
    } on ErrorInfo catch (e) {
      return Left(e);
    } on FileSystemException catch (e) {
      warning("App update verification read failed: $e");
      return Left(Errors.appUpdateVerificationReadFailed());
    } on Object catch (e, stackTrace) {
      error("App update verification unexpected failure: $e", stackTrace: stackTrace);
      return Left(Errors.unexpected());
    }
  }

  /// Returns whether the app can request package install permissions.
  Future<bool> canInstall() => platform.canRequestPackageInstalls();

  /// Opens Android settings so the user can grant install permission.
  Future<Either<ErrorInfo, Unit>> openInstallPermissionSettings() async {
    try {
      await platform.openInstallPermissionSettings();
      return const Right(unit);
    } on ErrorInfo catch (e) {
      return Left(e);
    } on PlatformException catch (e) {
      warning("App update could not open install permission settings: $e");
      return Left(Errors.appUpdateOpenSettingsFailed());
    } on Object catch (e, stackTrace) {
      error("App update settings unexpected failure: $e", stackTrace: stackTrace);
      return Left(Errors.unexpected());
    }
  }

  /// Launches the Android package installer for [apkPath].
  Future<Either<ErrorInfo, Unit>> install(String apkPath) async {
    try {
      final allowed = await platform.canRequestPackageInstalls();
      if (!allowed) {
        return Left(Errors.appUpdateInstallPermission());
      }
      await platform.installApk(apkPath);
      return const Right(unit);
    } on ErrorInfo catch (e) {
      return Left(e);
    } on PlatformException catch (e) {
      warning("App update install failed (${e.code}): ${e.message}");
      return Left(Errors.appUpdateInstallFailed(code: e.code));
    } on Object catch (e, stackTrace) {
      error("App update install unexpected failure: $e", stackTrace: stackTrace);
      return Left(Errors.unexpected());
    }
  }

  /// Deletes all downloaded update APKs from cache.
  void clearCache() {
    final dir = Directory(_updatesDirPath());
    if (!dir.existsSync()) return;
    for (final entity in dir.listSync()) {
      try {
        entity.deleteSync(recursive: true);
      } on FileSystemException catch (e) {
        warning("Failed to delete update cache entry ${entity.path}: ${e.message}");
      }
    }
  }

  Future<Either<ErrorInfo, Unit>> _verifyApk(String apkPath, String expectedHash) async {
    final file = File(apkPath);
    if (!file.existsSync()) {
      warning("App update artifact missing at $apkPath");
      return Left(Errors.appUpdateArtifactMissing());
    }

    final output = AccumulatorSink<Digest>();
    final input = sha256.startChunkedConversion(output);
    await for (final chunk in file.openRead()) {
      input.add(chunk);
    }
    input.close();
    final actual = output.events.single.toString();
    if (actual != expectedHash) {
      warning("App update hash mismatch: expected $expectedHash, got $actual");
      return Left(
        Errors.appUpdateVerificationFailed(expectedHash: expectedHash, actualHash: actual),
      );
    }
    return const Right(unit);
  }

  String _updatesDirPath() => p.join(PathProvider.cacheResourcesPath, "updates");
}

class _DefaultPlatform extends AppUpdatePlatform {
  const _DefaultPlatform()
    : _channel = const MethodChannel("dev.efa_tech.eve_fit_assistant/installer");

  final MethodChannel _channel;

  @override
  Future<List<String>> getSupportedAbis() async {
    if (!Platform.isAndroid) return <String>[];
    final result = await _channel.invokeMethod<List<dynamic>>("getSupportedAbis");
    return result?.cast<String>() ?? <String>[];
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid) return false;
    final result = await _channel.invokeMethod<bool>("canRequestPackageInstalls");
    return result ?? false;
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>("openInstallPermissionSettings");
  }

  @override
  Future<void> installApk(String apkPath) async {
    if (!Platform.isAndroid) {
      throw PlatformException(code: "UNSUPPORTED_PLATFORM", message: "APK install is Android-only");
    }
    await _channel.invokeMethod<void>("installApk", <String, dynamic>{"path": apkPath});
  }
}

Dio _createDownloadDio() {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 10),
      headers: <String, dynamic>{"Accept-Encoding": "identity"},
    ),
  );
  configureSystemProxy(dio);
  return dio;
}

class _AbiCandidate {
  _AbiCandidate({required this.abi, required this.variant, required this.artifact});

  final String abi;
  final String variant;
  final AndroidArtifactVariant artifact;
}

class OptionalMethodChannel extends MethodChannel {
  const OptionalMethodChannel(super.name);

  @override
  Future<T?> invokeMethod<T>(String method, [Object? arguments]) async {
    try {
      return await super.invokeMethod<T>(method, arguments);
    } on MissingPluginException catch (_) {
      return null;
    }
  }
}
