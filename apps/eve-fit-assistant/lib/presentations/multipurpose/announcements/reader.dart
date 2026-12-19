import "dart:async";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/features/announcements/models/models.dart";
import "package:eve_fit_assistant/features/announcements/repository/body_provider.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/deeplink/app_link_handler.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/version.dart";
import "package:flutter/material.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:intl/intl.dart";

class AnnouncementMetadata extends ConsumerWidget {
  const AnnouncementMetadata({required this.record, super.key});
  final AnnouncementRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final bundled = record.source == AnnouncementEntrySource.bundled;
    final min = record.minAppVersion;
    final installed = min == null ? null : ref.watch(appVersionProvider).value;
    return DefaultTextStyle(
      style: tokens.wide
          ? tokens.support
          : context.theme.textTheme.bodySmall!.copyWith(color: tokens.secondaryText),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(
            bundled ? Icons.phone_android_outlined : Icons.cloud_outlined,
            size: 16,
            color: tokens.secondaryText,
          ),
          Text(
            bundled
                ? context.l10n.announcementSourceBundled
                : context.l10n.announcementSourceRemote,
          ),
          const Text("·"),
          Text(DateFormat.yMMMd(context.locale.toString()).format(record.publishedAt.toLocal())),
          if (record.appVersion case final version?)
            Text(context.l10n.documentVersionBadge(version: version)),
          if (min != null && installed != null && isAppVersionBelow(installed, min))
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: context.theme.colorScheme.error),
                const SizedBox(width: 6),
                Flexible(child: Text(context.l10n.documentMinAppVerWarning(version: min))),
              ],
            ),
        ],
      ),
    );
  }
}

class AnnouncementReader extends ConsumerWidget {
  const AnnouncementReader({required this.record, super.key});
  final AnnouncementRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final provider = announcementBodyProvider(record.bodyHash);
    return ListView(
      key: ValueKey(record.id),
      primary: false,
      padding: tokens.wide
          ? EdgeInsets.all(tokens.sectionGap)
          : const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      children: [
        AnnouncementMetadata(record: record),
        if (tokens.wide) ...[
          const SizedBox(height: 12),
          Text(record.title, style: tokens.pageTitle),
          Divider(height: 40, color: tokens.border),
        ] else
          const SizedBox(height: 20),
        ref
            .watch(provider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AppErrorView(
                error: error is ErrorInfo ? error : Errors.unexpected(),
                actions: [
                  ElevatedButton(
                    onPressed: () => ref.invalidate(provider),
                    child: Text(context.l10n.announcementBodyLoadRetry),
                  ),
                ],
              ),
              data: (data) =>
                  AnnouncementMarkdown(data: data == null || data.isEmpty ? record.summary : data),
            ),
      ],
    );
  }
}

class AnnouncementMarkdown extends ConsumerWidget {
  const AnnouncementMarkdown({required this.data, super.key});
  final String data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    return MarkdownBody(
      data: data,
      softLineBreak: true,
      styleSheet: MarkdownStyleSheet.fromTheme(context.theme).copyWith(
        p: tokens.wide
            ? tokens.body.copyWith(color: tokens.navigationText)
            : context.theme.textTheme.bodyLarge,
        a: TextStyle(color: tokens.accent, decoration: TextDecoration.underline),
        strong: TextStyle(color: tokens.primaryText, fontWeight: FontWeight.bold),
        blockSpacing: 16,
      ),
      onTapLink: (_, href, _) {
        if (href != null) unawaited(ref.read(appLinkHandlerProvider).open(context, href));
      },
    );
  }
}
