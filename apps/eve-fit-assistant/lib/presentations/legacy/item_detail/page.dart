import "package:efa_proto/dogma_attributes.pb.dart";
import "package:efa_proto/dogma_units.pb.dart";
import "package:efa_proto/types.pb.dart" as pb_types;
import "package:eve_fit_assistant/components/description_text.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/localized_text.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_order_page.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_quote.dart";
import "package:eve_fit_assistant/native/api/output.dart" as native;
import "package:eve_fit_assistant/pages/item-detail/dogma_unit_display.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart" show attributeDebugViewProvider;
import "package:eve_fit_assistant/utils/context.dart";
import "package:eve_fit_assistant/utils/screen.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

const int _baseItemDetailTabCount = 3;
const int _attributeDetailTabCount = 2;
int _itemDetailTabCount({required bool hasDynamicEditor, required bool hasSpoolEditor}) =>
    _baseItemDetailTabCount + (hasDynamicEditor ? 1 : 0) + (hasSpoolEditor ? 1 : 0);

class LegacyItemDetailPage extends StatelessWidget {
  const LegacyItemDetailPage(this.data, {super.key});
  final ItemDetailData data;
  @override
  Widget build(BuildContext context) => Layout(
    title: data.title,
    child: _ItemDetailColumns(
      typeId: data.type.typeId,
      type: data.type,
      fitReference: data.fitReference,
      dynamicEditor: data.dynamicEditor,
      spoolEditor: data.spoolEditor,
      description: data.description,
      attributes: data.attributes,
    ),
  );
}

