import "package:eve_fit_assistant/components/wizard/wizard.dart";
import "package:eve_fit_assistant/config/storage_root.dart";
import "package:eve_fit_assistant/constant/colors.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/features/welcome/channel_step.dart";
import "package:eve_fit_assistant/features/welcome/language_step.dart";
import "package:eve_fit_assistant/features/welcome/page.dart";
import "package:eve_fit_assistant/features/welcome/presentation_step.dart";
import "package:eve_fit_assistant/features/welcome/provisioning_step.dart";
import "package:eve_fit_assistant/features/welcome/server_step.dart";
import "package:eve_fit_assistant/features/welcome/setup_flow.dart";
import "package:eve_fit_assistant/features/welcome/storage_step.dart";
import "package:eve_fit_assistant/storage/repo/generation_nav.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class WelcomeGate extends ConsumerWidget {
  const WelcomeGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = ref.watch(appSettingServiceProvider);
    final registry = buildSetupStepRegistry(storageRootEditable: storageRootEditable);
    final steps = setting.welcomeCompleted
        ? resolveUpgradeSteps(registry, setting.setupStepAcknowledgements)
        : resolveFreshInstallSteps(registry);
    final showWizard = !setting.welcomeCompleted || steps.isNotEmpty;
    final mode = setting.welcomeCompleted ? SetupFlowMode.upgrade : SetupFlowMode.freshInstall;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 700),
      layoutBuilder: (currentChild, previousChildren) =>
          Stack(alignment: Alignment.topLeft, children: [...previousChildren, ?currentChild]),
      child: showWizard
          ? KeyedSubtree(
              key: ValueKey("wizard-${mode.name}"),
              child: _WelcomeFlowHost(mode: mode, registry: registry, steps: steps),
            )
          : KeyedSubtree(key: const ValueKey("app"), child: child),
    );
  }
}

class _WelcomeFlowHost extends ConsumerStatefulWidget {
  const _WelcomeFlowHost({required this.mode, required this.registry, required this.steps});

  final SetupFlowMode mode;
  final List<SetupStepDefinition> registry;
  final List<SetupStepDefinition> steps;

  @override
  ConsumerState<_WelcomeFlowHost> createState() => _WelcomeFlowHostState();
}

class _WelcomeFlowHostState extends ConsumerState<_WelcomeFlowHost> {
  late final List<SetupStepDefinition> _steps = widget.steps;
  late bool _showIntro = widget.mode == SetupFlowMode.freshInstall;
  int _stepIndex = 0;
  String _selectedChannel = Channel.defaultChannel.value;
  IList<ProvisioningTarget>? _selectedTargets;
  String? _generationHash;

  void _startInitialize() {
    setState(() => _showIntro = false);
  }

  void _backToIntro() {
    setState(() {
      _showIntro = true;
      _stepIndex = 0;
    });
  }

  void _previousStep() {
    if (_stepIndex == 0) {
      _backToIntro();
      return;
    }
    setState(() => _stepIndex--);
  }

  void _nextStep({AppPresentation? presentation}) {
    final step = _steps[_stepIndex];
    ref
        .read(appSettingServiceProvider.notifier)
        .update((setting) => _acknowledgeStep(setting, step, presentation: presentation));

    if (_stepIndex >= _steps.length - 1) {
      _completeFlow();
      return;
    }
    setState(() => _stepIndex++);
  }

  void _skip() {
    if (widget.mode == SetupFlowMode.upgrade) {
      _nextStep();
      return;
    }
    _completeFlow();
  }

  void _completeFlow() {
    if (widget.mode == SetupFlowMode.upgrade) return;

    ref.read(appSettingServiceProvider.notifier).update((setting) {
      var updated = setting;
      for (final step in widget.registry.where((step) => step.isApplicable)) {
        // Skipping or finishing the full wizard also dismisses every currently
        // applicable step, including upgrade-only steps that a brand-new user
        // should not receive immediately after completing initial setup.
        updated = _acknowledgeStep(updated, step);
      }
      return updated.copyWith(welcomeCompleted: true);
    });
  }

  void _onServerContinue(IList<ServerSummary> selectedServers) {
    final locale = ref.read(localeProvider).name;
    final data = ref.read(serverSelectionDataProvider(_selectedChannel)).requireValue;

    final targets = selectedServers
        .where((server) => data.snapshotHashForServer.containsKey(server.serverId))
        .map(
          (server) => ProvisioningTarget(
            serverId: server.serverId,
            displayName: server.displayName(locale),
            snapshotHash: data.snapshotHashForServer[server.serverId]!,
          ),
        )
        .toIList();

    setState(() {
      _selectedTargets = targets;
      _generationHash = data.generationHash;
    });
    _nextStep();
  }

  static final ThemeData _lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: primaryBlue),
    scaffoldBackgroundColor: const Color(0xFFE8F1F0),
    extensions: const [WizardTokens.standard],
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: _lightTheme,
    locale: Locale(ref.watch(localeProvider).name),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) {
        if (_showIntro) {
          return WelcomePage(onInitialize: _startInitialize, onSkip: _skip);
        }
        if (_stepIndex < 0 || _stepIndex >= _steps.length) {
          throw StateError("Setup step index $_stepIndex is outside the resolved flow");
        }

        final step = _steps[_stepIndex];
        return switch (step.id) {
          "language" => LanguageStepPage(
            onContinue: _nextStep,
            onSkip: _skip,
            onBack: _backToIntro,
          ),
          presentationSetupStepId => PresentationStepPage(
            mode: widget.mode,
            currentPresentation: ref.watch(
              appSettingServiceProvider.select((setting) => setting.presentation),
            ),
            onSelect: (presentation) => _nextStep(presentation: presentation),
            onKeepCurrent: _nextStep,
            onSkip: _skip,
            onBack: widget.mode == SetupFlowMode.freshInstall ? _previousStep : null,
          ),
          "storage" => StorageStepPage(onContinue: _nextStep, onSkip: _skip, onBack: _previousStep),
          "channel" => ChannelStepPage(
            onContinue: (channelName) {
              setState(() => _selectedChannel = channelName);
              // Persist the wizard's channel choice; it is the install's
              // initial content channel from here on.
              ref
                  .read(appSettingServiceProvider.notifier)
                  .update((s) => s.copyWith.remoteContent(channel: channelName));
              _nextStep();
            },
            onSkip: _skip,
            onBack: _previousStep,
          ),
          "server" => ServerStepPage(
            channelName: _selectedChannel,
            onContinue: _onServerContinue,
            onSkip: _skip,
            onBack: _previousStep,
          ),
          "provisioning" => ProvisioningStepPage(
            channel: Channel.tryParse(_selectedChannel) ?? Channel.defaultChannel,
            channelName: _selectedChannel,
            generationHash: _generationHash!,
            targets: _selectedTargets!,
            onComplete: _nextStep,
            onBack: _previousStep,
          ),
          _ => throw StateError("No builder registered for setup step ${step.id}"),
        };
      },
    ),
  );
}

AppSetting _acknowledgeStep(
  AppSetting setting,
  SetupStepDefinition step, {
  AppPresentation? presentation,
}) {
  final acknowledgedRevision = setting.setupStepAcknowledgements[step.id] ?? 0;
  return setting.copyWith(
    presentation: presentation ?? setting.presentation,
    setupStepAcknowledgements: {
      ...setting.setupStepAcknowledgements,
      // Never downgrade an acknowledgment written by a newer application.
      step.id: acknowledgedRevision > step.revision ? acknowledgedRevision : step.revision,
    },
  );
}
