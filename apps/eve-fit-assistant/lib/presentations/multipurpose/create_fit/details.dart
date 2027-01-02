import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/dialog/confirm_dialog.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/slide_action.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/rows.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/datetime.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class ShipCollectionHeading extends StatelessWidget {
  const ShipCollectionHeading({required this.title, required this.count, super.key});
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(title, style: context.theme.textTheme.titleLarge),
        Text(
          "$count",
          style: context.theme.textTheme.bodyMedium?.copyWith(
            color: context.theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class ShipFitDetails extends ConsumerStatefulWidget {
  const ShipFitDetails({required this.shipId, required this.drafts, this.onBack, super.key});

  final int shipId;
  final Map<int, String> drafts;
  final VoidCallback? onBack;

  @override
  ConsumerState<ShipFitDetails> createState() => _ShipFitDetailsState();
}

class _ShipFitDetailsState extends ConsumerState<ShipFitDetails> {
  late final TextEditingController _nameController;
  final _form = GlobalKey<FormState>();
  var _initialized = false;
  var _creating = false;
  ErrorInfo? _creationError;

  int _nextUnusedFitCount(Iterable<FitMetadata> fits) {
    final existingNames = fits.map((fit) => fit.name).toSet();
    var count = fits.length + 1;
    while (existingNames.contains(context.l10n.fitCreationPageDialogHint(count: count))) {
      count += 1;
    }
    return count;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _nameController = TextEditingController(
      text:
          widget.drafts[widget.shipId] ??
          context.l10n.fitCreationPageDialogHint(
            count: _nextUnusedFitCount(ref.read(fitsForShipProvider(widget.shipId))),
          ),
    );
    _nameController.addListener(() {
      widget.drafts[widget.shipId] = _nameController.text;
    });
    _initialized = true;
  }

  @override
  void dispose() {
    if (_initialized) _nameController.dispose();
    super.dispose();
  }

  Future<void> _createFit() async {
    if (_creating || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _creating = true;
      _creationError = null;
    });
    try {
      final (metadata, _) = await ref
          .read(fitManagerProvider.notifier)
          .newFit(widget.shipId, _nameController.text);
      if (!mounted) return;
      unawaited(context.router.popToRootAndPush(FitRoute(fitId: metadata.fitId)));
    } on Object catch (errorValue, stackTrace) {
      error("Failed to create fit", error: errorValue, stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _creationError = errorValue is ErrorInfo ? errorValue : Errors.fitCreateFailed();
        });
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _deleteFit(String fitId, String fitName) async {
    final loc = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: loc.fitCreationPageDialogDeleteFitTitle,
      content: Text(loc.fitCreationPageDialogDeleteFitContent(fitName: fitName)),
    );
    if (confirmed) await ref.read(fitManagerProvider.notifier).deleteFit(fitId);
  }

  Widget _desktop(List<FitMetadata> fits) {
    final loc = context.l10n;
    final theme = context.theme;
    final colors = theme.colorScheme;
    final id = widget.shipId;
    final ship = ref.watch(repoCollectionProvider.select((repo) => repo?.getShip(id)));
    final slots = [
      (loc.typeDatabaseHigh, ship?.highSlots),
      (loc.typeDatabaseMid, ship?.mediumSlots),
      (loc.typeDatabaseLow, ship?.lowSlots),
      (loc.typeDatabaseRig, ship?.rigSlots),
    ];
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final inline = bounds.maxWidth >= 420 * scale;
        final input = TextFormField(
          controller: _nameController,
          enabled: !_creating,
          decoration: InputDecoration(
            labelText: loc.fitCreationPageFitName,
            border: const OutlineInputBorder(),
          ),
          onFieldSubmitted: (_) => unawaited(_createFit()),
          validator: (value) =>
              value == null || value.trim().isEmpty ? loc.fitCreationPageDialogErrorText : null,
        );
        final create = ValueListenableBuilder(
          valueListenable: _nameController,
          builder: (context, value, _) => FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: _creating || value.text.trim().isEmpty
                ? null
                : () => unawaited(_createFit()),
            icon: _creating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add),
            label: Text(loc.workspaceTabActionCreateFitName),
          ),
        );
        return SingleChildScrollView(
          primary: false,
          padding: EdgeInsets.all((bounds.maxWidth * .05).clamp(20.0, 36.0)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.onBack != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                    label: Text(loc.fitCreationPageShips),
                  ),
                ),
              Row(
                children: [
                  SizedBox.square(
                    dimension: inline ? 96 : 68,
                    child: FittedBox(child: TypeDatabaseTypeIcon(typeId: id)),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle(
                          style: theme.textTheme.headlineMedium!,
                          child: TypeNameText(typeId: id),
                        ),
                        DefaultTextStyle(
                          style: theme.textTheme.bodyMedium!.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          child: TypeDatabaseTypeSubtitle(
                            typeId: id,
                            includeMarket: true,
                            includeMeta: true,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _creating
                              ? null
                              : () => unawaited(showItemDetailPage(context, typeId: id)),
                          label: Text(loc.shipViewHull),
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          iconAlignment: IconAlignment.end,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      for (final (label, value) in slots)
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                label,
                                style: theme.textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                              Text(value?.toString() ?? "—", style: theme.textTheme.titleLarge),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Text(loc.shipNewFit, style: theme.textTheme.titleLarge),
              const SizedBox(height: 20),
              Form(
                key: _form,
                child: inline
                    ? Row(
                        children: [
                          Expanded(child: input),
                          const SizedBox(width: 12),
                          create,
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [input, const SizedBox(height: 12), create],
                      ),
              ),
              if (_creationError case final failure?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    formatInlineError(failure, locale: context.locale.languageCode),
                    style: TextStyle(color: colors.error),
                  ),
                ),
              const SizedBox(height: 32),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ShipCollectionHeading(title: loc.shipRelatedFits, count: fits.length),
                  TextButton(
                    onPressed: _creating
                        ? null
                        : () => unawaited(context.router.push(PlatformShipRoute(shipTypeId: id))),
                    child: Text(loc.fitCreationPageDialogOpenInPlatform),
                  ),
                ],
              ),
              if (fits.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(loc.shipNoFits, textAlign: TextAlign.center),
                ),
              for (final fit in fits) _RelatedFit(key: ValueKey(fit.fitId), fit: fit),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final type = ref.watch(
      repoCollectionProvider.select((collection) => collection?.getType(widget.shipId)),
    );
    if (type == null) {
      if (tokens.wide) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(loc.fallbackTypeUnavailable(typeId: widget.shipId)),
              if (widget.onBack != null)
                TextButton(onPressed: widget.onBack, child: Text(loc.fitCreationPageShips)),
            ],
          ),
        );
      }
      return Layout(
        title: loc.fitCreationPageTitle,
        child: Center(child: Text(loc.fallbackTypeUnavailable(typeId: widget.shipId))),
      );
    }
    final relatedFits = ref.watch(fitsForShipProvider(widget.shipId)).toList()
      ..sort((a, b) => b.lastModified.compareTo(a.lastModified));
    if (tokens.wide) return _desktop(relatedFits);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            TypeDatabaseTypeIcon(typeId: widget.shipId, well: false),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle(
                    style: context.theme.textTheme.titleMedium!,
                    child: TypeNameText(typeId: widget.shipId),
                  ),
                  DefaultTextStyle(
                    style: context.theme.textTheme.bodySmall!,
                    child: TypeDatabaseTypeSubtitle(typeId: widget.shipId, includeMeta: true),
                  ),
                ],
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _creating
                ? null
                : () {
                    unawaited(context.router.push(PlatformShipRoute(shipTypeId: widget.shipId)));
                  },
            child: Text(loc.fitCreationPageDialogOpenInPlatform),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 20),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: loc.fitCreationPageFitName,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) =>
                    value?.isEmpty ?? true ? loc.fitCreationPageDialogErrorText : null,
                onFieldSubmitted: (_) => unawaited(_createFit()),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: _creating ? null : () => unawaited(_createFit()),
                    icon: _creating
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add),
                    label: Text(loc.workspaceTabActionCreateFitName),
                  ),
                  OutlinedButton(
                    onPressed: _creating ? null : () => context.nav.pop(),
                    child: Text(loc.cancel),
                  ),
                ],
              ),
              if (_creationError case final creationError?) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 20, color: context.theme.colorScheme.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        formatInlineError(creationError, locale: context.locale.languageCode),
                        style: context.theme.textTheme.bodySmall?.copyWith(
                          color: context.theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (relatedFits.isNotEmpty) ...[
          const SizedBox(height: 30),
          Semantics(
            header: true,
            child: Text(loc.fitCreationPageExistingFits, style: context.theme.textTheme.labelLarge),
          ),
          const SizedBox(height: 8),
          for (final fit in relatedFits)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(fit.name),
              subtitle: Text(
                yMMMMdHmsLocalized(
                  context,
                ).format(DateTime.fromMillisecondsSinceEpoch(fit.lastModified).toLocal()),
              ),
              onTap: () {
                unawaited(context.router.popToRootAndPush(FitRoute(fitId: fit.fitId)));
              },
              trailing: IconButton(
                tooltip: loc.fitCreationPageDialogDeleteFitTitle,
                onPressed: () => unawaited(_deleteFit(fit.fitId, fit.name)),
                icon: const Icon(Icons.delete_forever),
              ),
            ),
        ],
      ],
    );
    return ViewportWorkspace(
      title: loc.fitCreationPageTitle,
      returnLabel: Text(loc.fitCreationPageTitle),
      child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: content),
    );
  }
}

class _RelatedFit extends ConsumerWidget {
  const _RelatedFit({required this.fit, super.key});
  final FitMetadata fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (start, end) = FitTileActions(fit).build(context, ref);
    final actions = [...start, ...end];
    return TileSecondaryActionRegion(
      actions: actions,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(Icons.handyman_outlined, color: context.theme.colorScheme.primary),
        title: Text(fit.name),
        subtitle: Text(
          yMMMMdHmsLocalized(
            context,
          ).format(DateTime.fromMillisecondsSinceEpoch(fit.lastModified).toLocal()),
        ),
        onTap: () => unawaited(context.router.popToRootAndPush(FitRoute(fitId: fit.fitId))),
        trailing: PopupMenuButton<TileAction>(
          onSelected: (action) => action.onPressed(context),
          itemBuilder: (_) => [
            for (final action in actions)
              PopupMenuItem(
                value: action,
                child: Row(
                  children: [
                    Icon(action.icon, size: 20),
                    const SizedBox(width: 12),
                    Expanded(child: Text(action.label ?? "")),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
