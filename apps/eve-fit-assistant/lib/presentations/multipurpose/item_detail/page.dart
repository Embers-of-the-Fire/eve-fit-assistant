import "package:eve_fit_assistant/components/description_text.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/inspector.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/reading_list.dart";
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

enum _View { overview, traits, attributes, skills, dynamic, spool, chain, calculation }

class MultipurposeItemDetailPage extends ConsumerWidget {
  const MultipurposeItemDetailPage(this.data, {this.origin, this.onBack, super.key});
  final ItemDetailData data;
  final String? origin;
  final VoidCallback? onBack;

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
    final icon = EveIcon(
      icon: type.icon,
      overlayIcon: meta?.icon,
      size: EfaTokens.identityIconSize,
    );
    final classification = [
      ?resolveLocalization(ref, category?.categoryName),
      ?resolveLocalization(ref, group?.groupName),
      ?resolveLocalization(ref, market?.marketGroupName),
      ?resolveLocalization(ref, meta?.metaGroupName),
    ].join(" · ");
    final server = isMarketable(repo, type.typeId)
        ? ref.watch(marketPriceServerProvider).asData?.value
        : null;
    final overview = _Sections([
      if (ModelEntryBar.available(ref, type.typeId)) ModelEntryBar(typeId: type.typeId),
      if (server != null)
        _InfoSection(l.marketCenter, _MarketTile(type.typeId, marketCaption(context, server))),
      if (data.description?.trim().isNotEmpty ?? false)
        _InfoSection(
          l.itemDetailDescription,
          DescriptionText(
            text: data.description!,
            style: t.wide ? t.body : context.theme.textTheme.bodyMedium,
          ),
        ),
      if (hasSlotSummary(ref, type.typeId))
        SlotSummaryCard(typeId: type.typeId, includeHardpoints: true),
      if (!t.wide || MediaQuery.sizeOf(context).height < 560)
        ClassificationCard(type: type)
      else ...[
        _Metric(l.itemDetailTypeId, "${type.typeId}", dense: true),
        if (market != null)
          _Metric(
            l.itemDetailMarketGroup,
            resolveLocalization(ref, market.marketGroupName) ?? "${market.marketGroupId}",
            dense: true,
          ),
      ],
    ]);
    final inspector = Inspector(
      singlePane: onBack != null,
      key: ValueKey(type.typeId),
      overview: InspectorSection(_View.overview, l.inspectorOverview, overview),
      perspectives: [
        if (type.traitSections.isNotEmpty)
          InspectorSection(
            _View.traits,
            l.itemDetailTraits,
            _Sections([TraitCard(type: type, fitReference: data.fitReference)]),
            icon: Icons.layers_outlined,
          ),
        if (data.attributes.isNotEmpty)
          InspectorSection.sliver(
            _View.attributes,
            l.itemDetailTabAttributes,
            _Attributes(data),
            icon: Icons.bar_chart,
          ),
        if (type.requiredSkills.isNotEmpty)
          InspectorSection(
            _View.skills,
            l.itemDetailTabSkills,
            _Sections([ItemSkillTree(type: type, fitReference: data.fitReference)]),
            icon: Icons.school_outlined,
          ),
        if (data.dynamicEditor case final editor?)
          InspectorSection(
            _View.dynamic,
            l.itemDetailTabDynamic,
            _Sections([editor]),
            icon: Icons.tune,
          ),
        if (data.spoolEditor case final editor?)
          InspectorSection(
            _View.spool,
            l.itemDetailTabSpool,
            _Sections([editor]),
            icon: Icons.speed,
          ),
      ],
    );
    return ItemDetailStyle(
      section: _InfoSection.new,
      row: (label, value) => _Metric(label, value, dense: true),
      child: onBack == null
          ? ViewportWorkspace(
              title: data.title,
              returnLabel: origin != null && origin != data.title
                  ? Text(origin!)
                  : data.fitReference != null
                  ? Text(l.frontPageTitleFitting)
                  : null,
              icon: icon,
              supporting: Text(classification),
              child: inspector,
            )
          : LayoutBuilder(
              builder: (context, bounds) {
                final theme = context.theme;
                final short = bounds.maxHeight < 400 + MediaQuery.textScalerOf(context).scale(80);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Tooltip(
                          message: MaterialLocalizations.of(context).backButtonTooltip,
                          child: TextButton.icon(
                            onPressed: onBack,
                            icon: const BackButtonIcon(),
                            label: Text(l.typeDatabaseBack),
                          ),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: bounds.maxHeight * .38),
                      child: SingleChildScrollView(
                        primary: false,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: Row(
                          children: [
                            if (!short) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: EveIcon(icon: type.icon, overlayIcon: meta?.icon, size: 64),
                              ),
                              const SizedBox(width: 16),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      data.title,
                                      style: short
                                          ? theme.textTheme.titleMedium
                                          : theme.textTheme.headlineMedium,
                                    ),
                                  ),
                                  if (!short)
                                    Text(
                                      classification,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(child: inspector),
                  ],
                );
              },
            ),
    );
  }
}

