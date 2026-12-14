import "package:eve_fit_assistant/components/wizard/wizard.dart";
import "package:eve_fit_assistant/features/welcome/setup_flow.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Selects the application presentation during initial setup or offers the
/// multipurpose presentation to an existing installation.
class PresentationStepPage extends StatelessWidget {
  const PresentationStepPage({
    required this.mode,
    required this.currentPresentation,
    required this.onSelect,
    required this.onKeepCurrent,
    required this.onSkip,
    this.onBack,
    super.key,
  });

  final SetupFlowMode mode;
  final AppPresentation currentPresentation;
  final ValueChanged<AppPresentation> onSelect;
  final VoidCallback onKeepCurrent;
  final VoidCallback onSkip;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isUpgrade = mode == SetupFlowMode.upgrade;

    return WizardScaffold(
      title: isUpgrade ? l10n.welcomePresentationUpgradeTitle : l10n.welcomePresentationFreshTitle,
      subtitle: isUpgrade
          ? l10n.welcomePresentationUpgradeSubtitle
          : l10n.welcomePresentationFreshSubtitle,
      primaryLabel: isUpgrade
          ? l10n.welcomePresentationTryNewButton
          : l10n.welcomePresentationUseNewButton,
      onPrimary: () => onSelect(AppPresentation.multipurpose),
      secondaryActions: [
        if (onBack case final onBack?)
          WizardAction(label: l10n.welcomeBackButton, onPressed: onBack),
        WizardAction(
          label: isUpgrade ? l10n.welcomePresentationNotNowButton : l10n.welcomeSkipButton,
          onPressed: onSkip,
        ),
      ],
      content: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: isUpgrade ? onKeepCurrent : () => onSelect(AppPresentation.legacy),
          child: Text(
            isUpgrade
                ? currentPresentation == AppPresentation.legacy
                      ? l10n.welcomePresentationKeepLegacyButton
                      : l10n.welcomePresentationKeepCurrentButton
                : l10n.welcomePresentationUseLegacyButton,
          ),
        ),
      ),
    );
  }
}
