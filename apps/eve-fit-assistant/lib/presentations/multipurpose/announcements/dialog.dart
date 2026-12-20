import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/presentations/multipurpose/announcements/reader.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";

typedef AnnouncementChoice = ({bool dismiss, bool details});

class StartupNotice extends StatefulWidget {
  const StartupNotice({required this.title, required this.body, super.key});
  final String title;
  final String body;

  @override
  State<StartupNotice> createState() => _StartupNoticeState();
}

class _StartupNoticeState extends State<StartupNotice> {
  bool _dismiss = false;

  void _finish({required bool details}) =>
      Navigator.of(context).pop<AnnouncementChoice>((dismiss: _dismiss, details: details));

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
    );
    final close = Text(context.l10n.close);
    final details = Text(context.l10n.showDetails);
    return AlertDialog(
      scrollable: true,
      backgroundColor: tokens.wide ? tokens.panel : null,
      shape: tokens.wide
          ? RoundedRectangleBorder(
              side: BorderSide(color: tokens.border),
              borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
            )
          : null,
      insetPadding: const EdgeInsets.all(24),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tokens.wide) ...[
            Row(
              children: [
                Icon(Icons.campaign_outlined, color: tokens.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.announcementFeedTitle.toUpperCase(),
                    style: tokens.groupLabel,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Text(widget.title, style: tokens.wide ? tokens.sectionTitle : null),
        ],
      ),
      content: SizedBox(
        width: 432,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnnouncementMarkdown(data: widget.body),
            const SizedBox(height: 16),
            CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.dontShowAgain, style: context.theme.textTheme.bodyMedium),
              value: _dismiss,
              onChanged: (value) => setState(() => _dismiss = value ?? false),
            ),
          ],
        ),
      ),
      actions: [
        if (tokens.wide) ...[
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              shape: shape,
              side: BorderSide(color: tokens.control),
            ),
            onPressed: () => _finish(details: false),
            child: close,
          ),
          FilledButton(
            style: FilledButton.styleFrom(shape: shape),
            onPressed: () => _finish(details: true),
            child: details,
          ),
        ] else ...[
          TextButton(onPressed: () => _finish(details: false), child: close),
          TextButton(onPressed: () => _finish(details: true), child: details),
        ],
      ],
    );
  }
}
