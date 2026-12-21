import "package:eve_fit_assistant/components/description_text.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_order_page.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/pages/item-detail/dogma_unit_display.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart" show attributeDebugViewProvider;
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

class MultipurposeItemDetailPage extends ConsumerWidget {
  const MultipurposeItemDetailPage(this.data, {super.key});
  final ItemDetailData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = data.type;
    final repo = ref.watch(repoCollectionProvider);
    final meta = repo?.getMetaGroup(type.metaGroupId);
    final group = repo?.getGroup(type.groupId);
    final category = group == null ? null : repo?.getCategory(group.categoryId);
    final market = type.hasMarketGroupId() ? repo?.getMarketGroup(type.marketGroupId) : null;
    final l = context.l10n;
    final t = EfaTokens.of(context);
    final wide = t.wide;
    final icon = EveIcon(icon: type.icon, overlayIcon: meta?.icon, size: 48);
    final info = <Widget>[
      if (!wide) ListTile(contentPadding: EdgeInsets.zero, leading: icon, title: Text(data.title)),
      if (ModelEntryBar.available(ref, type.typeId)) ModelEntryBar(typeId: type.typeId),
      if (isMarketable(repo, type.typeId) &&
          ref.watch(marketPriceServerProvider).asData?.value != null)
        _Panel(l.marketCenter, _MarketTile(type.typeId)),
      if (data.description?.trim().isNotEmpty ?? false)
        _Panel(
          l.itemDetailDescription,
          DescriptionText(
            text: data.description!,
            style: wide ? t.body : context.theme.textTheme.bodyMedium,
          ),
        ),
      if (type.traitSections.isNotEmpty) TraitCard(type: type, fitReference: data.fitReference),
      if (hasSlotSummary(ref, type.typeId)) SlotSummaryCard(typeId: type.typeId),
      if (!wide) ClassificationCard(type: type),
    ];
    final editors = <String, Widget>{
      l.itemDetailTabDynamic: ?data.dynamicEditor,
      l.itemDetailTabSpool: ?data.spoolEditor,
    };
    final attributes = _Attributes(data);
    final details = Column(
      key: const ValueKey("item-info"),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: t.panelGap,
      children: [
        ...info,
        if (type.requiredSkills.isNotEmpty)
          _Panel(l.itemDetailTabSkills, ItemSkillTree(type: type, fitReference: data.fitReference)),
      ],
    );
    final classification = [
      ?resolveLocalization(ref, category?.categoryName),
      ?resolveLocalization(ref, group?.groupName),
      ?resolveLocalization(ref, meta?.metaGroupName),
      ?resolveLocalization(ref, market?.marketGroupName),
      "${l.itemDetailTypeId} ${type.typeId}",
    ].join(" · ");
    // Keep the compact selection alive while the wide layout shows both panes.
    return DefaultTabController(
      length: 3 + editors.length,
      child: ItemDetailStyle(
        section: _Panel.new,
        row: (label, value) => _Metric(label, value, dense: true),
        child: Layout(
          title: data.title,
          notificationPredicate: wide ? defaultScrollNotificationPredicate : Layout.pageScroll,
          child: wide
              ? _WideItem(
                  header: Row(
                    children: [
                      icon,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data.title, style: t.pageTitle),
                            Text(classification, style: t.support),
                          ],
                        ),
                      ),
                    ],
                  ),
                  details: editors.isNotEmpty
                      ? DefaultTabController(
                          length: editors.length + 1,
                          child: _Tabs({l.itemDetailTabInfo: details, ...editors}),
                        )
                      : info.isEmpty && type.requiredSkills.isEmpty
                      ? null
                      : details,
                  attributes: data.attributes.isEmpty ? null : attributes,
                )
              : _Tabs({
                  l.itemDetailTabInfo: _Sections(info),
                  ...editors,
                  l.itemDetailTabAttributes: attributes,
                  l.itemDetailTabSkills: SkillTabContent(
                    type: type,
                    fitReference: data.fitReference,
                  ),
                }),
        ),
      ),
    );
  }
}

