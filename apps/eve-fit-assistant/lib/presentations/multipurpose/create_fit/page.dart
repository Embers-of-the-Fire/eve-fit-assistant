import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/dialog/confirm_dialog.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/selector.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/rows.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/datetime.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeFitCreationPage extends StatelessWidget {
  const MultipurposeFitCreationPage({super.key});

  @override
  Widget build(BuildContext context) => const ShipFitCreationSelector();
}

class MultipurposeFitCreationDetailsPage extends ConsumerStatefulWidget {
  const MultipurposeFitCreationDetailsPage({required this.shipId, super.key});

  final int shipId;

  @override
  ConsumerState<MultipurposeFitCreationDetailsPage> createState() =>
      _MultipurposeFitCreationDetailsPageState();
}

class _MultipurposeFitCreationDetailsPageState
    extends ConsumerState<MultipurposeFitCreationDetailsPage> {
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
      text: context.l10n.fitCreationPageDialogHint(
        count: _nextUnusedFitCount(ref.read(fitsForShipProvider(widget.shipId))),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final loc = context.l10n;
    final tokens = EfaTokens.of(context);
    final type = ref.watch(
      repoCollectionProvider.select((collection) => collection?.getType(widget.shipId)),
    );
    if (type == null) {
      return Layout(
        title: loc.fitCreationPageTitle,
        child: Center(child: Text(loc.fallbackTypeUnavailable(typeId: widget.shipId))),
      );
    }
    final relatedFits = ref.watch(fitsForShipProvider(widget.shipId)).toList()
      ..sort((a, b) => b.lastModified.compareTo(a.lastModified));
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            TypeDatabaseTypeIcon(typeId: widget.shipId, well: tokens.wide),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle(
                    style: tokens.wide ? tokens.sectionTitle : context.theme.textTheme.titleMedium!,
                    child: TypeNameText(typeId: widget.shipId),
                  ),
                  DefaultTextStyle(
                    style: tokens.wide ? tokens.support : context.theme.textTheme.bodySmall!,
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
            child: Text(
              tokens.wide
                  ? loc.fitCreationPageExistingFits.toUpperCase()
                  : loc.fitCreationPageExistingFits,
              style: tokens.wide ? tokens.groupLabel : context.theme.textTheme.labelLarge,
            ),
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
      child: SingleChildScrollView(
        padding: tokens.wide ? EdgeInsets.zero : const EdgeInsets.all(16),
        child: tokens.wide
            ? ConsolePanel(
                child: Padding(padding: tokens.panelPadding, child: content),
              )
            : content,
      ),
    );
  }
}
