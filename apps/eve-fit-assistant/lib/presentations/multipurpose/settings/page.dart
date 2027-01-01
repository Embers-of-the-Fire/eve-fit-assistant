import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/config/list_tile_anti_scroll.dart";
import "package:eve_fit_assistant/config/locale.dart" as config;
import "package:eve_fit_assistant/config/storage_root.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/config/workspace_layout.dart";
import "package:eve_fit_assistant/constant/links.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/account/providers.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/app_update/platform/update_platform.dart";
import "package:eve_fit_assistant/features/locale_switch/locale_switch_dialog.dart";
import "package:eve_fit_assistant/features/remote_content/cadence.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/features/remote_content/channel_switch_dialog.dart";
import "package:eve_fit_assistant/pages/report/external_links_page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/setting/account/page.dart";
import "package:eve_fit_assistant/pages/setting/app-settings/page.dart";
import "package:eve_fit_assistant/pages/setting/data/data_update_tile.dart";
import "package:eve_fit_assistant/pages/setting/data/storage.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/version/page.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/model_asset.dart" show ShipModelVariant;
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

part "controls.dart";
part "sections.dart";

enum _Group { appearance, ships, data, storage, account, about, help }

typedef _Destination = ({IconData icon, String title, String hint});
typedef _Result = ({_Group group, String title, String hint, String? target});

class DesktopSettingsPage extends ConsumerStatefulWidget {
  const DesktopSettingsPage({super.key});

  @override
  ConsumerState<DesktopSettingsPage> createState() => _DesktopSettingsState();
}