class _MarketTile extends ConsumerWidget {
  const _MarketTile(this.typeId);
  final int typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(marketQuoteProvider(typeId));
    final t = EfaTokens.of(context);
    String price(double? value) => quote.isLoading ? "…" : marketIsk(value);
    return Semantics(
      button: true,
      label: context.l10n.marketViewOrders,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          hoverColor: t.hover,
          borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
          onTap: () => showMarketOrders(context, typeId),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _Metric(context.l10n.marketSell, price(quote.value?.sell), dense: true),
                      _Metric(context.l10n.marketBuy, price(quote.value?.buy), dense: true),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WideItem extends StatelessWidget {
  const _WideItem({required this.header, required this.details, required this.attributes});
  final Widget header;
  final Widget? details;
  final Widget? attributes;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return ConsoleContentFrame(
      padding: EdgeInsets.only(top: t.topInset, bottom: t.sectionGap),
      child: CustomScrollView(
        key: const ValueKey("item-detail-wide-content"),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(bottom: t.sectionGap),
            sliver: SliverToBoxAdapter(child: header),
          ),
          if (details != null || attributes != null)
            SliverCrossAxisGroup(
              slivers: [
                if (details != null)
                  SliverCrossAxisExpanded(flex: 3, sliver: SliverToBoxAdapter(child: details)),
                if (details != null && attributes != null)
                  SliverConstrainedCrossAxis(
                    maxExtent: t.panelGap,
                    sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
                  ),
                if (attributes != null)
                  SliverCrossAxisExpanded(
                    flex: 2,
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              context.l10n.itemDetailTabAttributes.toUpperCase(),
                              style: t.groupLabel,
                            ),
                          ),
                        ),
                        attributes!,
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.parent,
    required this.child,
    this.subtitle,
    this.sidebar = const [],
  });
  final String title;
  final Widget parent;
  final Widget child;
  final String? subtitle;
  final List<Widget> sidebar;

  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final heading = Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.pageTitle),
              if (subtitle != null)
                Text(subtitle!, style: t.support, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
    return Layout(
      title: title,
      titleWidget: t.wide ? parent : null,
      child: ConsoleContentFrame(
        child: Column(
          children: [
            if (t.wide)
              Padding(
                padding: EdgeInsets.only(top: t.topInset, bottom: 24),
                child: heading,
              ),
            Expanded(
              child: Row(
                children: [
                  if (t.wide && sidebar.isNotEmpty) ...[
                    Expanded(flex: 36, child: _Sections(sidebar)),
                    SizedBox(width: t.panelGap),
                  ],
                  Expanded(key: const ValueKey("detail-body"), flex: 64, child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs(this.tabs);
  final Map<String, Widget> tabs;
  @override
  Widget build(BuildContext context) {
    final wide = EfaTokens.of(context).wide;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final scroll =
                wide ||
                tabs.length > 3 ||
                MediaQuery.textScalerOf(context).scale(14) * tabs.length * 8 > constraints.maxWidth;
            return TabBar(
              isScrollable: scroll,
              tabAlignment: scroll ? TabAlignment.start : TabAlignment.fill,
              labelPadding: EdgeInsets.symmetric(horizontal: scroll ? 16 : 4),
              tabs: [for (final label in tabs.keys) Tab(text: label)],
            );
          },
        ),
        if (wide)
          ListenableBuilder(
            listenable: DefaultTabController.of(context),
            builder: (context, _) => Padding(
              padding: const EdgeInsets.only(top: 16),
              child: tabs.values.elementAt(DefaultTabController.of(context).index),
            ),
          )
        else
          Expanded(child: TabBarView(children: tabs.values.toList())),
      ],
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections(this.children);
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return ListView(
      primary: false,
      padding: EdgeInsets.symmetric(horizontal: t.wide ? 0 : 16, vertical: 16),
      children: [
        for (final child in children)
          Padding(
            padding: EdgeInsets.only(bottom: t.panelGap),
            child: child,
          ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel(this.title, this.child);
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => _Surface(_InfoSection(title, child));
}

class _Surface extends StatelessWidget {
  const _Surface(this.child);
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return Container(
      padding: t.wide ? t.panelPadding : null,
      decoration: t.wide
          ? BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(EfaTokens.panelRadius),
            )
          : null,
      child: child,
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection(this.title, this.child);
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.wide ? title.toUpperCase() : title,
          style: t.wide
              ? t.groupLabel
              : theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(
    this.label,
    this.value, {
    this.tone,
    this.subtitle,
    this.icon,
    this.onTap,
    this.showChevron = true,
    this.dense = false,
    this.emphasis = false,
    this.horizontalPadding = 0,
  });
  final String label;
  final String value;
  final ValueTone? tone;
  final String? subtitle;
  final Widget? icon;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool dense;
  final bool emphasis;
  final double horizontalPadding;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final theme = context.theme;
    final color = switch (tone) {
      ValueTone.positive => t.positive,
      ValueTone.negative => theme.colorScheme.error,
      null => theme.colorScheme.onSurface,
    };
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.wide ? t.rowTitle : theme.textTheme.bodyLarge),
        if (subtitle?.isNotEmpty ?? false)
          Text(
            subtitle!,
            style: t.wide
                ? t.support
                : theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
      ],
    );
    final number = Text(
      value,
      textAlign: TextAlign.end,
      style:
          (emphasis
                  ? t.metric
                  : t.wide
                  ? t.body
                  : theme.textTheme.bodyMedium)
              ?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
    );
    final body = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: dense
            ? 32
            : t.wide
            ? t.rowMinHeight
            : 56,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: dense ? 4 : 8),
        child: Row(
          children: [
            if (icon != null) ...[icon!, const SizedBox(width: 12)],
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (emphasis ||
                      constraints.maxWidth < MediaQuery.textScalerOf(context).scale(215)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [name, number],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: name),
                      const SizedBox(width: 10),
                      Expanded(child: number),
                    ],
                  );
                },
              ),
            ),
            if (onTap != null && showChevron) const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
    return onTap == null
        ? body
        : Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap, child: body),
          );
  }
}

class _Attributes extends StatelessWidget {
  const _Attributes(this.data);
  final ItemDetailData data;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    final list = SliverList.separated(
      itemCount: data.attributes.length,
      separatorBuilder: (_, _) =>
          t.wide ? Divider(height: 1, color: t.border) : const SizedBox.shrink(),
      itemBuilder: (context, i) => Consumer(
        builder: (context, ref, _) {
          final a = data.attributes[i];
          final current = a.currentValue;
          String format(double value) => formatItemDetailDogmaValue(context, ref, a.unit, value);
          final lines = [
            ?a.debugSubtitle,
            if (current != null && current != a.staticValue)
              "${context.l10n.itemDetailAttributeBaseValue}: ${format(a.staticValue)}",
          ];
          return ColoredBox(
            color: t.wide ? t.panel : Colors.transparent,
            child: _Metric(
              a.displayName,
              format(current ?? a.staticValue),
              showChevron: false,
              horizontalPadding: t.wide ? 20 : 16,
              icon: a.attribute == null ? null : EveIcon(icon: a.attribute!.icon),
              subtitle: lines.isEmpty ? null : lines.join("\n"),
              tone: current == null
                  ? null
                  : attributeDeltaTone(
                      attribute: a.attribute,
                      baseValue: a.staticValue,
                      currentValue: current,
                    ),
              onTap: () => showAttributeDetailPage(
                context,
                typeId: data.type.typeId,
                attributeId: a.attributeId,
                fitReference: data.fitReference,
              ),
            ),
          );
        },
      ),
    );
    return t.wide
        ? list
        : CustomScrollView(
            slivers: [
              SliverPadding(padding: const EdgeInsets.symmetric(vertical: 16), sliver: list),
            ],
          );
  }
}

