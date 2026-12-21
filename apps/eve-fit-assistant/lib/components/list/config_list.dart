import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:flutter/material.dart";

class ConfigListView extends StatelessWidget {
  const ConfigListView({required this.children, this.allowColumns = false, super.key});

  final List<ConfigListTile> children;
  final bool allowColumns;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    if (!t.wide) {
      return ListView(padding: const EdgeInsets.only(bottom: 24), children: children);
    }
    final sections = <Widget>[];
    var group = <ConfigListTile>[];
    void finishGroup() {
      if (group.isEmpty) return;
      if (sections.lastOrNull is ConfigListPanel) sections.add(SizedBox(height: t.panelGap));
      sections.add(ConfigListPanel(group));
      group = [];
    }

    for (final tile in children) {
      if (tile is _ConfigListTileSpace || tile is _ConfigListTileTitle) finishGroup();
      if (tile is _ConfigListTileSpace) {
        sections.add(tile);
      } else {
        group.add(tile);
      }
    }
    finishGroup();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth * EfaTokens.contentWidthFactor).clamp(
          0.0,
          allowColumns ? EfaTokens.contentMaxWidth : 800.0,
        );
        final split = allowColumns && width >= 44 * MediaQuery.textScalerOf(context).scale(14);
        return ListView(
          padding: EdgeInsets.fromLTRB(
            (constraints.maxWidth - width) / 2,
            children.firstOrNull is _ConfigListTileSpace ? 0 : t.topInset,
            (constraints.maxWidth - width) / 2,
            children.lastOrNull is _ConfigListTileSpace ? 0 : 24,
          ),
          children: !split
              ? sections
              : [
                  Wrap(
                    spacing: t.panelGap,
                    runSpacing: t.panelGap,
                    children: [
                      for (final panel in sections.whereType<ConfigListPanel>())
                        SizedBox(width: (width - t.panelGap) / 2, child: panel),
                    ],
                  ),
                ],
        );
      },
    );
  }
}

/// Console surface without list-specific typography or dividers.
class ConsolePanel extends StatelessWidget {
  const ConsolePanel({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: t.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: t.border),
        borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
      ),
      child: child,
    );
  }
}

class ConfigListPanel extends StatelessWidget {
  const ConfigListPanel(this.tiles, {super.key});
  final List<ConfigListTile> tiles;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return ConsolePanel(
      child: ListTileTheme.merge(
        contentPadding: EdgeInsets.symmetric(horizontal: t.panelPadding.horizontal / 2),
        titleTextStyle: t.rowTitle,
        subtitleTextStyle: t.support,
        iconColor: t.secondaryText,
        minTileHeight: t.rowMinHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, tile) in tiles.indexed) ...[
              if (index > 0 && tiles[index - 1] is! _ConfigListTileTitle)
                Divider(height: 1, color: t.border, indent: 16, endIndent: 16),
              tile,
            ],
          ],
        ),
      ),
    );
  }
}

sealed class ConfigListTile extends StatelessWidget {
  const factory ConfigListTile.space(num height) = _ConfigListTileSpace;

  const factory ConfigListTile.title(String title) = _ConfigListTileTitle;

  const factory ConfigListTile.item({
    required String title,
    Widget? icon,
    int count,
    String? subtitle,
    Widget? trailing,
    bool fillCell,
    bool enabled,
    void Function()? onTap,
  }) = _ConfigListTileItem;

  const factory ConfigListTile.custom(Widget child) = _ConfigListTileCustom;

  const ConfigListTile._();
}

class _ConfigListTileSpace extends ConfigListTile {
  const _ConfigListTileSpace(this.height) : super._();
  final num height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height.toDouble());
}

class _ConfigListTileTitle extends ConfigListTile {
  const _ConfigListTileTitle(this.title) : super._();
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    if (!t.wide) {
      final theme = Theme.of(context);
      return Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
      );
    }
    return Padding(
      padding: t.panelPadding.copyWith(bottom: 6),
      child: Semantics(header: true, child: Text(title.toUpperCase(), style: t.groupLabel)),
    );
  }
}

class ConfigListIcon extends StatelessWidget {
  const ConfigListIcon({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    if (!t.wide) return child;
    return Ink(
      width: t.iconWell,
      height: t.iconWell,
      decoration: BoxDecoration(
        color: t.icon,
        borderRadius: BorderRadius.circular(EfaTokens.iconRadius),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: t.accent, size: EfaTokens.toolIconSize),
        child: child,
      ),
    );
  }
}

class _ConfigListTileItem extends ConfigListTile {
  const _ConfigListTileItem({
    required this.title,
    this.icon,
    this.count = 0,
    this.subtitle,
    this.trailing,
    this.fillCell = false,
    this.enabled = true,
    this.onTap,
  }) : super._();
  final Widget? icon;
  final int count;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool fillCell;
  final bool enabled;

  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final tile = ListTile(
      leading: icon == null ? null : ConfigListIcon(child: icon!),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing:
          trailing ??
          (count > 0
              ? Badge.count(count: count)
              : !t.wide || onTap == null
              ? null
              : const Icon(Icons.chevron_right)),
      enabled: enabled,
      onTap: fillCell ? null : onTap,
    );
    if (!fillCell) return tile;
    // The cell owns the hit area; center the whole tile at its natural height.
    return InkWell(
      onTap: enabled ? onTap : null,
      hoverColor: t.hover,
      child: Center(child: tile),
    );
  }
}

class _ConfigListTileCustom extends ConfigListTile {
  const _ConfigListTileCustom(this.child) : super._();
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
