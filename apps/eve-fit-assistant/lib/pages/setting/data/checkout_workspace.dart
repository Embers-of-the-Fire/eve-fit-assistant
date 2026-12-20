part of "checkout_management.dart";

typedef _CheckoutStorageData = ({
  int fileCount,
  int totalSize,
  int downloadedCount,
  int downloadedSize,
  int onDemandCount,
  int onDemandSize,
});

typedef _CheckoutDeleteCallback =
    Future<void> Function(String checkoutId, String displayName, {required bool isActive});

String _displayCheckoutName(BuildContext context, CheckoutRegistryEntry entry) {
  final nameMap = entry.name.unlock;
  final locale = Localizations.localeOf(context).languageCode;
  return nameMap[locale] ?? nameMap["en"] ?? entry.serverId;
}

String _formatCheckoutTime(String iso) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return iso;
  return DateFormat("yyyy-MM-dd HH:mm").format(dt.toLocal());
}

String _truncateCheckoutHash(String hash) =>
    hash.length > 16 ? "${hash.substring(0, 8)}…${hash.substring(hash.length - 4)}" : hash;

String _formatCheckoutSize(int bytes) {
  if (bytes < 1024) return "$bytes B";
  if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
  if (bytes < 1024 * 1024 * 1024) {
    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }
  return "${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB";
}

class _WideCheckoutWorkspace extends StatelessWidget {
  const _WideCheckoutWorkspace({
    required this.items,
    required this.selected,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelected,
    required this.onCreate,
    required this.onActivate,
    required this.onUpdate,
    required this.onHistory,
    required this.onDelete,
  });

