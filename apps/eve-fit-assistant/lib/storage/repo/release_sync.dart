import "package:efa_error/efa_error.dart";
import "package:efa_proto/generation_pointer.pb.dart";
import "package:efa_proto/release_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/dio_factory.dart";
import "package:eve_fit_assistant/storage/repo/errors.dart";
import "package:eve_fit_assistant/storage/repo/models/remote_app_release.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:eve_fit_assistant/utils/version.dart";
import "package:fpdart/fpdart.dart";

/// Outcome of comparing the installed app version against the remote release
/// index.
sealed class ReleaseCheckStatus {
  const ReleaseCheckStatus();
}

/// The check could not be performed locally (remote content disabled, no
/// configured channel, or no cached release pointer).
class ReleaseCheckUnavailable extends ReleaseCheckStatus {
  const ReleaseCheckUnavailable();
}

/// The installed version matches the latest remote release.
class ReleaseCheckUpToDate extends ReleaseCheckStatus {
  const ReleaseCheckUpToDate();
}

/// The installed version is newer than the latest remote release. This is
/// unexpected (e.g. a dev build) but reported for transparency.
class ReleaseCheckAheadOfRemote extends ReleaseCheckStatus {
  const ReleaseCheckAheadOfRemote({required this.remoteVersion});

  final String remoteVersion;
}

/// A newer release is available on the remote.
class ReleaseCheckUpdateAvailable extends ReleaseCheckStatus {
  const ReleaseCheckUpdateAvailable({required this.release});

  final RemoteAppRelease release;
}

/// The remote release is newer by version but carries a lower build number
/// than the installed app. This happens on a testing→stable track switch
/// (e.g. a backport published after newer testing builds); Android would
/// refuse the install, so the release is informational only.
class ReleaseCheckDowngradeGuarded extends ReleaseCheckStatus {
  const ReleaseCheckDowngradeGuarded({required this.release});

  final RemoteAppRelease release;
}

/// Detects whether a newer app release is available against the remote
/// release index. Detection only — does not download or install artifacts.
class ReleaseSyncService {
  const ReleaseSyncService({
    required this.remoteCatalogService,
    this.currentVersionProvider = readFullAppVersion,
  });

  final RemoteCatalogService remoteCatalogService;
  final Future<String> Function() currentVersionProvider;

  /// Checks for a newer release starting from a [generationHash].
  ///
  /// Fetches the generation's release pointer, resolves the release snapshot
  /// hash, then delegates to [checkFromSnapshotHash].
  Future<Either<ErrorInfo, Option<RemoteAppRelease>>> check({
    required String generationHash,
  }) async {
    final resolved = await _resolveSnapshotHash(generationHash);
    return resolved.match(
      Left.new,
      (snapshotHash) => checkFromSnapshotHash(snapshotHash: snapshotHash),
    );
  }

  /// Checks for a newer release given an already-resolved release snapshot hash.
  Future<Either<ErrorInfo, Option<RemoteAppRelease>>> checkFromSnapshotHash({
    required String snapshotHash,
  }) async {
    final compared = await _compareWithRemote(snapshotHash: snapshotHash);
    return compared.map((result) {
      if (result.cmp == null || result.cmp! <= 0 || _isDowngradeGuarded(result)) {
        return const None();
      }
      return Some(
        RemoteAppRelease(
          releaseId: result.index.id,
          version: result.index.version,
          snapshotHash: snapshotHash,
          index: result.index,
        ),
      );
    });
  }

  /// Full status check starting from a [generationHash].
  ///
  /// Unlike [check], this distinguishes "up to date" from "installed version
  /// is newer than the remote release". When [ignoreBugfix] is true, a newer
  /// remote release that only changes the bugfix component (patch for 0.x,
  /// minor/patch from 1.0 onward) is reported as up to date.
  Future<Either<ErrorInfo, ReleaseCheckStatus>> checkStatus({
    required String generationHash,
    bool ignoreBugfix = false,
  }) async {
    final resolved = await _resolveSnapshotHash(generationHash);
    return resolved.match(
      Left.new,
      (snapshotHash) =>
          checkStatusFromSnapshotHash(snapshotHash: snapshotHash, ignoreBugfix: ignoreBugfix),
    );
  }

  /// Full status check given an already-resolved release snapshot hash.
  Future<Either<ErrorInfo, ReleaseCheckStatus>> checkStatusFromSnapshotHash({
    required String snapshotHash,
    bool ignoreBugfix = false,
  }) async {
    final compared = await _compareWithRemote(snapshotHash: snapshotHash);
    return compared.map((result) {
      final cmp = result.cmp;
      if (cmp == null || cmp == 0) return const ReleaseCheckUpToDate();
      if (cmp < 0) return ReleaseCheckAheadOfRemote(remoteVersion: result.index.version);
      if (ignoreBugfix &&
          isBugfixOnlyUpgrade(installed: result.installedVersion, remote: result.index.version)) {
        return const ReleaseCheckUpToDate();
      }
      final release = RemoteAppRelease(
        releaseId: result.index.id,
        version: result.index.version,
        snapshotHash: snapshotHash,
        index: result.index,
      );
      if (_isDowngradeGuarded(result)) return ReleaseCheckDowngradeGuarded(release: release);
      return ReleaseCheckUpdateAvailable(release: release);
    });
  }

