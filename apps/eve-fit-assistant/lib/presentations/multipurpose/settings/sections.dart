part of "page.dart";

/// The section list and search use the same localized entries and availability rules.
class _Sections {
  _Sections(
    this.context,
    this.ref,
    this.settings, {
    required this.selfUpdate,
    required this.signedIn,
    required this.unread,
    required this.legacyOpen,
    required this.onExpand,
  });
  final BuildContext context;
  final WidgetRef ref;
  final AppSetting settings;
  final bool selfUpdate;
  final bool signedIn;
  final bool legacyOpen;
  final int unread;
  final VoidCallback onExpand;
  AppLocalizations get l => context.l10n;

  void _update(AppSetting Function(AppSetting) change) =>
      ref.read(appSettingServiceProvider.notifier).update(change);
  void _push(PageRouteInfo route) => unawaited(context.router.push(route));

  _Item _heading(String title) => _Item.block(
    Padding(
      padding: EdgeInsets.only(top: MediaQuery.sizeOf(context).height < 810 ? 16 : 24, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.theme.textTheme.labelLarge?.copyWith(
            color: context.theme.colorScheme.primary,
          ),
        ),
      ),
    ),
  );
  static const _divider = _Item.block(Divider(height: 1));

  List<_Item> items(_Group group, {StorageControls? storage, VersionDetails? version}) =>
      switch (group) {
        .appearance => _appearance(),
        .ships => _ships(),
        .data => _data(),
        .account => _account(),
        .storage => _storage(storage),
        .about => _version(version),
        .help => _help(),
      };

  List<_Item> _appearance() {
    final cards = _Item.choice(
      l.settingsCards,
      l.appSettingsPageWorkspaceTileStyleDescription,
      settings.workspaceTileStyle,
      {
        WorkspaceTileStyle.automatic: l.appSettingsPageWorkspaceTileStyleAutomatic,
        WorkspaceTileStyle.square: l.appSettingsPageWorkspaceTileStyleSquare,
        WorkspaceTileStyle.compact: l.appSettingsPageWorkspaceTileStyleCompact,
      },
      (v) => _update((s) => s.copyWith(workspaceTileStyle: v)),
    );
    final columns = _Item.choice(
      l.settingsColumns,
      l.appSettingsPageWorkspaceColumnModeDescription,
      settings.workspaceColumnMode,
      {
        WorkspaceColumnMode.automatic: l.appSettingsPageWorkspaceColumnModeAutomatic,
        WorkspaceColumnMode.forceList: l.appSettingsPageWorkspaceColumnModeForceList,
        WorkspaceColumnMode.forceTwoColumns: l.appSettingsPageWorkspaceColumnModeForceTwoColumns,
      },
      (v) => _update((s) => s.copyWith(workspaceColumnMode: v)),
    );
    return [
      _Item(
        l.settingsTextSize,
        const _ScalePreview(),
        "${l.appSettingsPageFontScaleTitle} ${l.settingsScaleHint}",
      ),
      _heading(l.settingsInterface),
      _Item(
        l.settingsLanguage,
        const _Language(),
        "${l.appSettingsPageLocaleTitle} ${l.settingsLanguageHint} ${config.Locale.values.map((v) => v.display).join(" ")}",
      ),
      _divider,
      _Item.row(
        l.settingsPresentation,
        l.settingsPresentationHint,
        const PresentationSelector(),
        terms:
            "${l.appSettingsPagePresentationLegacy} ${l.appSettingsPagePresentationMultipurpose}",
      ),
      _Item(
        l.settingsLegacyWorkspace,
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _Tonal(
            child: Column(
              children: [
                ListTile(
                  title: Text(l.settingsLegacyWorkspace),
                  subtitle: Text(l.settingsLegacyHint),
                  trailing: Icon(legacyOpen ? Icons.expand_less : Icons.expand_more),
                  onTap: onExpand,
                ),
                if (legacyOpen)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      children: [_divider.child, cards.child, _divider.child, columns.child],
                    ),
                  ),
              ],
            ),
          ),
        ),
        "${l.settingsLegacyHint} ${cards.title} ${cards.terms} ${columns.title} ${columns.terms}",
      ),
    ];
  }

  List<_Item> _ships() => [
    _heading(l.settingsViewer),
    _Item.choice(l.settingsModels, l.settingsModelsHint, settings.shipModelVariant, {
      ShipModelVariant.textured: l.shipModelVariantTextured,
      ShipModelVariant.geometryOnly: l.shipModelVariantGeometryOnly,
    }, (v) => _update((s) => s.copyWith(shipModelVariant: v))),
    _heading(l.settingsSelectors),
    _Item.choice(
      l.settingsGroupShips,
      l.settingsGroupShipsHint,
      settings.shipSelectListDisplayVariant,
      {
        TypeListDisplayVariant.marketGroup: l.useMarketGroupSelectList,
        TypeListDisplayVariant.category: l.useCategorySelectList,
      },
      (v) => _update((s) => s.copyWith(shipSelectListDisplayVariant: v)),
    ),
    _divider,
    _Item.choice(l.settingsBack, l.settingsBackHint, settings.typeListReturnBehavior, {
      TypeListReturnBehavior.previousPage: l.typeListReturnBehaviorPreviousPage,
      TypeListReturnBehavior.exit: l.typeListReturnBehaviorExit,
    }, (v) => _update((s) => s.copyWith(typeListReturnBehavior: v))),
    _heading(l.settingsGestures),
    _Item.choice(l.settingsSwipe, l.settingsSwipeHint, settings.listTileAntiScrollLevel, {
      ListTileAntiScrollLevel.closed: l.settingsOff,
      ListTileAntiScrollLevel.weak: "${l.appSettingsPageAntiScrollWeak} · 50%",
      ListTileAntiScrollLevel.medium: "${l.appSettingsPageAntiScrollMedium} · 33%",
      ListTileAntiScrollLevel.strong: "${l.appSettingsPageAntiScrollStrong} · 20%",
    }, (v) => _update((s) => s.copyWith(listTileAntiScrollLevel: v))),
  ];

  List<_Item> _data() {
    final config = settings.remoteContent;
    final channel = Channel.tryParse(config.channel) ?? Channel.defaultChannel;
    final testing = channel == Channel.testing;
    final cadence = effectiveTier(channel, DataCadence.parse(config.cadence));
    return [
      _heading(l.settingsGameUpdates),
      _Item.row(
        l.settingsChannel,
        l.appSettingsPageDataChannelDescription,
        FilledButton.tonalIcon(
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.keyboard_arrow_down),
          label: Text(
            testing
                ? l.appSettingsPageRemoteContentChannelTesting
                : l.appSettingsPageRemoteContentChannelStable,
          ),
          onPressed: () => unawaited(showChannelSwitchDialog(context)),
        ),
        terms:
            "${l.appSettingsPageRemoteContentChannelTesting} ${l.appSettingsPageRemoteContentChannelStable}",
      ),
      _divider,
      _Item.choice<DataCadence>(
        l.settingsFrequency,
        testing
            ? l.appSettingsPageRemoteContentCadenceTestingHint
            : l.appSettingsPageDataCadenceDescription,
        cadence,
        {
          DataCadence.immediate: l.appSettingsPageRemoteContentCadenceImmediate,
          DataCadence.weekly: l.appSettingsPageRemoteContentCadenceWeekly,
          DataCadence.monthly: l.appSettingsPageRemoteContentCadenceMonthly,
        },
        testing ? null : (v) => _update((s) => s.copyWith.remoteContent(cadence: v.value)),
      ),
      _heading(l.appSettingsPageSectionCheckout),
      _Item.row(
        l.appSettingsPageCheckoutImpactWarningTitle,
        l.appSettingsPageCheckoutImpactWarningDescription,
        Switch(
          value: settings.showCheckoutImpactWarnings,
          onChanged: (v) => unawaited(setCheckoutWarnings(context, ref, value: v)),
        ),
      ),
      if (!kIsWeb) ...[
        _heading(l.settingsPrices),
        _Item.choice(
          l.appSettingsPageMarketServerFallbackTitle,
          l.appSettingsPageMarketServerFallbackDescription,
          settings.marketServerFallback,
          {
            "": l.marketServerFallbackDefault,
            "serenity": l.marketServerSerenity,
            "tranquility": l.marketServerTranquility,
          },
          (v) => _update((s) => s.copyWith(marketServerFallback: v)),
        ),
      ],
    ];
  }

  List<_Item> _storage(StorageControls? controls) => [
    _Item(
      l.storageOverviewTitle,
      controls?.overview ?? const SizedBox.shrink(),
      "${l.storageMetadata} ${l.storageDownloadedLabel} ${l.storageOnDemandLabel}",
    ),
    _Item(
      l.settingTileDataSourcesTitle,
      Consumer(
        builder: (context, ref, _) {
          final active = ref.watch(activeCheckoutProvider).toNullable();
          return _Preference(
            l.settingTileDataSourcesTitle,
            active == null
                ? l.storageDatasourceManagementDesc
                : active.name[context.locale.languageCode] ?? active.serverId,
            FilledButton.tonal(
              onPressed: () => _push(const CheckoutManagementRoute()),
              child: Text(l.settingsManage),
            ),
          );
        },
      ),
      l.storageDatasourceManagementDesc,
    ),
    _Item(l.dataUpdateTileTitle, const DataUpdateTile(), l.dataUpdateTileUpdateAllTitle),
    if (storageRootEditable)
      _Item(
        l.appSettingsPageStorageRootTitle,
        const StorageRootTile(),
        l.appSettingsPageStorageRootDescription,
      ),
    _heading(l.storageOperationsTitle),
    if (controls?.progress case final progress?) _Item.block(progress),
    _Item.row(
      l.storageVerifyButton,
      controls?.verify.status ?? l.settingsVerifyHint,
      FilledButton.tonal(onPressed: controls?.verify.run, child: Text(l.accountVerifyButton)),
    ),
    if (controls?.issues case final issues?) _Item.block(issues),
    _divider,
    _Item.row(
      l.storageForceSyncButton,
      controls?.sync.status ?? l.settingsSyncHint,
      FilledButton.tonal(onPressed: controls?.sync.run, child: Text(l.checkoutCreateSyncNow)),
    ),
    _divider,
    _Item.row(
      l.settingsRemove,
      controls?.prune.status ?? l.settingsRemoveHint,
      FilledButton.tonal(onPressed: controls?.prune.run, child: Text(l.settingsReview)),
      terms: l.storagePruneButton,
    ),
    _divider,
    _Item.row(
      l.settingsClear,
      controls?.clear.status ?? l.settingsClearHint,
      TextButton(
        style: TextButton.styleFrom(foregroundColor: context.theme.colorScheme.error),
        onPressed: controls?.clear.run,
        child: Text(l.settingsClearAction),
      ),
    ),
  ];

  List<_Item> _account() => signedIn
      ? [
          _Item(
            l.accountSignedInSection,
            const SizedBox.shrink(),
            "${l.accountLogoutTileTitle} ${l.accountDeregisterTileTitle}",
          ),
        ]
      : [
          _Item.block(
            _Tonal(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ListTile(
                  leading: Icon(
                    Icons.account_circle_outlined,
                    size: 42,
                    color: context.theme.colorScheme.primary,
                  ),
                  title: Text(l.settingsPlatform, style: context.theme.textTheme.titleLarge),
                  subtitle: Text(l.settingsSignedOut),
                ),
              ),
            ),
          ),
          _Item.row(
            l.accountSignInTileTitle,
            l.accountSignInTileSubtitle,
            FilledButton(
              onPressed: () => _push(const AccountLoginRoute()),
              child: Text(l.accountSignInButton),
            ),
          ),
          _divider,
          _Item.row(
            l.settingsCreateAccount,
            l.accountRegisterTileSubtitle,
            FilledButton.tonal(
              onPressed: () => _push(AccountRegisterRoute()),
              child: Text(l.accountRegisterTileTitle),
            ),
          ),
          _heading(l.settingsPrivacy),
          for (final notice in [
            l.platformSecretsNotice,
            l.platformSecurityNotice,
            l.platformTrademarkNotice,
          ])
            _Item.block(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  notice,
                  style: context.theme.textTheme.bodyMedium?.copyWith(
                    color: context.theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ];

  List<_Item> _version(VersionDetails? info) => [
    _Item(
      l.versionPageAppVersion,
      _Tonal(child: info?.release ?? const SizedBox.shrink()),
      kIsWeb ? l.versionPageBuildNumber : l.versionPageCheckUpdateTitle,
    ),
    if (!kIsWeb) ...[
      _heading(l.settingsAppUpdates),
      _Item.row(
        l.appSettingsPageIgnoreBugfixUpdatesTitle,
        l.appSettingsPageIgnoreBugfixUpdatesDescription,
        Switch(
          value: settings.ignoreBugfixUpdates,
          onChanged: (v) => _update((s) => s.copyWith(ignoreBugfixUpdates: v)),
        ),
      ),
      if (selfUpdate) ...[
        _divider,
        _Item.row(
          l.appSettingsPageSilentUpdateTitle,
          l.appSettingsPageSilentUpdateDescription,
          Switch(
            value: settings.silentUpdate,
            onChanged: (v) => _update((s) => s.copyWith(silentUpdate: v)),
          ),
        ),
      ],
      _divider,
      _Item.row(
        l.versionPageReleaseNotes,
        l.versionPageReleaseNotesHint,
        Badge.count(
          count: unread,
          isLabelVisible: unread > 0,
          child: FilledButton.tonal(
            onPressed: () => _push(AnnouncementFeedRoute()),
            child: Text(l.settingsView),
          ),
        ),
      ),
    ],
    _heading(l.settingsVersionDetails),
    _Item(
      l.settingsVersionDetails,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (info != null)
            for (final row in [...info.app, ...info.data])
              _Stat(row.label, row.value, onTap: row.onTap),
        ],
      ),
      "${l.versionPagePackageName} ${l.versionPageSchemaVersion} ${l.versionPageBuildNumber} ${l.versionPageRrsVersion}",
    ),
    if (info?.developer case final developer?) _Item.block(developer),
  ];

  List<_Item> _help() {
    Widget external(String label, Future<void> Function(BuildContext) launch) =>
        FilledButton.tonalIcon(
          onPressed: () => unawaited(launch(context)),
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(label),
        );
    return [
      _heading(l.reportSectionGeneral),
      _Item.row(
        l.reportPageTitle,
        l.settingsFeedbackHint,
        FilledButton(
          onPressed: () => _push(ReportFeedbackRoute()),
          child: Text(l.settingsFeedbackAction),
        ),
      ),
      _divider,
      _Item.row(
        l.reportTileGitHub,
        l.reportTileGitHubDescription,
        external(l.settingsOpenGithub, ReportExternalLinksPage.openIssues),
      ),
      _divider,
      _Item.row(
        l.reportTileTencentForm,
        l.reportTileTencentFormDescription,
        external(l.settingsOpenForm, ReportExternalLinksPage.openForm),
      ),
      _heading(l.reportSectionSecurity),
      _Item.row(
        l.reportTileSecurityEmail,
        l.reportTileSecurityEmailDescription,
        external(l.settingsEmail, ReportExternalLinksPage.emailSecurity),
      ),
      _heading(l.settingsSupport),
      _Item.row(
        l.sponsorshipTileTitle,
        l.versionPageSponsorshipHint,
        external(l.sponsorshipTileTitle, openSponsorshipPage),
      ),
    ];
  }
}