class _DesktopSettingsState extends ConsumerState<DesktopSettingsPage> {
  final _search = TextEditingController();
  final _rows = <(_Group, String), GlobalKey>{};
  final _groups = ScrollController();
  final _selection = GlobalKey();
  _Group _selected = _Group.appearance;
  bool _legacyOpen = false;
  bool _visitedStorage = false;
  String? _highlight;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    _groups.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    _queryChanged("");
  }

  void _queryChanged(String value) {
    if (_groups.hasClients) _groups.jumpTo(0);
    setState(() {});
  }

  void _open(_Group group, [String? target]) {
    final l = context.l10n;
    FocusScope.of(context).unfocus();
    _timer?.cancel();
    setState(() {
      _search.clear();
      _selected = group;
      _visitedStorage |= group == _Group.storage;
      _legacyOpen |= target == l.settingsLegacyWorkspace;
      _highlight = target;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final selected = _selection.currentContext;
      if (selected != null) {
        unawaited(
          Scrollable.ensureVisible(
            selected,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ),
        );
      }
      final row = target == null ? null : _rows[(group, target)]?.currentContext;
      if (row != null) {
        unawaited(Scrollable.ensureVisible(row, alignment: .4));
        Focus.of(row).traversalDescendants.firstOrNull?.requestFocus();
      }
    });
    if (target != null) {
      _timer = Timer(const Duration(milliseconds: 1800), () => setState(() => _highlight = null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = context.theme;
    final size = MediaQuery.sizeOf(context);
    final inset = size.height < 810 ? 22.0 : (size.width * .024).clamp(22.0, 38.0);
    final identity = ref.watch(platformIdentityProvider);
    final account = identity.value;
    final unread = kIsWeb ? 0 : ref.watch(unreadAnnouncementCountProvider);
    final destinations = <_Group, _Destination>{
      .appearance: (
        icon: Icons.desktop_windows_outlined,
        title: l.settingsAppearance,
        hint: l.settingsAppearanceHint,
      ),
      .ships: (icon: Icons.navigation_outlined, title: l.settingsShips, hint: l.settingsShipsHint),
      .data: (
        icon: Icons.dataset_outlined,
        title: kIsWeb ? l.settingsGameData : l.settingsData,
        hint: kIsWeb ? l.settingsGameDataHint : l.settingsDataHint,
      ),
      .storage: (
        icon: Icons.storage_outlined,
        title: l.settingsStorage,
        hint: l.settingsStorageHint,
      ),
      .account: (
        icon: Icons.account_circle_outlined,
        title: l.accountPageTitle,
        hint: account == null ? l.settingsAccountHint : l.accountSignedInSection,
      ),
      .about: (
        icon: Icons.info_outline,
        title: l.settingsAboutGroup,
        hint: kIsWeb ? l.settingsVersionWebHint : l.settingsVersionHint,
      ),
      .help: (icon: Icons.feedback_outlined, title: l.settingsHelp, hint: l.settingsHelpHint),
    };
    final sections = _Sections(
      context,
      ref,
      ref.watch(appSettingServiceProvider),
      selfUpdate: !kIsWeb && ref.watch(appUpdatePlatformAdapterProvider).supportsSelfUpdate,
      signedIn: account != null,
      unread: unread,
      legacyOpen: _legacyOpen,
      onExpand: () => setState(() => _legacyOpen = !_legacyOpen),
    );
    final query = _search.text.trim().toLowerCase();
    final words = query.split(RegExp(r"\s+"));
    bool matches(String value) => words.every(value.toLowerCase().contains);
    final results = <_Result>[];
    for (final MapEntry(key: group, value: dest) in destinations.entries) {
      if (query.isEmpty || matches(dest.title)) {
        results.add((group: group, title: dest.title, hint: dest.hint, target: null));
      } else {
        // Use the visible rows as the index, without mounting inactive sections.
        for (final item in sections.items(group)) {
          if (item.title.isNotEmpty && matches("${dest.title} ${item.title} ${item.terms}")) {
            results.add((group: group, title: item.title, hint: dest.title, target: item.title));
          }
        }
      }
    }

    Widget heading(String title, {bool list = false}) => Padding(
      padding: EdgeInsets.fromLTRB(
        list ? 14 : 0,
        inset,
        list ? 14 : 0,
        size.height < 810 ? 16 : 20,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(title, style: theme.textTheme.titleLarge)),
          ),
          if (list && query.isNotEmpty)
            Semantics(liveRegion: true, child: Text("${results.length}")),
        ],
      ),
    );
    Widget listEntry(_Result result) {
      final dest = destinations[result.group]!;
      final selected = result.group == _selected && query.isEmpty;
      final colors = theme.colorScheme;
      return Padding(
        key: selected ? _selection : null,
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: selected ? colors.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            selected: selected,
            contentPadding: EdgeInsets.symmetric(horizontal: size.width < 1180 ? 10 : 14),
            minLeadingWidth: 22,
            horizontalTitleGap: size.width < 1180 ? 10 : 14,
            minTileHeight: size.height < 810 ? 66 : 72,
            leading: Badge.count(
              count: unread,
              isLabelVisible: unread > 0 && result.group == _Group.about && query.isEmpty,
              child: Icon(dest.icon, size: 22),
            ),
            title: Text(
              result.title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: selected ? colors.onPrimaryContainer : colors.onSurface,
              ),
            ),
            subtitle: Text(
              result.hint,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                color: selected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => _open(result.group, result.target),
          ),
        ),
      );
    }

    Widget body(_Group group, List<_Item> items) => SingleChildScrollView(
      key: PageStorageKey(group),
      primary: false,
      padding: EdgeInsets.fromLTRB(inset, 4, inset, inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            if (item.title.isNotEmpty)
              Focus(
                skipTraversal: true,
                child: DecoratedBox(
                  key: _rows.putIfAbsent((group, item.title), GlobalKey.new),
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: _selected == group && item.title == _highlight
                        ? Border.all(color: theme.colorScheme.primary, width: 2)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: item.child,
                ),
              )
            else
              item.child,
        ],
      ),
    );
    Widget active() => switch (_selected) {
      _Group.storage => const SizedBox.shrink(),
      _Group.about => MultipurposeVersionPage(
        builder: (info) => body(.about, sections.items(.about, version: info)),
      ),
      _Group.account when identity.isLoading => const Center(child: CircularProgressIndicator()),
      _Group.account when account != null => SignedInAccount(identity: account),
      _ => body(_selected, sections.items(_selected)),
    };

    return DesktopPane(
      title: l.frontPageTitleSetting,
      onAccount: () => _open(.account),
      search: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clearSearch},
        child: TextField(
          controller: _search,
          onChanged: _queryChanged,
          onSubmitted: (_) {
            if (results.isNotEmpty) _open(results.first.group, results.first.target);
          },
          decoration: DesktopPane.decoration(context, l.settingsSearch).copyWith(
            suffixIcon: _search.text.isEmpty
                ? const Center(widthFactor: 1, child: Text("/"))
                : IconButton(
                    tooltip: l.typeSearchClear,
                    onPressed: _clearSearch,
                    icon: const Icon(Icons.clear),
                  ),
          ),
        ),
      ),
      collection: SizedBox(
        width: (size.width * .23).clamp(276.0, 388.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              heading(query.isEmpty ? l.settingsPreferences : l.manualResults, list: true),
              Expanded(
                child: SingleChildScrollView(
                  controller: _groups,
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    children: [
                      for (final result in results) ...[
                        if (query.isEmpty && result.group == _Group.about)
                          const Divider(height: 32, indent: 14, endIndent: 14),
                        listEntry(result),
                      ],
                      if (results.isEmpty)
                        Column(
                          children: [
                            const SizedBox(height: 32),
                            const Icon(Icons.search_off, size: 32),
                            const SizedBox(height: 12),
                            Text(l.settingsNoMatches),
                            TextButton(onPressed: _clearSearch, child: Text(l.typeSearchClear)),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 840 + 2 * inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: heading(destinations[_selected]!.title),
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Keep the operation lock and progress alive across group changes.
                    if (_visitedStorage)
                      Visibility(
                        visible: _selected == _Group.storage,
                        maintainState: true,
                        child: StorageManagementBody(
                          overviewBuilder: _StorageSummary.new,
                          builder: (storage) =>
                              body(.storage, sections.items(.storage, storage: storage)),
                        ),
                      ),
                    if (_selected != _Group.storage) active(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
