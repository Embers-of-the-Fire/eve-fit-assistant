import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/dialog/confirm_dialog.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/constant/links.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart"
    show unreadAnnouncementCountProvider;
import "package:eve_fit_assistant/features/app_update/app_update_gate.dart"
    show AppReleaseUpdateDialog;
import "package:eve_fit_assistant/features/app_update/check_updates.dart";
import "package:eve_fit_assistant/features/app_update/errors.dart";
import "package:eve_fit_assistant/features/remote_content/cadence.dart";
import "package:eve_fit_assistant/pages/router.dart"
    show AnnouncementFeedRoute, DeveloperSettingsRoute;
import "package:eve_fit_assistant/storage/repo/models/models.dart" show CheckoutRegistryEntry;
import "package:eve_fit_assistant/storage/repo/providers.dart"
    show activeCheckoutProvider, appReleaseCheckStatusProvider;
import "package:eve_fit_assistant/storage/repo/release_sync.dart";
import "package:eve_fit_assistant/storage/repo/repo_version.dart" show currentSchemaVersion;
import "package:eve_fit_assistant/storage/repo/resource_resolution.dart"
    show kResourceResolutionSchemaVersion;
import "package:eve_fit_assistant/storage/setting/setting.dart"
    show appSettingServiceProvider, developerModeProvider;
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:package_info_plus/package_info_plus.dart";

typedef VersionRow = ({String label, String value, VoidCallback? onTap});
typedef VersionDetails = ({
  Widget release,
  List<VersionRow> app,
  List<VersionRow> data,
  Widget? developer,
});

class MultipurposeVersionPage extends ConsumerStatefulWidget {
  const MultipurposeVersionPage({this.builder, super.key});
  final Widget Function(VersionDetails)? builder;

  @override
  ConsumerState<MultipurposeVersionPage> createState() => _MultipurposeVersionPageState();
}

class _MultipurposeVersionPageState extends ConsumerState<MultipurposeVersionPage> {
  late final Future<PackageInfo> _packageInfoFuture;
  int _versionTapCount = 0;
  Timer? _versionTapResetTimer;
  bool _checking = false;
  ErrorInfo? _checkError;

  @override
  void initState() {
    super.initState();
    _packageInfoFuture = PackageInfo.fromPlatform();
  }

