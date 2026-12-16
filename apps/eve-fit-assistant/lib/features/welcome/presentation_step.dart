import "package:eve_fit_assistant/components/wizard/wizard.dart";
import "package:eve_fit_assistant/features/welcome/setup_flow.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

/// Selects the application presentation during initial setup or offers the
/// multipurpose presentation to an existing installation.
class PresentationStepPage extends StatefulWidget {
  const PresentationStepPage({
    required this.mode,
    required this.currentPresentation,
    required this.onSelect,
    required this.onSkip,
    this.onBack,
    super.key,
  });

  final SetupFlowMode mode;
  final AppPresentation currentPresentation;
  final ValueChanged<AppPresentation> onSelect;
  final VoidCallback onSkip;
  final VoidCallback? onBack;

  @override
  State<PresentationStepPage> createState() => _PresentationStepPageState();
}

class _PresentationStepPageState extends State<PresentationStepPage> {
  late AppPresentation _selected = widget.mode == SetupFlowMode.upgrade
      ? AppPresentation.multipurpose
      : widget.currentPresentation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isUpgrade = widget.mode == SetupFlowMode.upgrade;
    final theme = Theme.of(context);
    final tokens = WizardTokens.of(context);

    return WizardScaffold(
      title: isUpgrade ? l10n.welcomePresentationUpgradeTitle : l10n.welcomePresentationFreshTitle,
      subtitle: isUpgrade
          ? l10n.welcomePresentationUpgradeSubtitle
          : l10n.welcomePresentationFreshSubtitle,
      primaryLabel: l10n.welcomeContinueButton,
      onPrimary: () => widget.onSelect(_selected),
      secondaryActions: [
        if (widget.onBack case final onBack?)
          WizardAction(label: l10n.welcomeBackButton, onPressed: onBack),
        WizardAction(
          label: isUpgrade ? l10n.welcomePresentationNotNowButton : l10n.welcomeSkipButton,
          onPressed: widget.onSkip,
        ),
      ],
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.welcomePresentationIntro, style: theme.textTheme.bodyMedium),
          SizedBox(height: tokens.spacingLg),
          WizardOptionList(
            children: [
              WizardOptionTile(
                title: l10n.welcomePresentationNew,
                badge: l10n.welcomePresentationRecommended,
                subtitle: l10n.welcomePresentationNewDescription,
                selected: _selected == AppPresentation.multipurpose,
                onTap: () => setState(() => _selected = AppPresentation.multipurpose),
              ),
              WizardOptionTile(
                title: l10n.welcomePresentationLegacy,
                subtitle: l10n.welcomePresentationLegacyDescription,
                selected: _selected == AppPresentation.legacy,
                onTap: () => setState(() => _selected = AppPresentation.legacy),
              ),
            ],
          ),
          SizedBox(height: tokens.spacingLg),
          Text(
            l10n.welcomePresentationHint,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
