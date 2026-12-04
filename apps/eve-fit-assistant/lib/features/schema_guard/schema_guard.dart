import "dart:async";

import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/schema_guard/migration_gate.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_registry.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/repo_error.dart";
import "package:eve_fit_assistant/storage/repo/repo_state.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class SchemaGuard extends ConsumerStatefulWidget {
  const SchemaGuard({required this.theme, required this.builder, super.key});

  final ThemeData theme;
  final Widget Function(CheckoutRegistryEntry? entry) builder;

  @override
  ConsumerState<SchemaGuard> createState() => _SchemaGuardState();
}

class _SchemaGuardState extends ConsumerState<SchemaGuard> {
  bool _initialized = false;
  bool _migrationComplete = false;

  void _onMigrationComplete() {
    setState(() {
      _migrationComplete = true;
    });
    _tryInitialize();
  }

  void _tryInitialize() {
    if (_initialized) return;
    if (!_migrationComplete) return;
    final state = ref.read(repoStateProvider);
    if (state is RepoStateUninitialized) {
      _initialized = true;
      unawaited(ref.read(repoStateProvider.notifier).initialize());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_migrationComplete) {
      _initialized = false;
      return MigrationGate(onMigrationComplete: _onMigrationComplete, theme: widget.theme);
    }

    final RepoState state = ref.watch(repoStateProvider);

    if (state is RepoStateUninitialized) {
      // The repo provider may be invalidated back to uninitialized after the
      // first init; release the latch so initialization runs again.
      _initialized = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryInitialize());
      return _buildLoading();
    }

    return switch (state) {
      RepoStateInitializing() => _buildLoading(),
      RepoStateActive(:final entry) => _buildActive(entry),
      RepoStateError(:final error) => _buildError(ref, error),
      _ => _buildLoading(),
    };
  }

  Widget _appShell(Widget home) => MaterialApp(
    theme: widget.theme,
    locale: Locale(ref.watch(localeProvider).name),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Widget _buildLoading() =>
      _appShell(const Scaffold(body: Center(child: CircularProgressIndicator())));

  Widget _buildActive(CheckoutRegistryEntry? entry) {
    if (entry == null) {
      return widget.builder(null);
    }
    return widget.builder(entry);
  }

  Widget _buildError(WidgetRef ref, RepoError error) => _appShell(
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AppErrorView(
              error: error.error,
              actions: error.canRetry
                  ? [
                      FilledButton(
                        onPressed: () => ref.read(repoStateProvider.notifier).initialize(),
                        child: Text(context.l10n.fitPageRetryAction),
                      ),
                    ]
                  : const [],
            ),
          ),
        ),
      ),
    ),
  );
}