  @override
  void dispose() {
    _versionTapResetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appSetting = ref.watch(appSettingServiceProvider);
    final developerMode = ref.watch(developerModeProvider);
    final activeCheckout = ref.watch(activeCheckoutProvider).toNullable();
    // Update detection and the changelog are not served on web; skip the
    // announcement feed read so it is never triggered there.
    final unreadCount = kIsWeb ? 0 : ref.watch(unreadAnnouncementCountProvider);

    final content = FutureBuilder<PackageInfo>(
      future: _packageInfoFuture,
      builder: (context, snapshot) {
        final info = snapshot.data;
        final loading = info == null;
        final l10n = context.l10n;
        final appRows = <VersionRow>[
          (
            label: l10n.versionPageAppVersion,
            value: info?.version ?? l10n.loading,
            onTap: () => _onVersionRowTapped(context),
          ),
          (
            label: l10n.versionPageBuildNumber,
            value: info?.buildNumber ?? l10n.loading,
            onTap: null,
          ),
          (
            label: l10n.versionPagePackageName,
            value: info?.packageName ?? l10n.loading,
            onTap: null,
          ),
        ];
        final storageRows = <VersionRow>[
          (
            label: l10n.versionPageSchemaVersion,
            value: currentSchemaVersion.toString(),
            onTap: null,
          ),
          (
            label: l10n.versionPageRrsVersion,
            value: kResourceResolutionSchemaVersion.toString(),
            onTap: null,
          ),
          (
            label: l10n.versionPageActiveData,
            value: _activeCheckoutLabel(context, activeCheckout),
            onTap: null,
          ),
          (label: l10n.versionPageChannel, value: appSetting.remoteContent.channel, onTap: null),
          (
            label: l10n.versionPageCadence,
            value: switch (DataCadence.parse(appSetting.remoteContent.cadence)) {
              DataCadence.immediate => l10n.appSettingsPageRemoteContentCadenceImmediate,
              DataCadence.weekly => l10n.appSettingsPageRemoteContentCadenceWeekly,
              DataCadence.monthly => l10n.appSettingsPageRemoteContentCadenceMonthly,
            },
            onTap: null,
          ),
        ];

        if (widget.builder case final builder?) {
          final identity = _AppIdentity(info: info, loading: loading);
          final release = kIsWeb
              ? identity
              : _AppUpdateControl(
                  checking: _checking,
                  checkError: _checkError,
                  onCheck: _checkForUpdates,
                  identity: identity,
                );
          return builder((
            release: release,
            app: appRows,
            data: storageRows,
            developer: developerMode ? const _DeveloperPanel() : null,
          ));
        }
        final tokens = EfaTokens.of(context);
        final application = _InfoSection(title: l10n.versionPageApplicationSection, rows: appRows);
        final data = _InfoSection(title: l10n.storageDataManagementTitle, rows: storageRows);
        final support = _SupportPanel(unreadCount: unreadCount);
        return SingleChildScrollView(
          padding: EdgeInsets.only(top: tokens.wide ? tokens.topInset : 0, bottom: 24),
          child: ConsoleContentFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tokens.wide) ...[
                  Semantics(
                    header: true,
                    child: Text(l10n.versionPageTitle, style: tokens.pageTitle),
                  ),
                  const SizedBox(height: 24),
                ],
                _ReleaseOverview(
                  info: info,
                  loading: loading,
                  checking: _checking,
                  checkError: _checkError,
                  onCheck: _checkForUpdates,
                ),
                const SizedBox(height: 16),
                if (tokens.wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [application, const SizedBox(height: 16), support],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: data),
                    ],
                  )
                else ...[
                  application,
                  const SizedBox(height: 18),
                  data,
                  const SizedBox(height: 18),
                  support,
                ],
                if (developerMode) ...[const SizedBox(height: 16), const _DeveloperPanel()],
              ],
            ),
          ),
        );
      },
    );
    return widget.builder == null
        ? Layout(title: context.l10n.versionPageTitle, child: content)
        : content;
  }

  Future<void> _checkForUpdates() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _checkError = null;
    });
    final failure = await checkAppReleaseUpdates(ref);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checkError = failure;
    });
  }

  String _activeCheckoutLabel(BuildContext context, CheckoutRegistryEntry? entry) {
    if (entry == null) return context.l10n.versionPageNotApplicable;
    final localizedName = entry.name[context.locale.toString()];
    if (localizedName != null && localizedName.isNotEmpty) return localizedName;
    return entry.serverId;
  }

  void _onVersionRowTapped(BuildContext context) {
    if (ref.read(appSettingServiceProvider).developerMode) return;

    _versionTapResetTimer?.cancel();
    _versionTapCount++;
    _versionTapResetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _versionTapCount = 0);
    });

    if (_versionTapCount >= 5) {
      _versionTapResetTimer?.cancel();
      _versionTapCount = 0;
      unawaited(_showEnableDeveloperModeDialog(context));
    }
  }

  Future<void> _showEnableDeveloperModeDialog(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.l10n.developerModeEnableConfirmTitle,
      content: Text(context.l10n.developerModeEnableConfirmDescription),
    );
    if (!confirmed || !context.mounted) return;
    ref
        .read(appSettingServiceProvider.notifier)
        .update((setting) => setting.copyWith(developerMode: true));
  }
}

class _ReleaseOverview extends StatelessWidget {
  const _ReleaseOverview({
    required this.info,
    required this.loading,
    required this.checking,
    required this.onCheck,
    this.checkError,
  });

  final PackageInfo? info;
  final bool loading;
  final bool checking;
  final ErrorInfo? checkError;
  final Future<void> Function() onCheck;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final identity = _AppIdentity(info: info, loading: loading);
    final updateControl = _AppUpdateControl(
      checking: checking,
      checkError: checkError,
      onCheck: onCheck,
    );
    if (!tokens.wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [identity, if (!kIsWeb) updateControl],
      );
    }
    return ConsolePanel(
      child: kIsWeb
          ? identity
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: identity),
                  VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                  Expanded(child: updateControl),
                ],
              ),
            ),
    );
  }
}

class _AppIdentity extends StatelessWidget {
  const _AppIdentity({required this.info, required this.loading});

