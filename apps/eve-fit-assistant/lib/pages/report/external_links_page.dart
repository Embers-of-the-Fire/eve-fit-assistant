import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:url_launcher/url_launcher.dart";

@RoutePage()
class ReportExternalLinksPage extends ConsumerWidget {
  const ReportExternalLinksPage({super.key});

  static const _githubIssuesUrl = "https://github.com/Embers-of-the-Fire/eve-fit-assistant/issues";
  static const _tencentFormUrl = "https://docs.qq.com/form/page/DV0JsUURRU054Y3pY";
  static const _tencentSheetUrl = "https://docs.qq.com/sheet/DV25JV2VxS2J2Q2dj?tab=q1br0o";
  static const _securityEmail = "security@efa-tech.dev";
  static const _securityEmailSubject = "[EFA/Security] Vulnerability Report";
  static const _securityQQ = "3562377918";
  static const _qqOfficial = "1031146601";

  static Future<void> openIssues(BuildContext context) =>
      _openUrl(context, Uri.parse(_githubIssuesUrl));
  static Future<void> openForm(BuildContext context) =>
      _openUrl(context, Uri.parse(_tencentFormUrl));
  static Future<void> emailSecurity(BuildContext context) => _openUrl(
    context,
    Uri(
      scheme: "mailto",
      path: _securityEmail,
      queryParameters: {"subject": _securityEmailSubject},
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) => Layout(
    title: context.l10n.reportExternalChannelsTitle,
    child: ConfigListView(
      children: [
        const ConfigListTile.space(20),
        ConfigListTile.title(context.l10n.reportSectionGeneral),
        ConfigListTile.item(
          icon: const Icon(Icons.bug_report_outlined),
          title: context.l10n.reportTileGitHub,
          subtitle: context.l10n.reportTileGitHubDescription,
          onTap: () => openIssues(context),
        ),
        ConfigListTile.item(
          icon: const Icon(Icons.description_outlined),
          title: context.l10n.reportTileTencentForm,
          subtitle: context.l10n.reportTileTencentFormDescription,
          onTap: () => openForm(context),
        ),
        ConfigListTile.item(
          icon: const Icon(Icons.table_chart_outlined),
          title: context.l10n.reportTileTencentSheet,
          subtitle: context.l10n.reportTileTencentSheetDescription,
          onTap: () => _openUrl(context, Uri.parse(_tencentSheetUrl)),
        ),
        ConfigListTile.title(context.l10n.reportSectionCommunity),
        ConfigListTile.item(
          icon: const Icon(Icons.chat_outlined),
          title: context.l10n.reportTileQQOfficial,
          subtitle: context.l10n.reportTileQQOfficialDescription,
          onTap: () => _copyQQ(context, _qqOfficial),
        ),
        ConfigListTile.title(context.l10n.reportSectionSecurity),
        ConfigListTile.item(
          icon: const Icon(Icons.email_outlined),
          title: context.l10n.reportTileSecurityEmail,
          subtitle: context.l10n.reportTileSecurityEmailDescription,
          onTap: () => emailSecurity(context),
        ),
        ConfigListTile.item(
          icon: const Icon(Icons.lock_outlined),
          title: context.l10n.reportTileSecurityQQ,
          subtitle: context.l10n.reportTileSecurityQQDescription,
          onTap: () => _copyQQ(context, _securityQQ),
        ),
      ],
    ),
  );

  static Future<void> _openUrl(BuildContext context, Uri uri) async {
    try {
      final didLaunch = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!didLaunch && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formatInlineError(Errors.reportOpenLinkFailed(), locale: context.locale.languageCode),
            ),
          ),
        );
      }
    } on Object catch (cause, stackTrace) {
      error("Failed to open external report link", error: cause, stackTrace: stackTrace);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formatInlineError(Errors.reportOpenLinkFailed(), locale: context.locale.languageCode),
            ),
          ),
        );
      }
    }
  }

  void _copyQQ(BuildContext context, String qqNumber) {
    unawaited(
      Clipboard.setData(ClipboardData(text: qqNumber))
          .then((_) {
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(context.l10n.reportCopyQQSuccess)));
            }
          })
          .catchError((Object cause, StackTrace stackTrace) {
            error("Failed to copy report contact", error: cause, stackTrace: stackTrace);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    formatInlineError(
                      Errors.reportCopyContactFailed(),
                      locale: context.locale.languageCode,
                    ),
                  ),
                ),
              );
            }
          }),
    );
  }
}