class _MarketTile extends ConsumerWidget {
  const _MarketTile(this.typeId, this.caption);
  final int typeId;
  final String caption;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(marketQuoteProvider(typeId));
    final t = EfaTokens.of(context);
    String price(double? value) => quote.isLoading ? "…" : marketIsk(value);
    return Semantics(
      button: true,
      label: context.l10n.marketViewOrders,
      child: InkWell(
        hoverColor: t.hover,
        borderRadius: BorderRadius.circular(EfaTokens.controlRadius),
        onTap: () => showMarketOrders(context, typeId),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    caption,
                    style: t.wide ? t.support : context.theme.textTheme.bodySmall,
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
            _Metric(context.l10n.marketSell, price(quote.value?.sell), dense: true),
            _Metric(context.l10n.marketBuy, price(quote.value?.buy), dense: true),
          ],
        ),
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections(this.children);
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return Padding(
      padding: t.wide ? t.panelPadding.copyWith(top: 8) : const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: t.panelGap,
        children: children,
      ),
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
    const titleSize = 14.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            t.wide ? title.toUpperCase() : title,
            style: t.wide
                ? t.groupLabel.copyWith(fontSize: titleSize)
                : theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontSize: titleSize,
                  ),
          ),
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
                  ? t.wide
                        ? t.metric
                        : theme.textTheme.headlineSmall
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
    return onTap == null ? body : InkWell(onTap: onTap, child: body);
  }
}

class _Attributes extends StatelessWidget {
  const _Attributes(this.data);
  final ItemDetailData data;
  @override
  Widget build(BuildContext context) {
    final t = EfaTokens.of(context);
    return ReadingList(
      itemCount: data.attributes.length,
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
          final metric = _Metric(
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
          );
          if (!t.wide || i == 0) return metric;
          return Column(
            children: [
              Divider(height: 1, color: t.border),
              metric,
            ],
          );
        },
      ),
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
    final modifiers = data.current?.trackedModifiers;
    final description = attribute?.description;
    return ViewportWorkspace(
      title: data.title,
      returnLabel: TypeNameText(typeId: data.typeId),
      icon: attribute == null
          ? null
          : EveIcon(icon: attribute.icon, size: EfaTokens.identityIconSize),
      child: Inspector(
        overview: InspectorSection(
          _View.overview,
          l.inspectorOverview,
          _Sections([
            if (current != null)
              _Metric(
                l.itemDetailAttributeCurrentValue,
                format(current),
                tone: tone,
                emphasis: true,
              ),
            _Metric(
              l.itemDetailAttributeBaseValue,
              base == null ? l.itemDetailUnavailable : format(base),
              emphasis: current == null,
            ),
            if (current != null && base != null && canFormatDogmaUnitDelta(data.unit))
              _Metric(
                l.itemDetailAttributeDelta,
                formatDogmaUnitDelta(
                  context,
                  ref,
                  data.unit,
                  baseValue: base,
                  currentValue: current,
                ),
                tone: tone,
              ),
            if (description != null && description.isNotEmpty)
              _InfoSection(
                l.itemDetailDescription,
                DescriptionText(text: description, style: context.theme.textTheme.bodyMedium),
              ),
            _InfoSection(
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
          ]),
        ),
        perspectives: [
          if (modifiers == null || modifiers.isEmpty)
            InspectorSection(
              _View.chain,
              l.itemDetailEffectChain,
              _Sections([Text(l.itemDetailNoEffectChain)]),
            )
          else
            InspectorSection.sliver(
              _View.chain,
              l.itemDetailEffectChain,
              ReadingList(
                itemCount: modifiers.length,
                itemBuilder: (context, index) => Consumer(
                  builder: (context, ref, _) => _EffectRow(
                    data,
                    describeModifier(
                      context,
                      ref,
                      modifiers[index],
                      attribute,
                      data.fit,
                      data.emulated,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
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
    horizontalPadding: EfaTokens.of(context).wide ? 20 : 16,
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
    return ViewportWorkspace(
      title: effect.sourceLabel,
      returnLabel: Text(data.title),
      child: Inspector(
        overview: InspectorSection(
          _View.overview,
          l.itemDetailApplied,
          _Sections([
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
          ]),
        ),
        perspectives: [
          InspectorSection(
            _View.calculation,
            l.itemDetailEffectChain,
            _Sections([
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
              if (effect.hasPenalty && effect.penaltyChangedValue)
                _InfoSection(l.itemDetailPenalty, Text(l.itemDetailModifierStackingPenaltyHint)),
            ]),
          ),
        ],
      ),
    );
  }
}
