import "dart:async";
import "dart:math" show min;

import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_proto/generation_resources.pb.dart";
import "package:efa_proto/server_index.pb.dart";
import "package:eve_fit_assistant/components/dialog/confirm_dialog.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/error/error_details.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/setting/data/data_update_dialog.dart";
import "package:eve_fit_assistant/storage/repo/batch_data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/checkout_provisioner.dart";
import "package:eve_fit_assistant/storage/repo/data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/hash.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_registry.dart";
import "package:eve_fit_assistant/storage/repo/models/snapshot_meta.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/resource_resolution.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:fpdart/fpdart.dart";
import "package:intl/intl.dart";

part "checkout_workspace.dart";

typedef _CheckoutItem = ({
  String id,
  CheckoutRegistryEntry entry,
  String displayName,
  bool isActive,
  bool updateAvailable,
});

@RoutePage(name: "CheckoutManagementRoute")
class CheckoutManagementPage extends ConsumerStatefulWidget {
  const CheckoutManagementPage({super.key});

  @override
  ConsumerState<CheckoutManagementPage> createState() => _CheckoutManagementPageState();
}

class _CheckoutManagementPageState extends ConsumerState<CheckoutManagementPage> {
  final _searchController = TextEditingController();
  String _searchQuery = "";
  String? _selectedCheckoutId;
  bool _compactDetailOpen = false;

  String get _activeChannel => ref.read(appSettingServiceProvider).remoteContent.channel;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = EfaTokens.of(context);
    ref.watch(activeCheckoutWatchProvider);
    final registry = ref.read(checkoutRegistryServiceProvider).readRegistry();
    final checkouts = registry.match(
      () => const IMap<String, CheckoutRegistryEntry>.empty(),
      (r) => r.checkouts,
    );
    final activeId = registry.flatMap((r) => Option.fromNullable(r.activeCheckoutId)).toNullable();
    final availableUpdateIds = switch (ref.watch(batchDataUpdateControllerProvider)) {
      BatchDataUpdateStatusAvailable(:final newGenerationHashes) =>
        newGenerationHashes.keys.toSet(),
      _ => const <String>{},
    };
    final items = [
      for (final entry in checkouts.entries)
        (
          id: entry.key,
          entry: entry.value,
          displayName: _displayCheckoutName(context, entry.value),
          isActive: entry.key == activeId,
          updateAvailable: availableUpdateIds.contains(entry.key),
        ),
    ];
    final selectedId = items.isEmpty ? null : _resolveSelectedCheckout(items);
    final selectedItem = selectedId == null
        ? null
        : items.firstWhere((item) => item.id == selectedId);
    final compactDetail = !t.wide && _compactDetailOpen && selectedItem != null;