  final List<_CheckoutItem> items;
  final _CheckoutItem selected;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSelected;
  final VoidCallback onCreate;
  final Future<void> Function(String, String) onActivate;
  final ValueChanged<String> onUpdate;
  final ValueChanged<String> onHistory;
  final _CheckoutDeleteCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = EfaTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: min(constraints.maxWidth, 1200),
          height: constraints.maxHeight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.storageDataManagementTitle.toUpperCase(), style: t.groupLabel),
                          const SizedBox(height: 5),
                          Text(l10n.checkoutManagementPageTitle, style: t.pageTitle),
                          const SizedBox(height: 5),
                          Text(l10n.storageCheckoutManagementDescription, style: t.support),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    FilledButton.icon(
                      onPressed: onCreate,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.checkoutCreateButton),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 330,
                        child: _CheckoutMasterPanel(
                          items: items,
                          selectedId: selected.id,
                          searchController: searchController,
                          searchQuery: searchQuery,
                          onSearchChanged: onSearchChanged,
                          onSelected: onSelected,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _CheckoutDetailsView(
                          key: ValueKey("wide-details-${selected.id}"),
                          item: selected,
                          isOnlyActive: items.length <= 1 && selected.isActive,
                          compact: false,
                          onActivate: onActivate,
                          onUpdate: onUpdate,
                          onHistory: onHistory,
                          onDelete: onDelete,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutMasterPanel extends StatelessWidget {
  const _CheckoutMasterPanel({
    required this.items,
    required this.selectedId,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelected,
  });

  final List<_CheckoutItem> items;
  final String selectedId;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = EfaTokens.of(context);
    final query = searchQuery.trim().toLowerCase();
    final filtered = [
      for (final item in items)
        if (query.isEmpty ||
            "${item.displayName} ${item.entry.serverId} ${item.entry.channel}"
                .toLowerCase()
                .contains(query))
          item,
    ];
    final active = items.where((item) => item.isActive).firstOrNull;

    return ConsolePanel(
      key: const ValueKey("checkout-master-panel"),
      child: Column(
        children: [
          Container(
            height: 51,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(l10n.checkoutFilterInstalled.toUpperCase(), style: t.groupLabel),
                ),
                Text(
                  filtered.length.toString().padLeft(2, "0"),
                  style: t.support.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              style: t.body.copyWith(fontSize: 12),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: t.navigation,
                hintText: l10n.checkoutSearchHint,
                hintStyle: t.support.copyWith(fontSize: 12),
                prefixIcon: const Icon(Icons.search, size: 18),
                prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                  borderSide: BorderSide(color: t.control),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                  borderSide: BorderSide(color: t.control),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
                  borderSide: BorderSide(color: t.accent),
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        l10n.checkoutSearchEmpty,
                        textAlign: TextAlign.center,
                        style: t.support,
                      ),
                    ),
                  )
                : ListView.builder(
                    key: const ValueKey("checkout-list"),
                    padding: EdgeInsets.zero,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _WideCheckoutRow(
                        key: ValueKey("checkout-row-${item.id}"),
                        item: item,
                        selected: item.id == selectedId,
                        onTap: () => onSelected(item.id),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.checkoutInstalledCount(count: items.length),
                    style: t.support.copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (active != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      "${l10n.checkoutStatusActive} · ${active.displayName}",
                      textAlign: TextAlign.right,
                      style: t.support.copyWith(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WideCheckoutRow extends ConsumerWidget {
  const _WideCheckoutRow({
    required this.item,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final _CheckoutItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = EfaTokens.of(context);
    final status = ref.watch(checkoutUpdateControllerProvider(item.id));
    final updateAvailable = item.updateAvailable || status is DataUpdateStatusAvailable;
    return Material(
      color: selected ? t.selected : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: t.hover,
        child: Container(
          constraints: const BoxConstraints(minHeight: 86),
          padding: const EdgeInsets.fromLTRB(17, 15, 17, 14),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: selected ? t.accent : Colors.transparent, width: 2),
              bottom: BorderSide(color: t.border),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.displayName,
                            style: t.rowTitle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.isActive) ...[
                          const SizedBox(width: 8),
                          const _CheckoutStatusBadge(active: true),
                        ],
                      ],
                    ),
                  ),
                  if (updateAvailable) ...[
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.checkoutUpdateAvailable,
                      style: t.support.copyWith(
                        color: Colors.amber.shade700,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Text(
                "${item.entry.serverId} · ${item.entry.channel}",
                style: t.support.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 3),
              Text(
                _formatCheckoutTime(item.entry.createdAt),
                style: t.support.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactCheckoutList extends StatelessWidget {
  const _CompactCheckoutList({
    required this.items,
    required this.selectedId,
    required this.onSelected,
  });

  final List<_CheckoutItem> items;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 7),
            child: Text(
              l10n.checkoutInstalledCount(count: items.length),
              style: context.theme.textTheme.labelLarge?.copyWith(
                color: context.theme.colorScheme.primary,
              ),
            ),
          );
        }
        final item = items[index - 1];
        return _CompactCheckoutRow(
          key: ValueKey("mobile-checkout-${item.id}"),
          item: item,
          selected: item.id == selectedId,
          onTap: () => onSelected(item.id),
        );
      },
    );
  }
}

class _CompactCheckoutRow extends ConsumerWidget {
  const _CompactCheckoutRow({
    required this.item,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final _CheckoutItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = EfaTokens.of(context);
    final status = ref.watch(checkoutUpdateControllerProvider(item.id));
    final updateAvailable = item.updateAvailable || status is DataUpdateStatusAvailable;
    return Material(
      color: selected ? t.selected.withValues(alpha: 0.35) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.border)),
          ),
          child: Row(
            children: [
              _CheckoutStateIndicator(active: item.isActive),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.displayName,
                                  style: context.theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (item.isActive) ...[
                                const SizedBox(width: 8),
                                const _CheckoutStatusBadge(active: true),
                              ],
                            ],
                          ),
                        ),
                        if (updateAvailable) ...[
                          const SizedBox(width: 8),
                          Text(
                            context.l10n.checkoutUpdateAvailable,
                            style: context.theme.textTheme.labelSmall?.copyWith(
                              color: Colors.amber.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      "${item.entry.serverId} · ${item.entry.channel}",
                      style: context.theme.textTheme.bodySmall?.copyWith(
                        color: context.theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatCheckoutTime(item.entry.createdAt),
                      style: context.theme.textTheme.bodySmall?.copyWith(
                        color: context.theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: context.theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutStateIndicator extends StatelessWidget {
  const _CheckoutStateIndicator({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colorScheme;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? colors.primary : Colors.transparent,
        border: Border.all(color: active ? colors.primary : colors.outline, width: 1.5),
      ),
      child: active ? Icon(Icons.check, size: 14, color: colors.onPrimary) : null,
    );
  }
}

class _CheckoutStatusBadge extends StatelessWidget {
  const _CheckoutStatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = EfaTokens.of(context);
    final colors = context.theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: active ? colors.primaryContainer : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(5),
        border: active ? null : Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (active) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(shape: BoxShape.circle, color: t.positive),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            active ? l10n.checkoutStatusActive : l10n.checkoutStatusInactive,
            style: context.theme.textTheme.labelSmall?.copyWith(
              color: active ? colors.onPrimaryContainer : colors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutDetailsView extends ConsumerStatefulWidget {
  const _CheckoutDetailsView({
    required this.item,
    required this.isOnlyActive,
    required this.compact,
    required this.onActivate,
    required this.onUpdate,
    required this.onHistory,
    required this.onDelete,
    super.key,
  });

  final _CheckoutItem item;
  final bool isOnlyActive;
  final bool compact;
  final Future<void> Function(String, String) onActivate;
  final ValueChanged<String> onUpdate;
  final ValueChanged<String> onHistory;
  final _CheckoutDeleteCallback onDelete;

  @override
  ConsumerState<_CheckoutDetailsView> createState() => _CheckoutDetailsViewState();
}

class _CheckoutDetailsViewState extends ConsumerState<_CheckoutDetailsView> {
  _CheckoutStorageData? _storage;
  bool _loading = true;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadStorage());
  }

  @override
  void didUpdateWidget(covariant _CheckoutDetailsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.entry.resourceSnapshotHash != widget.item.entry.resourceSnapshotHash) {
      unawaited(_loadStorage());
    }
  }

  Future<void> _loadStorage() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _storage = null;
    });
    try {
      final assetStore = ref.read(assetStoreProvider);
      final resourceIndex = await assetStore.readResourceIndex(
        widget.item.entry.resourceSnapshotHash,
      );
      final result = await resourceIndex.match(() async => null, (index) async {
        var downloadedCount = 0;
        var downloadedSize = 0;
        var onDemandCount = 0;
        var onDemandSize = 0;
        const batchSize = 64;
        final entries = index.entries;
        for (var start = 0; start < entries.length; start += batchSize) {
          final batch = entries.sublist(start, min(start + batchSize, entries.length));
          final exists = await Future.wait(
            batch.map(
              (entry) =>
                  assetStore.blobExists(RepoHash.hashIdent(entry.resourceId), entry.contentHash),
            ),
          );
          for (var i = 0; i < batch.length; i++) {
            final size = batch[i].size.toInt();
            if (exists[i]) {
              downloadedCount++;
              downloadedSize += size;
            } else {
              onDemandCount++;
              onDemandSize += size;
            }
          }
        }
        return (
          fileCount: entries.length,
          totalSize: entries.fold<int>(0, (sum, entry) => sum + entry.size.toInt()),
          downloadedCount: downloadedCount,
          downloadedSize: downloadedSize,
          onDemandCount: onDemandCount,
          onDemandSize: onDemandSize,
        );
      });
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _storage = result;
        _loading = false;
      });
    } catch (error, stackTrace) {
      warning("Failed to load checkout storage details", stackTrace: stackTrace);
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(checkoutUpdateControllerProvider(widget.item.id));
    final updateAvailable = widget.item.updateAvailable || status is DataUpdateStatusAvailable;
    if (widget.compact) {
      return SingleChildScrollView(
        key: const ValueKey("compact-detail-scroll"),
        child: _buildCompactBody(updateAvailable),
      );
    }
    return ConsolePanel(
      key: const ValueKey("checkout-detail-panel"),
      child: SingleChildScrollView(
        key: const ValueKey("checkout-detail-scroll"),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildWideHeader(updateAvailable),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 21, 24, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSnapshotSection(),
                  _buildStorageSection(),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.checkoutEngineReloadHint,
                          style: EfaTokens.of(context).support.copyWith(fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 16),
                      _buildDeleteButton(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideHeader(bool updateAvailable) {
    final t = EfaTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.checkoutInfoButton.toUpperCase(), style: t.groupLabel),
          const SizedBox(height: 7),
          LayoutBuilder(
            builder: (context, constraints) {
              final identity = _buildDetailIdentity();
              final actions = _buildDetailActions(updateAvailable);
              if (constraints.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
                    const SizedBox(height: 16),
                    Align(alignment: Alignment.centerRight, child: actions),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: identity),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Align(alignment: Alignment.topRight, child: actions),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDetailIdentity() {
    final t = EfaTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              widget.item.displayName,
              style: t.sectionTitle.copyWith(fontSize: 21, letterSpacing: -0.25),
            ),
            _CheckoutStatusBadge(active: widget.item.isActive),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          "${widget.item.entry.serverId} · ${widget.item.entry.channel}",
          style: t.support.copyWith(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPrimaryAction(bool updateAvailable) {
    final l10n = context.l10n;
    final item = widget.item;
    if (updateAvailable) {
      return FilledButton.icon(
        key: const ValueKey("checkout-primary-action"),
        onPressed: () => widget.onUpdate(item.id),
        icon: const Icon(Icons.download_outlined, size: 18),
        label: Text(l10n.checkoutUpdateButton),
      );
    }
    if (!item.isActive) {
      return FilledButton.icon(
        key: const ValueKey("checkout-primary-action"),
        onPressed: () => unawaited(widget.onActivate(item.id, item.displayName)),
        icon: const Icon(Icons.check, size: 18),
        label: Text(l10n.checkoutActivate),
      );
    }
    return FilledButton.icon(
      key: const ValueKey("checkout-primary-action"),
      onPressed: () => widget.onUpdate(item.id),
      icon: const Icon(Icons.refresh, size: 18),
      label: Text(l10n.checkoutCheckUpdateButton),
    );
  }

  Widget? _buildSecondaryAction(bool updateAvailable) {
    final item = widget.item;
    if (item.isActive) return null;
    if (updateAvailable) {
      return OutlinedButton.icon(
        onPressed: () => unawaited(widget.onActivate(item.id, item.displayName)),
        icon: const Icon(Icons.check, size: 18),
        label: Text(context.l10n.checkoutActivate),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => widget.onUpdate(item.id),
      icon: const Icon(Icons.refresh, size: 18),
      label: Text(context.l10n.checkoutCheckUpdateButton),
    );
  }

  Widget _buildHistoryAction() => OutlinedButton.icon(
    onPressed: () => widget.onHistory(widget.item.id),
    icon: const Icon(Icons.history, size: 18),
    label: Text(context.l10n.checkoutHistoryButton),
  );

  Widget _buildDetailActions(bool updateAvailable) {
    final secondary = _buildSecondaryAction(updateAvailable);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [?secondary, _buildHistoryAction(), _buildPrimaryAction(updateAvailable)],
    );
  }

  Widget _buildCompactBody(bool updateAvailable) {
    final l10n = context.l10n;
    final item = widget.item;
    final primary = _buildPrimaryAction(updateAvailable);
    final secondary = _buildSecondaryAction(updateAvailable);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _CheckoutStatusBadge(active: item.isActive),
              const Spacer(),
              Flexible(
                child: Text(
                  "${item.entry.serverId} · ${item.entry.channel}",
                  textAlign: TextAlign.right,
                  style: context.theme.textTheme.bodySmall?.copyWith(
                    color: context.theme.colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          SizedBox(width: double.infinity, child: primary),
          const SizedBox(height: 9),
          if (secondary == null)
            SizedBox(width: double.infinity, child: _buildHistoryAction())
          else
            Row(
              children: [
                Expanded(child: secondary),
                const SizedBox(width: 9),
                Expanded(child: _buildHistoryAction()),
              ],
            ),
          const SizedBox(height: 24),
          _buildSnapshotSection(),
          const SizedBox(height: 24),
          _buildStorageSection(),
          const SizedBox(height: 14),
          Text(
            l10n.checkoutEngineReloadHint,
            style: context.theme.textTheme.bodySmall?.copyWith(
              color: context.theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: _buildDeleteButton()),
        ],
      ),
    );
  }

  Widget _buildSnapshotSection() {
    final l10n = context.l10n;
    final item = widget.item;
    final storage = _storage;
    final fields = [
      _CheckoutField(
        label: l10n.checkoutFieldSnapshotHash,
        value: _truncateCheckoutHash(item.entry.resourceSnapshotHash),
        monospace: true,
      ),
      _CheckoutField(label: l10n.checkoutFieldChannel, value: item.entry.channel),
      _CheckoutField(label: l10n.checkoutFieldServerId, value: item.entry.serverId),
      _CheckoutField(
        label: l10n.checkoutFieldFileCount,
        value: storage == null
            ? l10n.checkoutNA
            : l10n.checkoutHistoryResourceCount(count: storage.fileCount),
      ),
      _CheckoutField(
        label: l10n.checkoutFieldUpdatedAt,
        value: _formatCheckoutTime(item.entry.createdAt),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.storageMetadata.toUpperCase(), style: EfaTokens.of(context).groupLabel),
        const SizedBox(height: 15),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 500) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final field in fields)
                    Padding(padding: const EdgeInsets.only(bottom: 16), child: field),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      fields[0],
                      const SizedBox(height: 19),
                      fields[2],
                      const SizedBox(height: 19),
                      fields[4],
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [fields[1], const SizedBox(height: 19), fields[3]],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildStorageSection() {
    final l10n = context.l10n;
    final t = EfaTokens.of(context);
    final storage = _storage;
    final progress = storage == null || storage.totalSize <= 0
        ? 0.0
        : (storage.downloadedSize / storage.totalSize).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: t.border),
          bottom: BorderSide(color: t.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.checkoutLocalStorage.toUpperCase(), style: t.groupLabel)),
              Text(
                storage == null ? l10n.checkoutNA : _formatCheckoutSize(storage.totalSize),
                style: t.body.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (storage == null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(l10n.checkoutNA, style: t.support),
            )
          else ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: ColoredBox(
                  color: t.control,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: ColoredBox(color: t.accent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 11),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 17,
                    runSpacing: 8,
                    children: [
                      _StorageLegend(
                        color: t.accent,
                        label: l10n.storageDownloadedValue(
                          count: storage.downloadedCount,
                          size: _formatCheckoutSize(storage.downloadedSize),
                        ),
                      ),
                      _StorageLegend(
                        color: t.control,
                        label: l10n.storageOnDemandValue(
                          count: storage.onDemandCount,
                          size: _formatCheckoutSize(storage.onDemandSize),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text("${(progress * 100).round()}%", style: t.support.copyWith(fontSize: 11)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeleteButton() {
    final item = widget.item;
    return TextButton.icon(
      key: const ValueKey("checkout-delete-button"),
      onPressed: widget.isOnlyActive
          ? null
          : () => unawaited(widget.onDelete(item.id, item.displayName, isActive: item.isActive)),
      icon: const Icon(Icons.delete_outline, size: 18),
      label: Text(context.l10n.checkoutDelete),
      style: TextButton.styleFrom(foregroundColor: context.theme.colorScheme.error),
    );
  }
}

class _CheckoutField extends StatelessWidget {
  const _CheckoutField({required this.label, required this.value, this.monospace = false});

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: monospace ? 12 : 13,
            fontFamily: monospace ? "monospace" : null,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _StorageLegend extends StatelessWidget {
  const _StorageLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      const SizedBox(width: 6),
      Flexible(child: Text(label, style: EfaTokens.of(context).support.copyWith(fontSize: 11))),
    ],
  );
}
