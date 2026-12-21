@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:efa_proto/resource_index.pb.dart";
import "package:eve_fit_assistant/config/locale.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/pages/setting/data/checkout_management.dart";
import "package:eve_fit_assistant/storage/repo/assets.dart";
import "package:eve_fit_assistant/storage/repo/batch_data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/channel_service.dart";
import "package:eve_fit_assistant/storage/repo/checkout_registry_service.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_registry.dart";
import "package:eve_fit_assistant/storage/repo/paths.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";
import "package:mocktail/mocktail.dart";

import "../../../test_helpers.dart";

class MockAssetStore extends Mock implements AssetStore {}

class MockChannelService extends Mock implements ChannelService {}

late MockAssetStore _assetStore;
late MockChannelService _channelService;
late CheckoutRegistryService _seededRegistryService;

void _useWideLayout(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

AppSetting _testAppSetting({RemoteContentSetting? remoteContent}) => AppSetting(
  locale: Locale.zh,
  enableDebugLog: false,
  shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
  showCheckoutImpactWarnings: true,
  typeListReturnBehavior: TypeListReturnBehavior.previousPage,
  developerMode: false,
  remoteContent: remoteContent ?? const RemoteContentSetting(),
);

CheckoutRegistry _testRegistry({String activeId = "checkout-1", int count = 1}) {
  final checkouts = IMap<String, CheckoutRegistryEntry>({
    for (var i = 1; i <= count; i++)
      "checkout-$i": CheckoutRegistryEntry(
        channel: "testing",
        serverId: "tq",
        resourceSnapshotHash: "hash${i}abc123",
        name: IMap(const {"zh": "测试服务器", "en": "Test Server"}),
        createdAt: "2025-01-01T00:00:00Z",
      ),
  });
  return CheckoutRegistry(schemaVersion: 1, activeCheckoutId: activeId, checkouts: checkouts);
}

Future<void> _pumpPage(
  WidgetTester tester, {
  CheckoutRegistry? registry,
  bool withChannelService = false,
  BatchDataUpdateStatus updateStatus = const BatchDataUpdateStatus.unknown(),
}) async {
  _seededRegistryService = CheckoutRegistryService.seeded(
    registry ?? const CheckoutRegistry(schemaVersion: 1),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingServiceProvider.overrideWithValue(_testAppSetting()),
        assetStoreProvider.overrideWith((_) => _assetStore),
        checkoutRegistryServiceProvider.overrideWith((_) => _seededRegistryService),
        batchDataUpdateControllerProvider.overrideWithValue(updateStatus),
        if (withChannelService) channelServiceProvider.overrideWith((_) => _channelService),
      ],
      child: testApp(const CheckoutManagementPage()),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  late Directory tempDir;

  setUp(() {
    registerFallbackValue("");
    tempDir = Directory.systemTemp.createTempSync("efa_checkout_mgmt_test_");
    PathProvider.documentsPath = tempDir.path;
    PathProvider.appSupportPath = tempDir.path;

    _assetStore = MockAssetStore();
    when(() => _assetStore.readResourceIndex(any())).thenAnswer((_) async => const None());

    _channelService = MockChannelService();
    when(
      () => _channelService.readGenerationResources(any()),
    ).thenAnswer((_) async => const None());
    when(() => _channelService.readServerIndex(any())).thenAnswer((_) async => const None());
    when(() => _channelService.localGenerationHash(any())).thenAnswer((_) async => null);
  });

  tearDown(() {
    try {
      tempDir.deleteSync(recursive: true);
    } on FileSystemException {
      // best-effort cleanup
    }
  });

  testWidgets("shows empty state when no checkouts", (tester) async {
    await _pumpPage(tester);

    expect(find.text("尚未安装数据版本"), findsOneWidget);
    expect(find.text("创建数据版本"), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets("compact list shows active state and checkout metadata", (tester) async {
    await _pumpPage(tester, registry: _testRegistry());

    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text("当前"), findsOneWidget);
    expect(find.text("测试服务器"), findsOneWidget);
    expect(find.textContaining("testing"), findsOneWidget);
    expect(find.textContaining("tq"), findsOneWidget);
  });

  testWidgets("wide workspace selects checkouts and keeps panels at equal height", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry(activeId: "checkout-2", count: 2));

    final master = find.byKey(const ValueKey("checkout-master-panel"));
    final detail = find.byKey(const ValueKey("checkout-detail-panel"));
    expect(master, findsOneWidget);
    expect(detail, findsOneWidget);
    expect(tester.getSize(master).height, tester.getSize(detail).height);
    expect(find.byKey(const ValueKey("wide-details-checkout-2")), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("checkout-row-checkout-1")));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const ValueKey("wide-details-checkout-1")), findsOneWidget);
    expect(find.text("未激活"), findsOneWidget);
  });

  testWidgets("wide checkout list fills the panel and scrolls internally", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry(count: 12));

    final list = find.byKey(const ValueKey("checkout-list"));
    expect(list, findsOneWidget);
    expect(find.byKey(const ValueKey("checkout-row-checkout-12")), findsNothing);
    expect(tester.getSize(list).height, greaterThan(100));

    await tester.drag(list, const Offset(0, -1200));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("checkout-row-checkout-12")), findsOneWidget);
    expect(find.text("12 个已安装版本"), findsOneWidget);
  });

  testWidgets("wide search filters the list without replacing the selected detail", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry(count: 3));

    await tester.enterText(find.byType(TextField), "no matching checkout");
    await tester.pump();

    expect(find.text("没有匹配的数据版本"), findsOneWidget);
    expect(find.byKey(const ValueKey("wide-details-checkout-1")), findsOneWidget);
  });

  testWidgets("compact rows open a dedicated detail view and return to the list", (tester) async {
    await _pumpPage(tester, registry: _testRegistry(activeId: "checkout-2", count: 2));

    await tester.tap(find.byKey(const ValueKey("mobile-checkout-checkout-1")));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("compact-details-checkout-1")), findsOneWidget);
    expect(find.text("未激活"), findsOneWidget);
    expect(find.text("激活"), findsOneWidget);
    expect(find.text("检查更新"), findsOneWidget);
    expect(find.text("查看历史"), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("mobile-checkout-checkout-1")), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets("system back closes compact details before leaving the route", (tester) async {
    await _pumpPage(tester, registry: _testRegistry(count: 2));
    final context = tester.element(find.byType(CheckoutManagementPage));
    final route = ModalRoute.of(context)!;

    await tester.tap(find.byKey(const ValueKey("mobile-checkout-checkout-1")));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("compact-details-checkout-1")), findsOneWidget);
    expect(route.popDisposition, RoutePopDisposition.doNotPop);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(CheckoutManagementPage), findsOneWidget);
    expect(find.byKey(const ValueKey("compact-details-checkout-1")), findsNothing);
    expect(find.byKey(const ValueKey("mobile-checkout-checkout-1")), findsOneWidget);
    expect(route.popDisposition, RoutePopDisposition.bubble);
  });

  testWidgets("disables delete for the only active checkout", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry());

    final delete = tester.widget<TextButton>(find.byKey(const ValueKey("checkout-delete-button")));
    expect(delete.onPressed, isNull);
  });

  testWidgets("create checkout button opens the creation sheet", (tester) async {
    await _pumpPage(tester, withChannelService: true);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text("创建数据版本"), findsNWidgets(2));
  });

  testWidgets("shows N/A when checkout storage metadata is unavailable", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry());
    await tester.pumpAndSettle();

    expect(find.text("N/A"), findsWidgets);
  });

  testWidgets("renders loaded storage details in the wide workspace", (tester) async {
    _useWideLayout(tester);
    when(
      () => _assetStore.readResourceIndex(any()),
    ).thenAnswer((_) async => Some(ResourceIndex()..schemaVersion = 1));
    await _pumpPage(tester, registry: _testRegistry());
    await tester.pumpAndSettle();

    expect(find.text("0 B"), findsOneWidget);
    expect(find.text("0%"), findsOneWidget);
    expect(find.byKey(const ValueKey("checkout-detail-scroll")), findsOneWidget);
  });

  testWidgets("compact storage details fit a 360 pixel viewport", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    when(
      () => _assetStore.readResourceIndex(any()),
    ).thenAnswer((_) async => Some(ResourceIndex()..schemaVersion = 1));
    await _pumpPage(tester, registry: _testRegistry());

    await tester.tap(find.byKey(const ValueKey("mobile-checkout-checkout-1")));
    await tester.pumpAndSettle();

    expect(find.text("0 B"), findsOneWidget);
    expect(find.byKey(const ValueKey("compact-detail-scroll")), findsOneWidget);
  });

  testWidgets("shows multiple compact rows with only one active indicator", (tester) async {
    await _pumpPage(tester, registry: _testRegistry(count: 3));

    expect(find.text("测试服务器"), findsNWidgets(3));
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets("existing update state produces a badge and update primary action", (tester) async {
    await _pumpPage(
      tester,
      registry: _testRegistry(count: 2),
      updateStatus: const BatchDataUpdateStatus.available({"checkout-2": "new-hash"}),
    );

    expect(find.text("有更新"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("mobile-checkout-checkout-2")));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("checkout-primary-action")), findsOneWidget);
    expect(find.text("更新"), findsOneWidget);
    expect(find.text("激活"), findsOneWidget);
  });

  testWidgets("shows activate confirmation from the selected detail", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry(activeId: "checkout-2", count: 2));
    await tester.tap(find.byKey(const ValueKey("checkout-row-checkout-1")));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey("checkout-primary-action")));
    await tester.pumpAndSettle();

    expect(find.text("激活数据版本"), findsOneWidget);
    expect(find.textContaining("测试服务器"), findsWidgets);
  });

  testWidgets("shows delete confirmation from the selected detail", (tester) async {
    _useWideLayout(tester);
    await _pumpPage(tester, registry: _testRegistry(activeId: "checkout-2", count: 2));
    await tester.tap(find.byKey(const ValueKey("checkout-row-checkout-1")));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey("checkout-delete-button")));
    await tester.pumpAndSettle();

    expect(find.text("删除数据版本"), findsOneWidget);
    await tester.tap(find.text("取消"));
    await tester.pumpAndSettle();
    expect(find.text("删除数据版本"), findsNothing);
  });
}