    return PopScope(
      canPop: !compactDetail,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !compactDetail) return;
        setState(() => _compactDetailOpen = false);
      },
      child: Layout(
        title: compactDetail ? selectedItem.displayName : l10n.checkoutManagementPageTitle,
        leading: compactDetail
            ? BackButton(onPressed: () => setState(() => _compactDetailOpen = false))
            : null,
        floatingActionButton: !t.wide && !_compactDetailOpen
            ? FloatingActionButton.extended(
                onPressed: _openCreateCheckoutSheet,
                icon: const Icon(Icons.add),
                label: Text(l10n.checkoutCreateButton),
              )
            : null,
        child: items.isEmpty
            ? _buildEmptyState(showCreate: t.wide)
            : t.wide
            ? _WideCheckoutWorkspace(
                items: items,
                selected: selectedItem!,
                searchController: _searchController,
                searchQuery: _searchQuery,
                onSearchChanged: (value) => setState(() => _searchQuery = value),
                onSelected: _selectCheckout,
                onCreate: _openCreateCheckoutSheet,
                onActivate: _activateCheckout,
                onUpdate: _updateCheckout,
                onHistory: _openHistory,
                onDelete: _deleteCheckout,
              )
            : compactDetail
            ? _CheckoutDetailsView(
                key: ValueKey("compact-details-${selectedItem.id}"),
                item: selectedItem,
                isOnlyActive: items.length <= 1 && selectedItem.isActive,
                compact: true,
                onActivate: _activateCheckout,
                onUpdate: _updateCheckout,
                onHistory: _openHistory,
                onDelete: _deleteCheckout,
              )
            : _CompactCheckoutList(
                items: items,
                selectedId: selectedId,
                onSelected: (id) => _selectCheckout(id, openDetails: true),
              ),
      ),
    );
  }

  String _resolveSelectedCheckout(List<_CheckoutItem> items) {
    final requested = _selectedCheckoutId;
    if (requested != null && items.any((item) => item.id == requested)) return requested;
    for (final item in items) {
      if (item.isActive) return item.id;
    }
    return items.first.id;
  }

  void _selectCheckout(String checkoutId, {bool openDetails = false}) {
    setState(() {
      _selectedCheckoutId = checkoutId;
      if (openDetails) _compactDetailOpen = true;
    });
  }

  Widget _buildEmptyState({required bool showCreate}) {
    final l10n = context.l10n;
    final theme = context.theme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              l10n.checkoutNoCheckoutsTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.checkoutNoCheckoutsHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (showCreate) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _openCreateCheckoutSheet,
                icon: const Icon(Icons.add),
                label: Text(l10n.checkoutCreateButton),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Operations ───────────────────────────────────────────────────────────────

  Future<void> _activateCheckout(String checkoutId, String displayName) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.checkoutActivateTitle,
      content: Text(l10n.checkoutActivateConfirm(name: displayName)),
    );
    if (!confirmed) return;

    try {
      await ref.read(checkoutRegistryServiceProvider).setActiveCheckout(checkoutId);
      await ref.read(repoStateProvider.notifier).initialize();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.checkoutActivateSuccess(name: displayName))));
      }
    } catch (e, stackTrace) {
      warning("Failed to activate checkout: $e", stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formatInlineError(Errors.unexpected(), locale: context.locale.languageCode),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _updateCheckout(String checkoutId) {
    final provider = checkoutUpdateControllerProvider(checkoutId);
    ref.read(provider);
    late final ProviderSubscription<DataUpdateStatus> sub;
    sub = ref.listenManual(provider, (_, _) {}, fireImmediately: true);

    unawaited(showCheckoutDataUpdateOperationDialog(context, ref, checkoutId));

    final controller = ref.read(provider.notifier);
    unawaited(
      controller.check().then((_) async {
        sub.close();
      }),
    );
  }

  Future<void> _deleteCheckout(
    String checkoutId,
    String displayName, {
    required bool isActive,
  }) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.checkoutDeleteTitle,
      content: Text(
        isActive
            ? l10n.checkoutDeleteConfirmActive(name: displayName)
            : l10n.checkoutDeleteConfirm(name: displayName),
      ),
    );
    if (!confirmed) return;

    try {
      await ref.read(repoServiceProvider).deleteCheckout(checkoutId);
      if (mounted && _selectedCheckoutId == checkoutId) {
        setState(() {
          _selectedCheckoutId = null;
          _compactDetailOpen = false;
        });
      }
      if (mounted) {
        try {
          await ref.read(repoStateProvider.notifier).initialize();
        } catch (_) {
          // initialization may fail if no checkouts remain; the SchemaGuard handles this
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.checkoutDeleteSuccess(name: displayName))));
      }
    } catch (e, stackTrace) {
      warning("Failed to delete checkout: $e", stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formatInlineError(Errors.unexpected(), locale: context.locale.languageCode),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _openHistory(String checkoutId) {
    unawaited(context.router.push(CheckoutHistoryRoute(checkoutId: checkoutId)));
  }

  // ── Create Checkout Sheet ────────────────────────────────────────────────────

  void _openCreateCheckoutSheet() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        barrierColor: Colors.black54,
        builder: (_) => DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (ctx, scrollController) => _CheckoutCreateSheet(
            scrollController: scrollController,
            activeChannel: _activeChannel,
          ),
        ),
      ),
    );
  }
}

// ── Create Checkout Sheet ──────────────────────────────────────────────────────

class _CheckoutCreateSheet extends ConsumerStatefulWidget {
  const _CheckoutCreateSheet({required this.scrollController, required this.activeChannel});

  final ScrollController scrollController;
  final String activeChannel;

  @override
  ConsumerState<_CheckoutCreateSheet> createState() => _CheckoutCreateSheetState();
}

class _CheckoutCreateSheetState extends ConsumerState<_CheckoutCreateSheet> {
  GenerationResources? _genResources;
  ServerIndex? _serverIndex;
  String? _generationHash;
  bool _syncing = false;
  ErrorInfo? _syncError;

  // Selected server
  String? _selectedServerId;
  String? _selectedSnapshotHash;
  ResourceSnapshotMeta? _selectedSnapshotMeta;
  bool _loadingMeta = false;
  ErrorInfo? _metaError;

  // Metadata cache: snapshotHash -> ResourceSnapshotMeta?
  final Map<String, ResourceSnapshotMeta?> _metaCache = {};