  /// Resolves the release snapshot hash for [generationHash] by fetching its
  /// generation pointer.
  Future<Either<ErrorInfo, String>> _resolveSnapshotHash(String generationHash) async {
    final pointerResult = await remoteCatalogService.fetchGenerationPointer(generationHash);
    if (pointerResult.isLeft()) {
      return Left(_releaseCatalogError(pointerResult.getLeft().toNullable()!));
    }
    final GenerationPointer pointer;
    try {
      pointer = GenerationPointer.fromBuffer(pointerResult.getRight().toNullable()!);
    } catch (error, stackTrace) {
      warning("Invalid release pointer: $error", stackTrace: stackTrace);
      return const Left(RepoErrors.releaseIndexInvalid);
    }
    final snapshotHash = pointer.snapshotHash;
    if (snapshotHash.isEmpty) {
      return const Left(RepoErrors.releaseIndexInvalid);
    }
    return Right(snapshotHash);
  }

  /// Fetches the release index for [snapshotHash] and compares its version
  /// against the installed version.
  ///
  /// The comparison result follows the semantics of [_compareVersions] applied
  /// as `remote.compareTo(installed)`: positive when the remote is newer, zero
  /// when equal, negative when the installed version is newer, and `null` when
  /// the versions cannot be compared. An unparseable installed or remote
  /// version instead yields a registered release-metadata error.
  Future<
    Either<
      ErrorInfo,
      ({ReleaseIndex index, int? cmp, String installedVersion, int? installedBuild})
    >
  >
  _compareWithRemote({required String snapshotHash}) async {
    final indexResult = await remoteCatalogService.fetchReleaseIndex(snapshotHash);
    if (indexResult.isLeft()) {
      return Left(_releaseCatalogError(indexResult.getLeft().toNullable()!));
    }
    final ReleaseIndex index;
    try {
      index = ReleaseIndex.fromBuffer(indexResult.getRight().toNullable()!);
    } catch (error, stackTrace) {
      warning("Invalid release index: $error", stackTrace: stackTrace);
      return const Left(RepoErrors.releaseIndexInvalid);
    }

    final installedVersionRaw = await currentVersionProvider();
    final installedVersion = _stripBuildMetadata(installedVersionRaw);
    final installedBuild = _buildNumberOf(installedVersionRaw);

    if (!_isValidVersion(installedVersion)) {
      return const Left(RepoErrors.releaseIndexInvalid);
    }

    final remoteVersion = _stripBuildMetadata(index.version);
    if (!_isValidVersion(remoteVersion)) {
      return const Left(RepoErrors.releaseIndexInvalid);
    }

    final cmp = _compareVersions(remoteVersion, installedVersion);
    return Right((
      index: index,
      cmp: cmp,
      installedVersion: installedVersion,
      installedBuild: installedBuild,
    ));
  }

  /// Whether [result] describes a track-switch downgrade: the remote release
  /// is newer by version but its build number is lower than the installed
  /// one. Legacy indexes without the build field never trigger the guard.
  bool _isDowngradeGuarded(
    ({ReleaseIndex index, int? cmp, String installedVersion, int? installedBuild}) result,
  ) {
    if (result.cmp == null || result.cmp! <= 0) return false;
    final installedBuild = result.installedBuild;
    if (installedBuild == null) return false;
    return result.index.hasBuild() && result.index.build < installedBuild;
  }
}

// ── Version comparison helpers ───────────────────────────────────────────────

String _stripBuildMetadata(String version) {
  final plusIndex = version.indexOf("+");
  if (plusIndex == -1) return version;
  return version.substring(0, plusIndex);
}

int? _buildNumberOf(String fullVersion) {
  final plusIndex = fullVersion.indexOf("+");
  if (plusIndex == -1) return null;
  return int.tryParse(fullVersion.substring(plusIndex + 1));
}

bool _isValidVersion(String version) {
  final core = _stripVPrefix(version).split("-")[0].split(".");
  for (var i = 0; i < 3; i++) {
    final segment = i < core.length ? core[i] : "0";
    if (int.tryParse(segment) == null) return false;
  }
  return true;
}

int? _compareVersions(String a, String b) {
  final aStripped = _stripVPrefix(a);
  final bStripped = _stripVPrefix(b);

  final aParts = aStripped.split("-");
  final bParts = bStripped.split("-");

  final aCore = aParts[0].split(".").map(_parseInt).toList();
  final bCore = bParts[0].split(".").map(_parseInt).toList();

  for (var i = 0; i < 3; i++) {
    final aVal = i < aCore.length ? aCore[i] : 0;
    final bVal = i < bCore.length ? bCore[i] : 0;
    if (aVal == null || bVal == null) return null;
    final cmp = aVal.compareTo(bVal);
    if (cmp != 0) return cmp;
  }

  final aHasPre = aParts.length > 1;
  final bHasPre = bParts.length > 1;

  if (aHasPre && !bHasPre) return -1;
  if (!aHasPre && bHasPre) return 1;

  if (aHasPre && bHasPre) return _comparePrerelease(aParts.sublist(1), bParts.sublist(1));

  return 0;
}

int _comparePrerelease(List<String> aPre, List<String> bPre) {
  final aIds = aPre.join("-").split(".");
  final bIds = bPre.join("-").split(".");

  final len = aIds.length > bIds.length ? aIds.length : bIds.length;
  for (var i = 0; i < len; i++) {
    if (i >= aIds.length) return -1;
    if (i >= bIds.length) return 1;

    final aNum = int.tryParse(aIds[i]);
    final bNum = int.tryParse(bIds[i]);

    if (aNum != null && bNum != null) {
      final cmp = aNum.compareTo(bNum);
      if (cmp != 0) return cmp;
    } else if (aNum != null) {
      return -1;
    } else if (bNum != null) {
      return 1;
    } else {
      final cmp = aIds[i].compareTo(bIds[i]);
      if (cmp != 0) return cmp;
    }
  }

  return 0;
}

String _stripVPrefix(String version) {
  if (version.toLowerCase().startsWith("v")) return version.substring(1);
  return version;
}

int? _parseInt(String s) => int.tryParse(s);

ErrorInfo _releaseCatalogError(CatalogError error) => error.error;