class LegacyAttributeDetailPage extends StatelessWidget {
  const LegacyAttributeDetailPage(this.data, {super.key});
  final AttributeDetailData data;
  @override
  Widget build(BuildContext context) {
    final (
      :title,
      :typeId,
      :attributeId,
      :attribute,
      :unit,
      :staticValue,
      :current,
      :fit,
      :emulated,
    ) = data;
    final columns = columnCount(context);
    return Layout(
      title: title,
      child: columns <= 1
          ? _AttributeDetailTabPane(
              typeId: typeId,
              attributeId: attributeId,
              attribute: attribute,
              unit: unit,
              staticValue: staticValue,
              current: current,
              fit: fit,
              emulated: emulated,
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _AttributeOverviewContent(
                      typeId: typeId,
                      attributeId: attributeId,
                      attribute: attribute,
                      unit: unit,
                      staticValue: staticValue,
                      current: current,
                    ),
                  ),
                  const VerticalDivider(indent: 8, endIndent: 8),
                  Expanded(
                    child: _AttributeEffectChainContent(
                      attribute: attribute,
                      modifiers: current?.trackedModifiers ?? const <native.ModifierTracker>[],
                      fit: fit,
                      emulated: emulated,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ItemDetailColumns extends StatelessWidget {
  const _ItemDetailColumns({
    required this.typeId,
    required this.type,
    required this.fitReference,
    required this.dynamicEditor,
    required this.spoolEditor,
    required this.description,
    required this.attributes,
  });

  final int typeId;
  final pb_types.Type type;
  final ItemDetailFitReference? fitReference;
  final Widget? dynamicEditor;
  final Widget? spoolEditor;
  final String? description;
  final List<InspectableAttribute> attributes;

  @override
  Widget build(BuildContext context) {
    final tabCount = _itemDetailTabCount(
      hasDynamicEditor: dynamicEditor != null,
      hasSpoolEditor: spoolEditor != null,
    );
    final columns = columnCount(context);
    final paneCount = columns >= tabCount ? tabCount : columns;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          for (var index = 0; index < paneCount; index++) ...[
            if (index > 0) const VerticalDivider(indent: 8, endIndent: 8),
            Expanded(
              child: _ItemDetailTabPane(
                initialIndex: index,
                typeId: typeId,
                type: type,
                fitReference: fitReference,
                dynamicEditor: dynamicEditor,
                spoolEditor: spoolEditor,
                description: description,
                attributes: attributes,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemDetailTabPane extends StatefulWidget {
  const _ItemDetailTabPane({
    required this.initialIndex,
    required this.typeId,
    required this.type,
    required this.fitReference,
    required this.dynamicEditor,
    required this.spoolEditor,
    required this.description,
    required this.attributes,
  });

  final int initialIndex;
  final int typeId;
  final pb_types.Type type;
  final ItemDetailFitReference? fitReference;
  final Widget? dynamicEditor;
  final Widget? spoolEditor;
  final String? description;
  final List<InspectableAttribute> attributes;

  @override
  State<_ItemDetailTabPane> createState() => _ItemDetailTabPaneState();
}

class _ItemDetailTabPaneState extends State<_ItemDetailTabPane>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  int get _tabCount => _itemDetailTabCount(
    hasDynamicEditor: widget.dynamicEditor != null,
    hasSpoolEditor: widget.spoolEditor != null,
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      initialIndex: widget.initialIndex,
      length: _tabCount,
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(covariant _ItemDetailTabPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousCount = _itemDetailTabCount(
      hasDynamicEditor: oldWidget.dynamicEditor != null,
      hasSpoolEditor: oldWidget.spoolEditor != null,
    );
    if (previousCount == _tabCount) return;

    final nextIndex = _tabController.index.clamp(0, _tabCount - 1);
    _tabController.dispose();
    _tabController = TabController(initialIndex: nextIndex, length: _tabCount, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TabBar(
        controller: _tabController,
        labelPadding: EdgeInsets.zero,
        tabs: [
          Tab(text: context.l10n.itemDetailTabInfo),
          if (widget.dynamicEditor != null) Tab(text: context.l10n.itemDetailTabDynamic),
          if (widget.spoolEditor != null) Tab(text: context.l10n.itemDetailTabSpool),
          Tab(text: context.l10n.itemDetailTabAttributes),
          Tab(text: context.l10n.itemDetailTabSkills),
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _tabController,
          children: [
            _ItemTabContent(
              typeId: widget.typeId,
              type: widget.type,
              fitReference: widget.fitReference,
              description: widget.description,
            ),
            if (widget.dynamicEditor != null) widget.dynamicEditor!,
            if (widget.spoolEditor != null) widget.spoolEditor!,
            _AttributeTabContent(
              typeId: widget.typeId,
              fitReference: widget.fitReference,
              attributes: widget.attributes,
            ),
            SkillTabContent(type: widget.type, fitReference: widget.fitReference),
          ],
        ),
      ),
    ],
  );
}

class _ItemTabContent extends ConsumerWidget {
  const _ItemTabContent({
    required this.typeId,
    required this.type,
    required this.fitReference,
    required this.description,
  });

  final int typeId;
  final pb_types.Type type;
  final ItemDetailFitReference? fitReference;
  final String? description;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _HeaderCard(type: type, fitReference: fitReference),
      const SizedBox(height: 12),
      if (ModelEntryBar.available(ref, typeId)) ModelEntryBar(typeId: typeId),
      const SizedBox(height: 12),
      ClassificationCard(type: type),
      if (isMarketable(ref.watch(repoCollectionProvider), typeId) &&
          ref.watch(marketPriceServerProvider).asData?.value != null) ...[
        const SizedBox(height: 12),
        SectionCard(
          title: context.l10n.marketCenter,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.marketViewOrders),
            subtitle: MarketQuoteText(typeId: typeId),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showMarketOrders(context, typeId),
          ),
        ),
      ],
      if (description?.trim().isNotEmpty ?? false) ...[
        const SizedBox(height: 12),
        SectionCard(
          title: context.l10n.itemDetailDescription,
          child: DescriptionText(text: description!, style: context.theme.textTheme.bodyMedium),
        ),
      ],
      if (type.traitSections.isNotEmpty) ...[
        const SizedBox(height: 12),
        TraitCard(type: type, fitReference: fitReference),
      ],
      if (hasSlotSummary(ref, typeId)) ...[
        const SizedBox(height: 12),
        SlotSummaryCard(typeId: typeId),
      ],
    ],
  );
}

class _AttributeTabContent extends StatelessWidget {
  const _AttributeTabContent({
    required this.typeId,
    required this.fitReference,
    required this.attributes,
  });

  final int typeId;
  final ItemDetailFitReference? fitReference;
  final List<InspectableAttribute> attributes;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(vertical: 16),
    children: [
      if (attributes.isNotEmpty)
        _AttributesList(typeId: typeId, fitReference: fitReference, attributes: attributes),
    ],
  );
}

class _AttributeDetailTabPane extends StatefulWidget {
  const _AttributeDetailTabPane({
    required this.typeId,
    required this.attributeId,
    required this.attribute,
    required this.unit,
    required this.staticValue,
    required this.current,
    required this.fit,
    required this.emulated,
  });

  final int typeId;
  final int attributeId;
  final DogmaAttribute? attribute;
  final DogmaUnit? unit;
  final double? staticValue;
  final native.Attribute? current;
  final FitStorage? fit;
  final native.Ship? emulated;

  @override
  State<_AttributeDetailTabPane> createState() => _AttributeDetailTabPaneState();
}

class _AttributeDetailTabPaneState extends State<_AttributeDetailTabPane>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _attributeDetailTabCount, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TabBar(
        controller: _tabController,
        labelPadding: EdgeInsets.zero,
        tabs: [
          Tab(text: context.l10n.itemDetailAttributeOverview),
          Tab(text: context.l10n.itemDetailEffectChain),
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _tabController,
          children: [
            _AttributeOverviewContent(
              typeId: widget.typeId,
              attributeId: widget.attributeId,
              attribute: widget.attribute,
              unit: widget.unit,
              staticValue: widget.staticValue,
              current: widget.current,
            ),
            _AttributeEffectChainContent(
              attribute: widget.attribute,
              modifiers: widget.current?.trackedModifiers ?? const <native.ModifierTracker>[],
              fit: widget.fit,
              emulated: widget.emulated,
            ),
          ],
        ),
      ),
    ],
  );
}

class _AttributeOverviewContent extends ConsumerWidget {
  const _AttributeOverviewContent({
    required this.typeId,
    required this.attributeId,
    required this.attribute,
    required this.unit,
    required this.staticValue,
    required this.current,
  });

  final int typeId;
  final int attributeId;
  final DogmaAttribute? attribute;
  final DogmaUnit? unit;
  final double? staticValue;
  final native.Attribute? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      SectionCard(
        title: context.l10n.itemDetailAttributeOverview,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.itemDetailAttributeType, style: context.theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            TypeNameText(typeId: typeId),
            if (ref.watch(attributeDebugViewProvider)) ...[
              const SizedBox(height: 12),
              Text("Identifier", style: context.theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              SelectableText(
                attributeDebugIdentifier(attributeId, attribute),
                style: const TextStyle(fontFamily: "monospace", fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      if (attribute != null && attribute!.description.isNotEmpty) ...[
        const SizedBox(height: 12),
        SectionCard(
          title: context.l10n.itemDetailDescription,
          child: DescriptionText(
            text: attribute!.description,
            style: context.theme.textTheme.bodyMedium,
          ),
        ),
      ],
      const SizedBox(height: 12),
      SectionCard(
        title: context.l10n.itemDetailAttributes,
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ItemValueChip(
              label: context.l10n.itemDetailAttributeBaseValue,
              value: staticValue == null
                  ? context.l10n.itemDetailUnavailable
                  : formatItemDetailDogmaValue(context, ref, unit, staticValue!),
            ),
            if (current?.value != null)
              ItemValueChip(
                label: context.l10n.itemDetailAttributeCurrentValue,
                value: formatItemDetailDogmaValue(context, ref, unit, current!.value!),
                tone: staticValue == null
                    ? null
                    : attributeDeltaTone(
                        attribute: attribute,
                        baseValue: staticValue!,
                        currentValue: current!.value!,
                      ),
              ),
            if (staticValue != null && current?.value != null && canFormatDogmaUnitDelta(unit))
              ItemValueChip(
                label: context.l10n.itemDetailAttributeDelta,
                value: formatDogmaUnitDelta(
                  context,
                  ref,
                  unit,
                  baseValue: staticValue!,
                  currentValue: current!.value!,
                ),
                tone: attributeDeltaTone(
                  attribute: attribute,
                  baseValue: staticValue!,
                  currentValue: current!.value!,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _AttributeEffectChainContent extends StatelessWidget {
  const _AttributeEffectChainContent({
    required this.modifiers,
    required this.attribute,
    required this.fit,
    required this.emulated,
  });

  final List<native.ModifierTracker> modifiers;
  final DogmaAttribute? attribute;
  final FitStorage? fit;
  final native.Ship? emulated;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(vertical: 16),
    children: [
      if (modifiers.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SectionCard(
            title: context.l10n.itemDetailEffectChain,
            child: Text(context.l10n.itemDetailNoEffectChain),
          ),
        )
      else ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.l10n.itemDetailEffectChain,
            style: context.theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < modifiers.length; index++) ...[
          _ModifierTile(
            modifier: modifiers[index],
            attribute: attribute,
            fit: fit,
            emulated: emulated,
          ),
          if (index < modifiers.length - 1) const Divider(height: 1, indent: 16, endIndent: 16),
        ],
      ],
    ],
  );
}

class _HeaderCard extends ConsumerWidget {
  const _HeaderCard({required this.type, required this.fitReference});

  final pb_types.Type type;
  final ItemDetailFitReference? fitReference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metaGroup = ref.watch(
      repoCollectionProvider.select((c) => c?.getMetaGroup(type.metaGroupId)),
    );
    final group = ref.watch(repoCollectionProvider.select((c) => c?.getGroup(type.groupId)));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EveIcon(icon: type.icon, overlayIcon: metaGroup?.icon, size: 64),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalizedText(localizationKey: type.typeName, formatter: (value) => value),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (metaGroup != null)
                        _TagChip(label: resolveLocalization(ref, metaGroup.metaGroupName) ?? ""),
                      if (group != null)
                        _TagChip(label: resolveLocalization(ref, group.groupName) ?? ""),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttributesList extends ConsumerWidget {
  const _AttributesList({
    required this.typeId,
    required this.fitReference,
    required this.attributes,
  });

  final int typeId;
  final ItemDetailFitReference? fitReference;
  final List<InspectableAttribute> attributes;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final attribute in attributes)
        SizedBox(
          width: double.infinity,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            minVerticalPadding: 8,
            minTileHeight: 0,
            leading: attribute.attribute == null
                ? const Icon(Icons.square_outlined, color: Colors.transparent, size: 24)
                : EveIcon(
                    icon: attribute.attribute!.icon,
                    fallbackIcon: const Icon(
                      Icons.square_outlined,
                      color: Colors.transparent,
                      size: 24,
                    ),
                  ),
            title: Text(attribute.displayName),
            subtitle: attribute.debugSubtitle == null
                ? null
                : Text(
                    attribute.debugSubtitle!,
                    style: const TextStyle(fontFamily: "monospace", fontSize: 11),
                  ),
            trailing: Text(
              formatItemDetailDogmaValue(
                context,
                ref,
                attribute.unit,
                attribute.currentValue ?? attribute.staticValue,
              ),
              textAlign: TextAlign.end,
              style: context.theme.textTheme.bodyLarge?.copyWith(
                color: toneColor(
                  context,
                  attribute.currentValue == null
                      ? null
                      : attributeDeltaTone(
                          attribute: attribute.attribute,
                          baseValue: attribute.staticValue,
                          currentValue: attribute.currentValue!,
                        ),
                ),
                fontWeight: FontWeight.w500,
              ),
            ),
            onLongPress: () => showAttributeDetailPage(
              context,
              typeId: typeId,
              attributeId: attribute.attributeId,
              fitReference: fitReference,
            ),
          ),
        ),
    ],
  );
}

class _ModifierTile extends ConsumerStatefulWidget {
  const _ModifierTile({
    required this.modifier,
    required this.attribute,
    required this.fit,
    required this.emulated,
  });

  final native.ModifierTracker modifier;
  final DogmaAttribute? attribute;
  final FitStorage? fit;
  final native.Ship? emulated;

  @override
  ConsumerState<_ModifierTile> createState() => _ModifierTileState();
}

class _ModifierTileState extends ConsumerState<_ModifierTile> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final (
      :sourceLabel,
      :headlineDisplay,
      :sourceDisplay,
      :transformedDisplay,
      :appliedDisplay,
      :appliedTone,
      :detail,
      :hasPenalty,
      :penaltyChangedValue,
    ) = describeModifier(
      context,
      ref,
      widget.modifier,
      widget.attribute,
      widget.fit,
      widget.emulated,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() => _expanded = !_expanded),
                      icon: Icon(_expanded ? Icons.expand_more : Icons.chevron_right, size: 18),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(sourceLabel, style: context.theme.textTheme.titleSmall),
                            if (hasPenalty)
                              _InlineStatusChip(
                                label: context.l10n.itemDetailPenalty,
                                tone: ValueTone.negative,
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          maxLines: _expanded ? null : 1,
                          overflow: _expanded ? null : TextOverflow.ellipsis,
                          style: context.theme.textTheme.bodySmall?.copyWith(
                            color: context.theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        headlineDisplay.primary,
                        style: context.theme.textTheme.bodyLarge?.copyWith(
                          color: toneColor(context, appliedTone),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        headlineDisplay.secondary ?? context.l10n.itemDetailApplied,
                        style: context.theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _EffectSummaryChip(
                      label: context.l10n.itemDetailModifierValueSource,
                      value: sourceDisplay.primary,
                      caption: sourceDisplay.secondary,
                    ),
                    _EffectSummaryChip(
                      label: context.l10n.itemDetailModifierValueTransformed,
                      value: transformedDisplay.primary,
                      caption: transformedDisplay.secondary,
                    ),
                    _EffectSummaryChip(
                      label: hasPenalty
                          ? context.l10n.itemDetailModifierValueAppliedAfterPenalty
                          : context.l10n.itemDetailApplied,
                      value: appliedDisplay.primary,
                      caption: appliedDisplay.secondary,
                      tone: appliedTone,
                    ),
                  ],
                ),
                if (hasPenalty && penaltyChangedValue) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.itemDetailModifierStackingPenaltyHint,
                    style: context.theme.textTheme.bodySmall?.copyWith(
                      color: context.theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (appliedDisplay.explanation != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    appliedDisplay.explanation!,
                    style: context.theme.textTheme.bodySmall?.copyWith(
                      color: context.theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineStatusChip extends StatelessWidget {
  const _InlineStatusChip({required this.label, required this.tone});

  final String label;
  final ValueTone tone;

  @override
  Widget build(BuildContext context) {
    final color = toneColor(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: toneBackground(context, tone),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: context.theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EffectSummaryChip extends StatelessWidget {
  const _EffectSummaryChip({required this.label, required this.value, this.caption, this.tone});

  final String label;
  final String value;
  final String? caption;
  final ValueTone? tone;

  @override
  Widget build(BuildContext context) {
    final color = toneColor(context, tone);
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: toneBackground(context, tone),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: tone == null
              ? context.theme.colorScheme.outlineVariant
              : color.withValues(alpha: 0.35),
        ),
      ),
      child: _EffectValueText(label: label, value: value, caption: caption, tone: tone),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) =>
      Chip(label: Text(label), visualDensity: VisualDensity.compact);
}

class _EffectValueText extends StatelessWidget {
  const _EffectValueText({required this.label, required this.value, this.caption, this.tone});

  final String label;
  final String value;
  final String? caption;
  final ValueTone? tone;

  @override
  Widget build(BuildContext context) {
    final color = toneColor(context, tone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.theme.textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: context.theme.textTheme.bodyMedium?.copyWith(
            color: tone == null ? null : color,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 2),
          Text(
            caption!,
            style: context.theme.textTheme.labelMedium?.copyWith(
              color: tone == null ? context.theme.colorScheme.onSurfaceVariant : color,
            ),
          ),
        ],
      ],
    );
  }
}