  final PackageInfo? info;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final theme = Theme.of(context);
    final size = tokens.wide ? 64.0 : 56.0;
    return Padding(
      padding: tokens.wide ? const EdgeInsets.all(20) : const EdgeInsets.fromLTRB(16, 20, 16, 14),
      child: Row(
        children: [
          Container(
            width: size,
            height: size,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              border: Border.all(color: tokens.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : const Image(image: AssetImage("logo/logo.png"), fit: BoxFit.cover),
          ),
          SizedBox(width: tokens.wide ? 16 : 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info?.appName ?? context.l10n.appTitle,
                  style: tokens.wide
                      ? tokens.sectionTitle
                      : theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      "v${info?.version ?? context.l10n.loading}",
                      style: tokens.wide ? tokens.support : theme.textTheme.bodyMedium,
                    ),
                    if (!loading)
                      Text(
                        context.l10n.versionPageBuildLabel(buildNumber: info!.buildNumber),
                        style: tokens.wide ? tokens.support : theme.textTheme.bodyMedium,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppUpdateControl extends ConsumerWidget {
  const _AppUpdateControl({
    required this.checking,
    required this.onCheck,
    this.checkError,
    this.identity,
  });

  final Widget? identity;

  final bool checking;
  final ErrorInfo? checkError;
  final Future<void> Function() onCheck;

  Future<void> _openUpdate(BuildContext context, ReleaseCheckUpdateAvailable status) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AppReleaseUpdateDialog(release: status.release),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = EfaTokens.of(context);
    final l10n = context.l10n;
    final statusAsync = ref.watch(appReleaseCheckStatusProvider);
    final status = statusAsync.value;
    final busy = checking || statusAsync.isLoading;
    final failure =
        checkError ?? (statusAsync.hasError ? appUpdateCheckError(statusAsync.error!) : null);
    final hasError = failure != null;
    final availableStatus = !hasError && status is ReleaseCheckUpdateAvailable ? status : null;
    final available = availableStatus != null;
    final warning = status is ReleaseCheckAheadOfRemote || status is ReleaseCheckDowngradeGuarded;
    final isError = hasError || warning;
    final title = availableStatus != null
        ? l10n.versionPageUpdateAvailable(version: availableStatus.release.version)
        : l10n.versionPageCheckUpdateTitle;
    final subtitle = available
        ? l10n.versionPageUpdateManualDownloadHint
        : switch (status) {
            _ when busy => l10n.versionPageCheckUpdateChecking,
            _ when failure != null => formatInlineError(
              failure,
              locale: context.locale.languageCode,
            ),
            ReleaseCheckUpToDate() => l10n.versionPageCheckUpdateUpToDate,
            ReleaseCheckAheadOfRemote(:final remoteVersion) => l10n.versionPageCheckUpdateAhead(
              version: remoteVersion,
            ),
            ReleaseCheckDowngradeGuarded(:final release) =>
              l10n.versionPageCheckUpdateDowngradeGuarded(version: release.version),
            _ => l10n.versionPageCheckUpdateUnavailable,
          };
    final statusColor = isError
        ? Theme.of(context).colorScheme.error
        : available || busy
        ? tokens.accent
        : status is ReleaseCheckUpToDate
        ? tokens.positive
        : tokens.secondaryText;
    final actionLabel = available
        ? l10n.versionPageViewUpdate
        : hasError
        ? l10n.versionPageCheckUpdateActionRetry
        : l10n.versionPageCheckUpdateActionCheck;
    final actionChild = busy && !available
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: tokens.accent),
          )
        : Text(actionLabel);
    void onPressed() {
      if (availableStatus != null) {
        unawaited(_openUpdate(context, availableStatus));
      } else {
        unawaited(onCheck());
      }
    }

    if (identity case final app?) {
      final button = FilledButton(
        onPressed: busy && !available ? null : onPressed,
        child: busy || hasError || available ? actionChild : Text(title),
      );
      return LayoutBuilder(
        builder: (context, bounds) {
          final stack = bounds.maxWidth < MediaQuery.textScalerOf(context).scale(540);
          final control = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: button,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stack) ...[
                app,
                control,
              ] else
                Row(
                  children: [
                    Expanded(child: app),
                    control,
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Text(
                  subtitle,
                  style: context.theme.textTheme.bodyMedium?.copyWith(color: statusColor),
                ),
              ),
            ],
          );
        },
      );
    }
    return Material(
      color: available
          ? tokens.selected
          : tokens.wide
          ? tokens.navigation
          : Colors.transparent,
      child: Padding(
        padding: tokens.wide
            ? const EdgeInsets.symmetric(horizontal: 20, vertical: 18)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ConfigListIcon(
              child: Icon(
                isError
                    ? Icons.warning_amber_outlined
                    : available
                    ? Icons.system_update_alt
                    : Icons.update,
                color: statusColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: tokens.wide
                        ? tokens.rowTitle
                        : Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 7),
                        decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          subtitle,
                          style: tokens.support.copyWith(
                            color: isError ? statusColor : tokens.secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (tokens.wide)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(64, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
                  ),
                ),
                onPressed: busy && !available ? null : onPressed,
                child: actionChild,
              )
            else
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
                  ),
                ),
                onPressed: busy && !available ? null : onPressed,
                child: actionChild,
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.rows});