class MultipurposeAttributeDetailPage extends ConsumerWidget {
  const MultipurposeAttributeDetailPage(this.data, {super.key});
  final AttributeDetailData data;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final base = data.staticValue;
    final current = data.current?.value;
    final attribute = data.attribute;
    final tone = current == null || base == null
        ? null
        : attributeDeltaTone(attribute: attribute, baseValue: base, currentValue: current);
    String format(double value) => formatItemDetailDogmaValue(context, ref, data.unit, value);
    final summary = _Panel(
      l.itemDetailAttributes,
      Column(
        children: [
          if (current != null)
            _Metric(l.itemDetailAttributeCurrentValue, format(current), tone: tone, emphasis: true),
          _Metric(
            l.itemDetailAttributeBaseValue,
            base == null ? l.itemDetailUnavailable : format(base),
            emphasis: current == null,
          ),
          if (current != null && base != null && canFormatDogmaUnitDelta(data.unit))
            _Metric(
              l.itemDetailAttributeDelta,
              formatDogmaUnitDelta(context, ref, data.unit, baseValue: base, currentValue: current),
              tone: tone,
            ),
        ],
      ),
    );
    final wide = EfaTokens.of(context).wide;
    final modifiers = data.current?.trackedModifiers;
    final description = attribute?.description;
    final overview = [
      summary,
      if (description != null && description.isNotEmpty)
        _Panel(
          l.itemDetailDescription,
          DescriptionText(text: description, style: context.theme.textTheme.bodyMedium),
        ),
      _Panel(
        l.itemDetailAttributeType,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TypeNameText(typeId: data.typeId),
            if (ref.watch(attributeDebugViewProvider))
              SelectableText(attributeDebugIdentifier(data.attributeId, attribute)),
          ],
        ),
      ),
    ];
    return _Frame(
      title: data.title,
      parent: TypeNameText(typeId: data.typeId),
      subtitle: l.itemDetailAttributeOverview,
      sidebar: overview,
      child: _Sections([
        if (!wide) ...overview,
        _Panel(
          l.itemDetailEffectChain,
          modifiers == null || modifiers.isEmpty
              ? Text(l.itemDetailNoEffectChain)
              : Column(
                  children: [
                    for (final modifier in modifiers)
                      _EffectRow(
                        data,
                        describeModifier(
                          context,
                          ref,
                          modifier,
                          attribute,
                          data.fit,
                          data.emulated,
                        ),
                      ),
                  ],
                ),
        ),
      ]),
    );
  }
}

