@TestOn("vm")
library;

import "dart:io";

import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/efa_platform_client.dart";
import "package:eve_fit_assistant/config/locale.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/features/fit_io/share_dialog.dart";
import "package:eve_fit_assistant/features/fit_io/share_operation.dart";
import "package:eve_fit_assistant/features/fit_io/snapshot_upload_api.dart";
import "package:eve_fit_assistant/features/fit_io/upload_request.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";

import "../../test_helpers.dart";

FitStorage _makeFit() => FitStorage(
  metadata: const FitMetadata(
    fitId: "test-fit-1",
    shipTypeId: 12017,
    name: "Test Fit",
    lastModified: 0,
    description: "",
    checkoutRef: CheckoutRef(checkoutId: "checkout-abc", serverId: "Serenity"),
  ),
  body: const FitStorageBody(
    shipTypeId: 12017,
    characterId: "predefined_all_5",
    damageProfile: FitDamageProfile(em: 0.25, explosive: 0.25, kinetic: 0.25, thermal: 0.25),
    slots: FitStorageSlots(
      high: IList.empty(),
      medium: IList.empty(),
      low: IList.empty(),
      rig: IList.empty(),
      subsystem: IList.empty(),
      service: IList.empty(),
      tacticalMode: None(),
    ),
    drones: IList.empty(),
    fighters: IList.empty(),
    implants: IList.empty(),
    boosters: IList.empty(),
  ),
  dynamicRegistry: const FitDynamicRegistry(dynamicItems: IMap.empty()),
);

const _postUrl = "https://platform.efa-tech.dev/post/11111111-1111-4111-8111-111111111111";