  @override
  void initState() {
    super.initState();
    unawaited(
      _readLocalGenData().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  Future<void> _readLocalGenData() async {
    final channelService = ref.read(channelServiceProvider);
    _genResources = (await channelService.readGenerationResources(
      widget.activeChannel,
    )).toNullable();
    _serverIndex = (await channelService.readServerIndex(widget.activeChannel)).toNullable();
    _generationHash = await channelService.localGenerationHash(widget.activeChannel);
  }

  bool get _hasGenData => _genResources != null && _genResources!.entries.isNotEmpty;

  ServerIndex_Entry? _findServerInfo(String serverId) {
    if (_serverIndex == null) return null;
    for (final s in _serverIndex!.servers) {
      if (s.serverId == serverId) return s;
    }
    return null;
  }

  String _serverDisplayName(String serverId) {
    final si = _findServerInfo(serverId);
    if (si == null) return serverId;
    final locale = Localizations.localeOf(context).languageCode;
    return si.name[locale] ?? si.name["en"] ?? serverId;
  }

  Future<void> _syncGeneration() async {
    setState(() {
      _syncing = true;
      _syncError = null;
    });
    try {
      final channelService = ref.read(channelServiceProvider);
      final syncResult = await channelService.syncChannelGeneration(widget.activeChannel);
      if (syncResult.isLeft()) {
        warning("Checkout setup generation sync failed: ${syncResult.getLeft().toNullable()}");
        setState(() => _syncError = syncResult.getLeft().toNullable()!.error);
        return;
      }
      final discoverResult = await channelService.discoverChannels();
      if (discoverResult.isLeft()) {
        warning(
          "Checkout setup channel discovery failed: ${discoverResult.getLeft().toNullable()}",
        );
        setState(() => _syncError = discoverResult.getLeft().toNullable()!.error);
        return;
      }
      await _readLocalGenData();
      setState(() {});
    } finally {
      setState(() => _syncing = false);
    }
  }

  Future<void> _selectServer(String serverId, String snapshotHash) async {
    setState(() {
      _selectedServerId = serverId;
      _selectedSnapshotHash = snapshotHash;
      _selectedSnapshotMeta = null;
      _metaError = null;
    });

    // Check cache first
    if (_metaCache.containsKey(snapshotHash)) {
      setState(() => _selectedSnapshotMeta = _metaCache[snapshotHash]);
      return;
    }

    setState(() => _loadingMeta = true);
    try {
      final remoteCatalog = ref.read(remoteCatalogServiceProvider);
      final result = await remoteCatalog.fetchResourceSnapshotMeta(snapshotHash);
      if (result.isRight()) {
        final meta = result.getRight().toNullable()!;
        _metaCache[snapshotHash] = meta;
        setState(() => _selectedSnapshotMeta = meta);
      } else {
        final err = result.getLeft().toNullable()!;
        setState(() => _metaError = err.error);
      }
    } catch (e, stackTrace) {
      warning("Checkout snapshot metadata failed: $e", stackTrace: stackTrace);
      setState(() => _metaError = Errors.unexpected());
    } finally {
      setState(() => _loadingMeta = false);
    }
  }

  void _confirmCreate() {
    if (_selectedServerId == null || _selectedSnapshotHash == null || _generationHash == null) {
      return;
    }

    final channel = Channel.tryParse(widget.activeChannel) ?? Channel.defaultChannel;

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _CreateProgressDialog(
          channel: channel,
          channelName: widget.activeChannel,
          serverId: _selectedServerId!,
          snapshotHash: _selectedSnapshotHash!,
          generationHash: _generationHash!,
          serverDisplayName: _serverDisplayName(_selectedServerId!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.hintColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(l10n.checkoutCreateTitle, style: theme.textTheme.titleLarge)),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(),
          // Content
          Expanded(
            child: _hasGenData ? _buildServerSelection(l10n, theme) : _buildSyncPrompt(l10n, theme),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncPrompt(AppLocalizations l10n, ThemeData theme) => ListView(
    controller: widget.scrollController,
    padding: const EdgeInsets.all(16),
    children: [
      if (_syncError != null) ...[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            formatInlineError(_syncError!, locale: context.locale.languageCode),
            style: TextStyle(color: Colors.red.shade800),
          ),
        ),
        const SizedBox(height: 12),
      ],
      Text(l10n.checkoutCreateNeedSync, style: TextStyle(color: theme.hintColor)),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton.icon(
          onPressed: _syncing ? null : _syncGeneration,
          icon: _syncing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_download),
          label: Text(_syncing ? l10n.checkoutCreateSyncing : l10n.checkoutCreateSyncNow),
        ),
      ),
    ],
  );

  Widget _buildServerSelection(AppLocalizations l10n, ThemeData theme) {
    final entries = _genResources!.entries;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            l10n.checkoutCreateSelectServer(count: entries.length),
            style: TextStyle(color: theme.hintColor, fontSize: 13),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: widget.scrollController,
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: entries.length,
            itemBuilder: (ctx, index) {
              final e = entries[index];
              final serverId = e.serverId;
              final snapshotHash = e.snapshotHash;
              final isSelected = _selectedServerId == serverId;
              final si = _findServerInfo(serverId);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                    width: isSelected ? 2 : 0,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _selectServer(serverId, snapshotHash),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _serverDisplayName(serverId),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                            ),
                            Text(
                              _truncateHash(snapshotHash),
                              style: TextStyle(
                                fontFamily: "monospace",
                                fontSize: 11,
                                color: theme.hintColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${l10n.checkoutCreateFieldId}: $serverId",
                          style: TextStyle(
                            fontFamily: "monospace",
                            fontSize: 12,
                            color: theme.hintColor,
                          ),
                        ),
                        if (si != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            "${si.gameBuild} / ${si.gameVersion}",
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                        // Expanded metadata
                        if (isSelected) ...[
                          const SizedBox(height: 8),
                          if (_loadingMeta)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8),
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          else if (_metaError != null)
                            Text(
                              formatInlineError(_metaError!, locale: context.locale.languageCode),
                              style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                            )
                          else if (_selectedSnapshotMeta != null) ...[
                            _metaField(
                              l10n.checkoutCreateFieldAuthor,
                              _selectedSnapshotMeta!.author,
                            ),
                            _metaField(
                              l10n.checkoutCreateFieldDescription,
                              _selectedSnapshotMeta!.description,
                            ),
                            _metaField(
                              l10n.checkoutCreateFieldResourceCount,
                              _selectedSnapshotMeta!.resourceCount.toString(),
                            ),
                            _metaField(
                              l10n.checkoutCreateFieldCreatedAt,
                              _selectedSnapshotMeta!.createdAt,
                            ),
                            if (_selectedSnapshotMeta!.gameRegion.isNotEmpty)
                              _metaField(
                                l10n.checkoutCreateFieldRegion,
                                _selectedSnapshotMeta!.gameRegion,
                              ),
                            if (_selectedSnapshotMeta!.gameSync.isNotEmpty)
                              _metaField(
                                l10n.checkoutCreateFieldSync,
                                _selectedSnapshotMeta!.gameSync,
                              ),
                            if (_selectedSnapshotMeta!.gameBranch.isNotEmpty)
                              _metaField(
                                l10n.checkoutCreateFieldBranch,
                                _selectedSnapshotMeta!.gameBranch,
                              ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Confirm button
        if (_selectedServerId != null)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _loadingMeta ? null : _confirmCreate,
                  child: Text(
                    _selectedSnapshotMeta != null
                        ? l10n.checkoutCreateConfirmWithCount(
                            count: _selectedSnapshotMeta!.resourceCount,
                          )
                        : l10n.checkoutCreateConfirm,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _metaField(String label, String value) => value.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  label,
                  style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12),
                ),
              ),
              Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
            ],
          ),
        );

  String _truncateHash(String hash) => hash.length > 12 ? "${hash.substring(0, 12)}..." : hash;
}

// ── Create Progress Dialog ─────────────────────────────────────────────────────

class _CreateProgressDialog extends ConsumerStatefulWidget {
  const _CreateProgressDialog({
    required this.channel,
    required this.channelName,
    required this.serverId,
    required this.snapshotHash,
    required this.generationHash,
    required this.serverDisplayName,
  });