class _EffectRow extends StatelessWidget {
  const _EffectRow(this.data, this.effect);
  final AttributeDetailData data;
  final ModifierDescription effect;
  @override
  Widget build(BuildContext context) => _Metric(
    effect.sourceLabel,
    effect.appliedDisplay.primary,
    subtitle: [
      if (effect.detail != effect.sourceLabel) effect.detail,
      ?effect.appliedDisplay.secondary,
      if (effect.hasPenalty && effect.penaltyChangedValue) context.l10n.itemDetailPenalty,
    ].join(" · "),
    tone: effect.appliedTone,
    onTap: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _EffectPage(data, effect))),
  );
}

class _EffectPage extends StatelessWidget {
  const _EffectPage(this.data, this.effect);
  final AttributeDetailData data;
  final ModifierDescription effect;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final applied = effect.appliedDisplay;
    final target = _Panel(
      l.itemDetailApplied,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TypeNameText(typeId: data.typeId),
          _Metric(
            data.title,
            applied.primary,
            subtitle: applied.secondary,
            tone: effect.appliedTone,
            emphasis: true,
            onTap: () => Navigator.of(context).pop(),
          ),
          if (effect.detail != effect.sourceLabel) Text(effect.detail),
        ],
      ),
    );
    return _Frame(
      title: effect.sourceLabel,
      parent: Text(data.title),
      sidebar: [target],
      child: _Sections([
        if (!EfaTokens.of(context).wide) target,
        _Panel(
          l.itemDetailEffectChain,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Metric(
                l.itemDetailModifierValueSource,
                effect.sourceDisplay.primary,
                subtitle: effect.sourceDisplay.secondary,
              ),
              _Metric(
                l.itemDetailModifierValueTransformed,
                effect.transformedDisplay.primary,
                subtitle: effect.transformedDisplay.secondary,
              ),
              _Metric(
                effect.hasPenalty
                    ? l.itemDetailModifierValueAppliedAfterPenalty
                    : l.itemDetailApplied,
                applied.primary,
                subtitle: applied.secondary,
                tone: effect.appliedTone,
              ),
              if (applied.explanation case final explanation?) Text(explanation),
            ],
          ),
        ),
        if (effect.hasPenalty && effect.penaltyChangedValue)
          _Panel(l.itemDetailPenalty, Text(l.itemDetailModifierStackingPenaltyHint)),
      ]),
    );
  }
}