void main() {
  final clipboardWrites = <String>[];
  final launchedUrls = <Uri>[];

  // Failure paths log through the global logger; initialize it once (it is
  // `late final`) with a throwaway file target.
  setUpAll(() {
    GlobalLogger.init(
      Directory.systemTemp.createTempSync("efa-share-dialog-test").path,
      enableDebugLog: false,
    );
  });

  setUp(() {
    clipboardWrites.clear();
    launchedUrls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == "Clipboard.setData") {
          clipboardWrites.add((call.arguments as Map)["text"] as String);
        }
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  Widget buildDialog(FitStorage fit, {FitSnapshotUploadFn? uploadFn}) => ProviderScope(
    overrides: [
      appSettingServiceProvider.overrideWithValue(
        const AppSetting(
          locale: Locale.zh,
          enableDebugLog: false,
          shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
          showCheckoutImpactWarnings: true,
          typeListReturnBehavior: TypeListReturnBehavior.previousPage,
          developerMode: false,
        ),
      ),
      fitSnapshotUploadFnProvider.overrideWithValue(
        uploadFn ??
            (ref, {required fitId, required fit, allowLatestSnapshotFallback = false}) async =>
                const FitPostSubmitResult(
                  postId: "11111111-1111-4111-8111-111111111111",
                  fitHash: "0123456789abcdef0123456789abcdef",
                  alreadyExisted: false,
                  postUrl: _postUrl,
                  origin: platformApiProductionOrigin,
                ),
      ),
      fitShareUrlLauncherProvider.overrideWithValue((uri) async {
        launchedUrls.add(uri);
        return true;
      }),
    ],
    child: testApp(
      Scaffold(
        body: FitShareDialog(fitId: fit.metadata.fitId, initialFit: fit),
      ),
    ),
  );

  testWidgets("renders the fit name and the share description", (tester) async {
    await tester.pumpWidget(buildDialog(_makeFit()));
    await tester.pumpAndSettle();

    expect(find.text("分享配置"), findsOneWidget);
    expect(find.text("Test Fit"), findsOneWidget);
    expect(find.text("将该配置发布到平台。"), findsOneWidget);
    expect(find.text("分享"), findsOneWidget);
  });

  testWidgets("share uploads without jumping and offers copy/open actions", (tester) async {
    await tester.pumpWidget(buildDialog(_makeFit()));
    await tester.pumpAndSettle();

    await tester.tap(find.text("分享"));
    await tester.pumpAndSettle();

    // Success view; the share operation does not open the post page
    // automatically because the site may still be processing the upload.
    expect(find.text("配置已发布至平台，帖子页面可能需要片刻才能访问。"), findsOneWidget);
    expect(launchedUrls, isEmpty);

    await tester.tap(find.text("查看帖子"));
    await tester.pumpAndSettle();
    expect(launchedUrls, [Uri.parse(_postUrl)]);

    await tester.tap(find.text("复制链接"));
    await tester.pumpAndSettle();
    expect(clipboardWrites, [_postUrl]);
  });

  testWidgets("reports an existing fit without a second upload", (tester) async {
    await tester.pumpWidget(
      buildDialog(
        _makeFit(),
        uploadFn:
            (ref, {required fitId, required fit, allowLatestSnapshotFallback = false}) async =>
                const FitPostSubmitResult(
                  postId: "11111111-1111-4111-8111-111111111111",
                  fitHash: "0123456789abcdef0123456789abcdef",
                  alreadyExisted: true,
                  postUrl: _postUrl,
                  origin: platformApiProductionOrigin,
                ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("分享"));
    await tester.pumpAndSettle();

    expect(find.text("平台已存在相同配置。"), findsOneWidget);
  });

  testWidgets("shows the registered inline error when the platform rejects the fit", (
    tester,
  ) async {
    await tester.pumpWidget(
      buildDialog(
        _makeFit(),
        uploadFn:
            (ref, {required fitId, required fit, allowLatestSnapshotFallback = false}) async =>
                throw FitUploadException(
                  Errors.platformAccountPermissionDenied(action: "post:create"),
                ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("分享"));
    await tester.pumpAndSettle();

    expect(find.text("[E30013] 您的账户没有执行此操作所需的权限。"), findsOneWidget);
    expect(launchedUrls, isEmpty);
    // The dialog stays on the ready view so the user can retry.
    expect(find.text("分享"), findsOneWidget);
  });

  testWidgets("offers the server-snapshot fallback and shares with consent", (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      buildDialog(
        _makeFit(),
        uploadFn: (ref, {required fitId, required fit, allowLatestSnapshotFallback = false}) async {
          calls++;
          if (!allowLatestSnapshotFallback) {
            throw const FitUploadException(
              ErrorInfo(
                id: ErrorIds.platformFitStorageSnapshotIncomplete,
                tag: "platform.fit-storage.snapshot-incomplete",
                attributes: {
                  "server_id": "Serenity",
                  "snapshot_hash": "hash",
                  "latest_snapshot_hash": "aa11",
                },
              ),
              legacyCode: "snapshot_incomplete",
              legacyMessage: "snapshot not registered: Serenity/hash",
            );
          }
          return const FitPostSubmitResult(
            postId: "11111111-1111-4111-8111-111111111111",
            fitHash: "0123456789abcdef0123456789abcdef",
            alreadyExisted: false,
            postUrl: _postUrl,
            origin: platformApiProductionOrigin,
            snapshotHash: "aa11",
            snapshotFallback: true,
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("分享"));
    await tester.pumpAndSettle();

    // The rejection becomes a consent prompt, not an error.
    expect(find.textContaining("平台尚未收录你当前的数据快照"), findsOneWidget);
    expect(find.text("使用服务器快照"), findsOneWidget);
    expect(find.text("平台尚未收录当前数据快照，请稍后重试。"), findsNothing);
    expect(calls, 1);

    await tester.tap(find.text("使用服务器快照"));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text("配置已发布至平台，帖子页面可能需要片刻才能访问。"), findsOneWidget);
    // The consented fallback is acknowledged on the result view.
    expect(find.textContaining("已使用平台的最新数据快照计算"), findsOneWidget);
  });

  testWidgets("keeps the error when the platform has no fallback candidate", (tester) async {
    await tester.pumpWidget(
      buildDialog(
        _makeFit(),
        uploadFn:
            (ref, {required fitId, required fit, allowLatestSnapshotFallback = false}) async =>
                throw const FitUploadException(
                  ErrorInfo(
                    id: ErrorIds.platformFitStorageSnapshotIncomplete,
                    tag: "platform.fit-storage.snapshot-incomplete",
                  ),
                ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("分享"));
    await tester.pumpAndSettle();

    expect(find.text("[E32004] 平台暂未提供请求的游戏数据快照。请稍后重试或选择其他快照。"), findsOneWidget);
    expect(find.text("使用服务器快照"), findsNothing);
  });

  testWidgets("a repeated snapshot-incomplete after consent stays an error", (tester) async {
    await tester.pumpWidget(
      buildDialog(
        _makeFit(),
        uploadFn:
            (ref, {required fitId, required fit, allowLatestSnapshotFallback = false}) async =>
                throw const FitUploadException(
                  ErrorInfo(
                    id: ErrorIds.platformFitStorageSnapshotIncomplete,
                    tag: "platform.fit-storage.snapshot-incomplete",
                    attributes: {"latest_snapshot_hash": "aa11"},
                  ),
                ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("分享"));
    await tester.pumpAndSettle();
    // First rejection becomes the consent prompt, not an error.
    expect(find.text("使用服务器快照"), findsOneWidget);
    expect(find.textContaining("[E32004]"), findsNothing);

    await tester.tap(find.text("使用服务器快照"));
    await tester.pumpAndSettle();

    // The repeated rejection (still carrying a candidate) renders as an
    // inline error instead of re-offering the consent silently.
    expect(find.textContaining("[E32004]"), findsOneWidget);
  });

  testWidgets("shows the registered load failure when the fit cannot be read", (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingServiceProvider.overrideWithValue(
            const AppSetting(
              locale: Locale.zh,
              enableDebugLog: false,
              shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
              showCheckoutImpactWarnings: true,
              typeListReturnBehavior: TypeListReturnBehavior.previousPage,
              developerMode: false,
            ),
          ),
          fitsDocStoreProvider.overrideWithValue(_ThrowingDocStore()),
        ],
        child: testApp(const Scaffold(body: FitShareDialog(fitId: "missing-fit"))),
      ),
    );
    await tester.pumpAndSettle();

    // 12102's bindings land with the centralized registry generation; the
    // identity block is stable either way.
    await tester.tap(find.text("错误详情"));
    await tester.pumpAndSettle();
    expect(find.textContaining("ErrorID 12102"), findsOneWidget);
    expect(find.textContaining("fit.share.load-failed"), findsOneWidget);
  });
}

class _ThrowingDocStore implements DocStore {
  @override
  Future<void> init() async {}

  @override
  Future<String?> read(String key) async => throw StateError("disk unreadable");

  @override
  Future<bool> exists(String key) async => false;

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<List<String>> keys() async => [];
}
