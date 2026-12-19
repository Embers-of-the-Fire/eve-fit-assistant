import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/features/announcements/models/models.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/announcements/state/state.dart";
import "package:eve_fit_assistant/pages/announcements/refresh.dart";
import "package:eve_fit_assistant/presentations/multipurpose/announcements/reader.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/fp.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeAnnouncementFeedPage extends ConsumerStatefulWidget {
  const MultipurposeAnnouncementFeedPage({super.key, this.initialRecordId});
  final String? initialRecordId;

  @override
  ConsumerState<MultipurposeAnnouncementFeedPage> createState() => _FeedState();
}

class _FeedState extends ConsumerState<MultipurposeAnnouncementFeedPage> {
  late String? _selected = widget.initialRecordId;

  void _back() => setState(() => _selected = null);

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final feed = ref.watch(announcementFeedProvider);
    final selected = feed.value?.firstWhereOrNull((entry) => entry.id == _selected);
    final reading = !tokens.wide && selected != null;
    final title = context.l10n.announcementFeedTitle;
    final body = feed.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(
        error: error is ErrorInfo ? error : Errors.unexpected(),
        actions: [
          ElevatedButton(
            onPressed: () => ref.invalidate(announcementRawFeedProvider),
            child: Text(context.l10n.retry),
          ),
        ],
      ),
      data: (records) {
        if (records.isEmpty) return Center(child: Text(context.l10n.announcementNoEntries));
        if (reading) return AnnouncementReader(record: selected);
        final current = selected ?? records.first;
        final list = RefreshIndicator(
          onRefresh: () => refreshAnnouncements(context, ref),
          child: ListView.builder(
            key: const PageStorageKey("announcement-list"),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return _Entry(
                record: record,
                selected: tokens.wide && current.id == record.id,
                onTap: () {
                  ref.read(announcementStateServiceProvider.notifier).markRead(record.id);
                  setState(() => _selected = record.id);
                },
              );
            },
          ),
        );
        if (!tokens.wide) {
          return Column(
            children: [
              Material(
                color: tokens.navigation,
                child: SizedBox(width: double.infinity, child: _Actions(records)),
              ),
              Expanded(child: list),
            ],
          );
        }
        final count = records.where((entry) => !entry.isRead).length;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Panel(
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: tokens.panelPadding,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 12,
                          children: [
                            Text(
                              context.l10n.announcementInbox.toUpperCase(),
                              style: tokens.groupLabel,
                            ),
                            Text(
                              context.l10n.announcementUnread(count: count),
                              style: tokens.support,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(child: list),
                  ],
                ),
              ),
            ),
            SizedBox(width: tokens.panelGap),
            Expanded(
              flex: 2,
              child: _Panel(child: AnnouncementReader(record: current)),
            ),
          ],
        );
      },
    );
    return PopScope(
      canPop: !reading,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && reading) _back();
      },
      child: Layout(
        leading: reading ? BackButton(onPressed: _back) : null,
        title: reading ? selected.title : title,
        actions: tokens.wide && (feed.value?.isNotEmpty ?? false)
            ? [_Actions(feed.requireValue), const SizedBox(width: 16)]
            : null,
        child: tokens.wide
            ? Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width * .05),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: tokens.topInset),
                      child: body,
                    ),
                  ),
                ),
              )
            : body,
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Material(
      color: tokens.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tokens.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: child,
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions(this.records);
  final List<AnnouncementRecord> records;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final ids = records.map((record) => record.id);
    Widget action(IconData icon, String text, VoidCallback onPressed) {
      if (!tokens.wide) {
        return TextButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(text));
      }
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: tokens.control),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(text),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: tokens.wide ? 8 : 0,
      children: [
        action(
          Icons.done_all,
          context.l10n.documentMarkAllRead,
          () => ref.read(announcementStateServiceProvider.notifier).markAllRead(ids),
        ),
        action(
          Icons.remove_done,
          context.l10n.documentMarkAllUnread,
          () => ref.read(announcementStateServiceProvider.notifier).markUnread(ids),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.record, required this.selected, required this.onTap});
  final AnnouncementRecord record;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final title = Row(
      children: [
        Expanded(
          child: Text(
            record.title,
            style: tokens.wide
                ? tokens.rowTitle.copyWith(color: selected ? tokens.accent : tokens.primaryText)
                : null,
          ),
        ),
        if (!record.isRead) ...[
          const SizedBox(width: 8),
          Icon(
            Icons.circle,
            size: 8,
            color: tokens.accent,
            semanticLabel: context.l10n.announcementUnread(count: 1),
          ),
        ],
      ],
    );
    final subtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (record.summary.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(record.summary, style: tokens.wide ? tokens.support : null),
        ],
        const SizedBox(height: 6),
        AnnouncementMetadata(record: record),
      ],
    );
    if (!tokens.wide) {
      return ListTile(
        title: title,
        subtitle: subtitle,
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      );
    }
    return Semantics(
      selected: selected,
      button: true,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? tokens.selected : null,
          border: Border(top: BorderSide(color: tokens.border)),
        ),
        child: InkWell(
          hoverColor: tokens.hover,
          onTap: onTap,
          child: Padding(
            padding: tokens.panelPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, subtitle],
            ),
          ),
        ),
      ),
    );
  }
}
