import "package:eve_fit_assistant/features/welcome/setup_flow.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  group("setup step registry", () {
    test("fresh installs receive ordered steps without unavailable storage", () {
      final steps = resolveFreshInstallSteps(
        buildSetupStepRegistry(storageRootEditable: false),
      );

      expect(steps.map((step) => step.id), [
        "language",
        presentationSetupStepId,
        "channel",
        "server",
        "provisioning",
      ]);
    });

    test("storage retains its registry position when available", () {
      final steps = resolveFreshInstallSteps(buildSetupStepRegistry(storageRootEditable: true));

      expect(steps.map((step) => step.id), [
        "language",
        presentationSetupStepId,
        "storage",
        "channel",
        "server",
        "provisioning",
      ]);
    });

    test("only unacknowledged upgrade-eligible steps are resolved", () {
      final registry = buildSetupStepRegistry(storageRootEditable: false);

      expect(resolveUpgradeSteps(registry, const {}).map((step) => step.id), [
        presentationSetupStepId,
      ]);
      expect(
        resolveUpgradeSteps(registry, const {presentationSetupStepId: 1}),
        isEmpty,
      );
      expect(
        resolveUpgradeSteps(registry, const {presentationSetupStepId: 2}),
        isEmpty,
      );
    });

    test("a deliberate revision can offer an upgrade step again", () {
      const registry = [
        SetupStepDefinition(id: presentationSetupStepId, revision: 2, offerOnUpgrade: true),
      ];

      expect(
        resolveUpgradeSteps(registry, const {presentationSetupStepId: 1}).single.revision,
        2,
      );
      expect(resolveUpgradeSteps(registry, const {presentationSetupStepId: 2}), isEmpty);
    });

    test("optional fresh-install steps can still participate in upgrades", () {
      const registry = [
        SetupStepDefinition(
          id: "future-feature",
          includeOnFreshInstall: false,
          offerOnUpgrade: true,
        ),
      ];

      expect(resolveFreshInstallSteps(registry), isEmpty);
      expect(resolveUpgradeSteps(registry, const {}).single.id, "future-feature");
    });

    test("duplicate IDs and invalid revisions are rejected", () {
      const duplicateIds = [
        SetupStepDefinition(id: "duplicate"),
        SetupStepDefinition(id: "duplicate"),
      ];
      const invalidRevision = [SetupStepDefinition(id: "invalid", revision: 0)];

      expect(() => resolveFreshInstallSteps(duplicateIds), throwsArgumentError);
      expect(() => resolveFreshInstallSteps(invalidRevision), throwsArgumentError);
    });
  });
}