  final String title;
  final List<({String label, String value, VoidCallback? onTap})> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(title),
        if (tokens.wide) const SizedBox(height: 6),
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const _RowDivider(),
          _InfoRow(label: row.label, value: row.value, onTap: row.onTap),
        ],
        if (tokens.wide) const SizedBox(height: 6),
      ],
    );
    return tokens.wide ? ConsolePanel(child: content) : content;
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: tokens.wide
            ? tokens.panelPadding.copyWith(bottom: 0)
            : const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          tokens.wide ? title.toUpperCase() : title,
          style: tokens.wide
              ? tokens.groupLabel
              : Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final theme = Theme.of(context);
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: tokens.wide ? tokens.rowMinHeight : 56),
      child: Padding(
        padding: tokens.wide
            ? const EdgeInsets.symmetric(horizontal: 20, vertical: 14)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: tokens.wide
                    ? tokens.body.copyWith(color: tokens.secondaryText)
                    : theme.textTheme.bodyMedium?.copyWith(color: tokens.secondaryText),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: tokens.wide
                    ? tokens.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      )
                    : theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.primaryText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, hoverColor: tokens.hover, child: content),
    );
  }
}

class _SupportPanel extends StatelessWidget {
  const _SupportPanel({required this.unreadCount});

  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final l10n = context.l10n;
    final actions = <Widget>[
      if (!kIsWeb)
        _ActionTile(
          title: l10n.versionPageReleaseNotes,
          hint: l10n.versionPageReleaseNotesHint,
          icon: Icons.new_releases_outlined,
          unreadCount: unreadCount,
          onTap: () => unawaited(context.router.push(AnnouncementFeedRoute())),
        ),
      _ActionTile(
        title: l10n.sponsorshipTileTitle,
        hint: l10n.versionPageSponsorshipHint,
        icon: Icons.volunteer_activism_outlined,
        trailingIcon: Icons.open_in_new,
        onTap: () => unawaited(openSponsorshipPage(context)),
      ),
    ];
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(l10n.versionPageSupportSection),
        if (tokens.wide) const SizedBox(height: 6),
        if (tokens.wide)
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final split = actions.length == 2 && constraints.maxWidth >= 34 * 14 * textScale;
              if (!split) return _StackedActions(actions: actions);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: actions.first),
                    VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                    Expanded(child: actions.last),
                  ],
                ),
              );
            },
          )
        else
          _StackedActions(actions: actions),
      ],
    );
    return tokens.wide ? ConsolePanel(child: content) : content;
  }
}

class _DeveloperPanel extends StatelessWidget {
  const _DeveloperPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel("Developer"),
        if (tokens.wide) const SizedBox(height: 6),
        _ActionTile(
          title: "Developer Settings",
          hint: "Diagnostics and experimental tools",
          icon: Icons.developer_mode,
          onTap: () => unawaited(context.router.push(const DeveloperSettingsRoute())),
        ),
      ],
    );
    return tokens.wide ? ConsolePanel(child: content) : content;
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.title,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.unreadCount = 0,
    this.trailingIcon = Icons.chevron_right,
  });

  final String title;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;
  final int unreadCount;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return ListTile(
      leading: ConfigListIcon(child: Icon(icon, color: tokens.accent)),
      title: Text(title),
      subtitle: tokens.wide ? null : Text(hint),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (unreadCount > 0) ...[Badge.count(count: unreadCount), const SizedBox(width: 8)],
          Icon(trailingIcon, size: 20, color: tokens.secondaryText),
        ],
      ),
      onTap: onTap,
      contentPadding: EdgeInsets.symmetric(horizontal: tokens.wide ? 20 : 16),
      horizontalTitleGap: 12,
      minLeadingWidth: tokens.wide ? tokens.iconWell : 24,
      minTileHeight: tokens.wide ? 66 : null,
      titleTextStyle: tokens.wide ? tokens.rowTitle : null,
      subtitleTextStyle: tokens.wide ? tokens.support : null,
      hoverColor: tokens.hover,
    );
  }
}

class _StackedActions extends StatelessWidget {
  const _StackedActions({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, action) in actions.indexed) ...[
        if (index > 0) const _RowDivider(),
        action,
      ],
    ],
  );
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    final tokens = EfaTokens.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.wide ? 20 : 16),
      child: Divider(height: 1, thickness: 1, color: tokens.border),
    );
  }
}
