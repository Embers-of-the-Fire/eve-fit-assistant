/// Identifies whether a setup flow is configuring a new install or offering
/// newly registered configuration to an existing install.
enum SetupFlowMode { freshInstall, upgrade }

/// Metadata for one built-in setup step.
///
/// Steps are registered in display order. [id] values are persisted, so they
/// must remain stable across releases. [revision] changes only when an
/// upgrade-eligible step intentionally needs to be offered again.
class SetupStepDefinition {
  const SetupStepDefinition({
    required this.id,
    this.revision = 1,
    this.includeOnFreshInstall = true,
    this.offerOnUpgrade = false,
    this.isApplicable = true,
  });

  final String id;
  final int revision;
  final bool includeOnFreshInstall;
  final bool offerOnUpgrade;
  final bool isApplicable;
}

const presentationSetupStepId = "presentation";

/// The ordered, built-in setup-step registry.
///
/// Platform-dependent steps are registered with their current applicability;
/// the host and upgrade resolver consume this same registry.
List<SetupStepDefinition> buildSetupStepRegistry({required bool storageRootEditable}) {
  final steps = <SetupStepDefinition>[
    const SetupStepDefinition(id: "language"),
    const SetupStepDefinition(id: presentationSetupStepId, offerOnUpgrade: true),
    SetupStepDefinition(id: "storage", isApplicable: storageRootEditable),
    const SetupStepDefinition(id: "channel"),
    const SetupStepDefinition(id: "server"),
    const SetupStepDefinition(id: "provisioning"),
  ];
  validateSetupStepRegistry(steps);
  return List.unmodifiable(steps);
}

/// Resolves every applicable step shown by the full first-launch wizard.
List<SetupStepDefinition> resolveFreshInstallSteps(List<SetupStepDefinition> registry) {
  validateSetupStepRegistry(registry);
  return List.unmodifiable(
    registry.where((step) => step.includeOnFreshInstall && step.isApplicable),
  );
}

/// Resolves only newly available or deliberately revised upgrade steps.
List<SetupStepDefinition> resolveUpgradeSteps(
  List<SetupStepDefinition> registry,
  Map<String, int> acknowledgements,
) {
  validateSetupStepRegistry(registry);
  return List.unmodifiable(
    registry.where(
      (step) =>
          step.offerOnUpgrade &&
          step.isApplicable &&
          (acknowledgements[step.id] ?? 0) < step.revision,
    ),
  );
}

/// Rejects ambiguous step identities and revisions before flow resolution.
void validateSetupStepRegistry(List<SetupStepDefinition> registry) {
  final ids = <String>{};
  for (final step in registry) {
    if (step.id.trim().isEmpty) {
      throw ArgumentError.value(step.id, "registry", "Setup step IDs must not be blank");
    }
    if (step.revision < 1) {
      throw ArgumentError.value(
        step.revision,
        "registry",
        "Setup step ${step.id} must have a positive revision",
      );
    }
    if (!ids.add(step.id)) {
      throw ArgumentError.value(step.id, "registry", "Duplicate setup step ID");
    }
  }
}