  final Channel channel;
  final String channelName;
  final String serverId;
  final String snapshotHash;
  final String generationHash;
  final String serverDisplayName;

  @override
  ConsumerState<_CreateProgressDialog> createState() => _CreateProgressDialogState();
}

class _CreateProgressDialogState extends ConsumerState<_CreateProgressDialog> {
  String _status = "";
  double? _progress;
  bool _failed = false;
  bool _retryable = false;
  ErrorInfo? _error;
  bool _complete = false;
  bool _partial = false;
  CheckoutProvisioner? _provisioner;
  StreamSubscription<ProvisionerState>? _stateSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startProvisioning());
  }

  @override
  void dispose() {
    unawaited(_stateSub?.cancel());
    _provisioner
      ?..cancel()
      ..dispose();
    super.dispose();
  }

  /// Runs the shared resolution-aware provisioning pipeline: lazy resources
  /// are skipped (fetched on first access), excluded resources are never
  /// listed, and the index is validated for the current platform.
  void _startProvisioning() {
    setState(() {
      _failed = false;
      _retryable = false;
      _error = null;
      _progress = null;
      _status = context.l10n.checkoutCreateProgressFetchingIndex;
    });
    final provisioner = CheckoutProvisioner(
      remoteCatalog: ref.read(remoteCatalogServiceProvider),
      assetStore: ref.read(assetStoreProvider),
      checkoutService: ref.read(checkoutServiceProvider),
    );
    _provisioner = provisioner;
    _stateSub = provisioner.state.listen(_onProvisionerState);
    provisioner.configure(
      channel: widget.channel,
      channelName: widget.channelName,
      serverId: widget.serverId,
      name: IMap({"zh": widget.serverDisplayName, "en": widget.serverDisplayName}),
      generationHash: widget.generationHash,
      resourceSnapshotHash: widget.snapshotHash,
      context: ResourceResolutionContext(locale: ref.read(localeProvider).name),
    );
    unawaited(provisioner.execute());
  }

  Future<void> _onProvisionerState(ProvisionerState state) async {
    if (!mounted) return;
    final l10n = context.l10n;
    switch (state) {
      case ProvisionerPreparing():
        setState(() => _status = l10n.checkoutCreateProgressFetchingIndex);
      case ProvisionerDownloading(:final downloaded, :final total, :final progress):
        setState(() {
          _status = l10n.checkoutCreateProgressDownloading2(current: downloaded, total: total);
          _progress = progress;
        });
      case ProvisionerFinalizing():
        setState(() => _status = l10n.checkoutCreateProgressFinalizing);
      case ProvisionerComplete(:final failedBlobs, :final warning):
        // The checkout was already created and auto-activated by the registry
        // (setActive: true is default in addCheckout), so it must be loaded
        // into memory even when some blobs failed — otherwise the next app
        // start silently activates a half-provisioned checkout. Failed blobs
        // can be re-fetched later via verify & repair.
        await ref.read(repoStateProvider.notifier).initialize();
        if (!mounted) return;
        if (failedBlobs.isNotEmpty) {
          setState(() {
            _partial = true;
            _progress = 1;
            _status = l10n.checkoutCreateProgressComplete;
            _error = warning;
          });
          return;
        }
        setState(() {
          _complete = true;
          _progress = 1;
          _status = l10n.checkoutCreateProgressComplete;
        });
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.checkoutCreateSuccess)));
          }
        });
      case ProvisionerFatal(:final error, :final retryable):
        setState(() {
          _failed = true;
          _retryable = retryable;
          _error = error;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(
        _error != null
            ? resolveErrorContent(_error!, locale: context.locale.languageCode).title
            : _complete
            ? l10n.checkoutCreateProgressTitleComplete
            : _partial
            ? l10n.checkoutCreateProgressTitlePartial
            : _failed
            ? l10n.checkoutCreateProgressTitleFailed
            : l10n.checkoutCreateProgressTitle(server: widget.serverDisplayName),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_status, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          if (_progress != null && _progress! < 1 && !_failed && !_partial)
            LinearProgressIndicator(value: _progress)
          else if (_progress == null && !_failed && !_complete && !_partial)
            const LinearProgressIndicator()
          else if (_complete)
            const Icon(Icons.check_circle, color: Colors.green, size: 48)
          else if (_partial)
            Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700, size: 48)
          else
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              resolveErrorContent(_error!, locale: context.locale.languageCode).short,
              style: TextStyle(
                color: _partial ? Colors.amber.shade900 : Colors.red.shade700,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            AppErrorDetails(error: _error!),
          ],
          if (_partial) ...[
            const SizedBox(height: 12),
            Text(
              l10n.checkoutCreateProgressPartialHint,
              style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
      actions: (_complete || _failed || _partial)
          ? [
              if (_failed && _retryable)
                FilledButton(
                  onPressed: () async {
                    await _stateSub?.cancel();
                    _provisioner
                      ?..cancel()
                      ..dispose();
                    if (mounted) _startProvisioning();
                  },
                  child: Text(l10n.fitPageRetryAction),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  _complete || _partial
                      ? MaterialLocalizations.of(context).closeButtonLabel
                      : l10n.ok,
                ),
              ),
            ]
          : null,
    );
  }
}
