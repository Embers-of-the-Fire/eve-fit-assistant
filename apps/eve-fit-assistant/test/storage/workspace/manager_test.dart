@TestOn("vm")
library;

import "dart:convert";
import "dart:io";

import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "../fs/memory_doc_store.dart";

void main() {
  late MemoryDocStore store;
  late ProviderContainer container;
  late Directory temp;

  setUpAll(() {
    temp = Directory.systemTemp.createTempSync("efa_workspace_test_");
    GlobalLogger.init(temp.path, enableDebugLog: false);
  });

  tearDownAll(() => temp.deleteSync(recursive: true));

  setUp(() async {
    store = MemoryDocStore();
    container = ProviderContainer.test(
      overrides: [workspaceStoreProvider.overrideWithValue(store)],
    );
    await container.read(workspaceManagerProvider.notifier).ready;
  });

  tearDown(() => container.dispose());

  test("all target kinds survive JSON round trips", () {
    const targets = <WorkspaceTarget>[
      WorkspaceToolTarget(WorkspaceArea.market),
      WorkspaceFitTarget("fit-1"),
      WorkspaceItemTarget(587),
      WorkspaceMarketTarget(typeId: 603, regionId: 10000002, side: WorkspaceOrderSide.sell),
      WorkspaceRouteTarget(originId: 30000142, destinationId: 30002663),
      WorkspaceConversationTarget("chat-1"),
      WorkspaceCommunityTarget(),
      WorkspaceCommunityTarget("post-1"),
    ];
    for (final target in targets) {
      final decoded = WorkspaceTarget.fromJson(target.toJson());
      expect(decoded.key, target.key);
      expect(decoded.area, target.area);
      expect(decoded.toJson(), target.toJson());
    }
  });

  test("specific activity supersedes a bare tool visit and reopens move to the front", () async {
    final manager = container.read(workspaceManagerProvider.notifier);
    final start = DateTime.utc(2027, 1, 1, 12);
    await manager.recordOpen(
      const WorkspaceToolTarget(WorkspaceArea.items),
      title: "Item database",
    );
    await manager.recordOpen(
      const WorkspaceItemTarget(587),
      title: "Rifter",
      timestamp: start.add(const Duration(minutes: 1)),
    );
    expect(container.read(workspaceManagerProvider).activities, hasLength(1));
    expect(container.read(workspaceManagerProvider).activities.single.target.key, "item:587");

    await manager.recordOpen(
      const WorkspaceMarketTarget(typeId: 603, regionId: 10000002, side: WorkspaceOrderSide.sell),
      title: "Merlin sell orders",
      timestamp: start.add(const Duration(minutes: 2)),
    );
    await manager.recordOpen(
      const WorkspaceItemTarget(587),
      title: "Rifter",
      timestamp: start.add(const Duration(minutes: 3)),
    );
    await manager.synced;

    final reloaded = ProviderContainer.test(
      overrides: [workspaceStoreProvider.overrideWithValue(store)],
    );
    addTearDown(reloaded.dispose);
    await reloaded.read(workspaceManagerProvider.notifier).ready;
    final activities = reloaded.read(workspaceManagerProvider).activities;
    expect(activities.map((entry) => entry.target.key), ["item:587", "market:603:10000002:sell"]);
    expect(activities.first.openedAt, start.add(const Duration(minutes: 3)));
  });

  test("activity is bounded to fifty unique targets", () async {
    final manager = container.read(workspaceManagerProvider.notifier);
    final start = DateTime.utc(2027, 1, 1, 12);
    for (var id = 1; id <= 55; id++) {
      await manager.recordOpen(
        WorkspaceItemTarget(id),
        title: "Item $id",
        timestamp: start.add(Duration(minutes: id)),
      );
    }
    final activities = container.read(workspaceManagerProvider).activities;
    expect(activities, hasLength(50));
    expect(activities.first.target.key, "item:55");
    expect(activities.last.target.key, "item:6");

    await manager.recordOpen(
      const WorkspaceItemTarget(20),
      title: "Item 20",
      timestamp: start.add(const Duration(hours: 1)),
    );
    expect(container.read(workspaceManagerProvider).activities.first.target.key, "item:20");
    expect(container.read(workspaceManagerProvider).activities, hasLength(50));
  });

  test("a future document is preserved and never overwritten", () async {
    const future = '{"version":99,"activities":[],"future":true}';
    await store.write("workspace.json", future);
    final recovered = ProviderContainer.test(
      overrides: [workspaceStoreProvider.overrideWithValue(store)],
    );
    addTearDown(recovered.dispose);
    final manager = recovered.read(workspaceManagerProvider.notifier);
    await manager.ready;
    await manager.recordOpen(const WorkspaceItemTarget(587), title: "Rifter");
    await manager.synced;
    expect(recovered.read(workspaceManagerProvider).activities, isEmpty);
    expect(store.values["workspace.json"], future);
  });

  test("snapshot collections cannot be mutated outside the manager", () {
    final snapshot = container.read(workspaceManagerProvider);
    expect(
      () => snapshot.activities.add(
        WorkspaceActivity(
          target: const WorkspaceItemTarget(587),
          titleFallback: "Rifter",
          openedAt: DateTime.utc(2027),
        ),
      ),
      throwsUnsupportedError,
    );
  });

  test("malformed entries do not hide valid activity", () async {
    final validJson = WorkspaceActivity(
      target: const WorkspaceItemTarget(587),
      titleFallback: "Rifter",
      openedAt: DateTime.utc(2027),
    ).toJson();
    await store.write(
      "workspace.json",
      jsonEncode({
        "version": 1,
        "activities": [
          validJson,
          {
            "target": {"kind": "future"},
            "titleFallback": "Future",
          },
          {
            "target": {"kind": "item", "typeId": "wrong"},
            "titleFallback": "Broken",
          },
        ],
      }),
    );
    final recovered = ProviderContainer.test(
      overrides: [workspaceStoreProvider.overrideWithValue(store)],
    );
    addTearDown(recovered.dispose);
    await recovered.read(workspaceManagerProvider.notifier).ready;
    expect(recovered.read(workspaceManagerProvider).activities.single.target.key, "item:587");
  });
}
