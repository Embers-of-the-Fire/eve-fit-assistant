part of "page.dart";

class _Item {
  const _Item(this.title, this.child, [this.terms = ""]);
  const _Item.block(Widget child) : this("", child);
  factory _Item.row(String title, String hint, Widget control, {String terms = ""}) =>
      _Item(title, _Preference(title, hint, control), "$hint $terms");
  final String title;
  final Widget child;
  final String terms;

  static _Item choice<T extends Object>(
    String title,
    String hint,
    T value,
    Map<T, String> options,
    ValueChanged<T>? onChanged,
  ) => _Item.row(
    title,
    hint,
    _Choice(title, value, options, onChanged),
    terms: options.values.join(" "),
  );
}

class _Preference extends StatelessWidget {
  const _Preference(this.title, this.hint, this.control);
  final String title;
  final String hint;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 3),
        Text(
          hint,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
    final input = Semantics(label: title, child: control);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: MediaQuery.sizeOf(context).height < 810 ? 12 : 16),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (control is! Switch && bounds.maxWidth < MediaQuery.textScalerOf(context).scale(540)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, const SizedBox(height: 12), input],
            );
          }
          return Row(
            children: [
              Expanded(child: label),
              const SizedBox(width: 20),
              input,
            ],
          );
        },
      ),
    );
  }
}

class _Choice<T extends Object> extends StatelessWidget {
  const _Choice(this.title, this.value, this.options, this.onChanged);
  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    return SizedBox(
      width: scale.scale(188).clamp(188.0, 300.0),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: options.containsKey(value) ? value : options.keys.first,
          borderRadius: BorderRadius.circular(12),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          icon: const Icon(Icons.keyboard_arrow_down, size: 20),
          style: context.theme.textTheme.labelLarge,
          itemHeight: null,
          items: [
            for (final item in options.entries)
              DropdownMenuItem(value: item.key, child: Text(item.value)),
          ],
          onChanged: onChanged == null
              ? null
              : (value) {
                  if (value != null) onChanged!(value);
                },
        ).withOutline(context),
      ),
    );
  }
}

extension on DropdownButton<Object> {
  Widget withOutline(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: context.theme.colorScheme.outline),
      borderRadius: BorderRadius.circular(10),
    ),
    child: this,
  );
}

class _Language extends ConsumerWidget {
  const _Language();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final locale = ref.watch(localeProvider);
    final availability = ref.watch(localizationDbAvailabilityProvider(locale.name)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Preference(
          l.settingsLanguage,
          l.settingsLanguageHint,
          _Choice(
            l.settingsLanguage,
            locale,
            {for (final lang in config.Locale.values) lang: lang.display},
            (lang) {
              ref.read(appSettingServiceProvider.notifier).update((s) => s.copyWith(locale: lang));
              unawaited(offerLocaleLocalizationDb(context, ref, lang));
            },
          ),
        ),
        if (availability != null && availability is! LocalizationDbAvailable)
          Text(
            l.localeDbMissingIndicator,
            style: TextStyle(color: context.theme.colorScheme.error),
          ),
      ],
    );
  }
}

class _ScalePreview extends ConsumerStatefulWidget {
  const _ScalePreview();
  @override
  ConsumerState<_ScalePreview> createState() => _ScalePreviewState();
}

class _ScalePreviewState extends ConsumerState<_ScalePreview> {
  int? _drag;

  void _apply(int index) {
    setState(() => _drag = null);
    ref
        .read(appSettingServiceProvider.notifier)
        .update((s) => s.copyWith(fontScale: fontScaleFactors[index]));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = context.theme;
    final colors = theme.colorScheme;
    final short = MediaQuery.sizeOf(context).height < 810;
    final saved = fontScaleFactors.indexOf(ref.watch(fontScaleProvider));
    final index = _drag ?? (saved < 0 ? 2 : saved);
    final previewScale = TextScaler.linear(fontScaleFactors[index]);
    final labels = [
      l.appSettingsPageFontScaleXS,
      l.appSettingsPageFontScaleS,
      l.appSettingsPageFontScaleM,
      l.appSettingsPageFontScaleL,
      l.appSettingsPageFontScaleXL,
    ];
    String percentage(int i) => "${(fontScaleFactors[i] * 100).round()}%";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Tonal(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final width = bounds.maxWidth;
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: .60,
                        heightFactor: 1,
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (rect) => const LinearGradient(
                            colors: [Colors.transparent, Colors.black],
                            stops: [0, .4],
                          ).createShader(rect),
                          child: Image.asset(
                            "assets/images/venture.webp",
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: width * .54,
                    constraints: BoxConstraints(
                      minHeight: short ? 144 : (width * .23).clamp(148.0, 184.0),
                    ),
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.fromLTRB(width * .04, 18, 0, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if (width > 420) ...[
                              Icon(Icons.text_fields, size: 20, color: colors.primary),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                l.settingsTextPreview,
                                style: theme.textTheme.labelLarge?.copyWith(color: colors.primary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l.settingsPreviewName,
                          style: theme.textTheme.headlineMedium,
                          textScaler: previewScale,
                        ),
                        Text(
                          l.settingsPreviewType,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          textScaler: previewScale,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        SizedBox(height: short ? 18 : 24),
        Row(
          children: [
            Expanded(child: Text(l.settingsTextSize, style: theme.textTheme.titleMedium)),
            Text(
              percentage(index),
              style: theme.textTheme.titleMedium?.copyWith(color: colors.primary),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          l.settingsScaleHint,
          style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        Semantics(
          label: l.settingsTextSize,
          child: Slider(
            value: index.toDouble(),
            max: (labels.length - 1).toDouble(),
            divisions: labels.length - 1,
            semanticFormatterCallback: (value) => percentage(value.round()),
            onChanged: (value) => setState(() => _drag = value.round()),
            onChangeEnd: (value) => _apply(value.round()),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (i, label) in labels.indexed)
              Flexible(
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 40),
                    foregroundColor: i == index ? colors.primary : colors.onSurfaceVariant,
                  ),
                  onPressed: () => _apply(i),
                  child: Text(label, textScaler: TextScaler.linear(fontScaleFactors[i])),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Tonal extends StatelessWidget {
  const _Tonal({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    color: context.theme.colorScheme.surfaceContainerHigh,
    child: child,
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.onTap});
  final String label;
  final String value;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 14,
        runSpacing: 4,
        children: [
          Text(
            label,
            style: context.theme.textTheme.bodyMedium?.copyWith(
              color: context.theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: context.theme.textTheme.labelLarge),
        ],
      ),
    ),
  );
}

class _StorageSummary extends StatelessWidget {
  const _StorageSummary(this.data, this.metadata, this.updated);
  final StorageOverview data;
  final String metadata;
  final String updated;

  String _size(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    if (bytes < 1024 * 1024 * 1024) return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
    return "${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB";
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Tonal(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.settingsDownloaded(
                    downloaded: _size(data.downloadedSize),
                    total: _size(data.totalSize),
                  ),
                  style: context.theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: data.totalSize == 0 ? 0 : data.downloadedSize / data.totalSize,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 8),
                _Stat(
                  l.storageDownloadedLabel,
                  l.storageDownloadedValue(
                    count: data.downloadedCount,
                    size: _size(data.downloadedSize),
                  ),
                ),
                _Stat(
                  l.storageOnDemandLabel,
                  l.storageOnDemandValue(count: data.onDemandCount, size: _size(data.onDemandSize)),
                ),
                if (data.onDemandCount > 0) Text(l.storageOnDemandHint),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Stat(l.storageMetadata, metadata),
        _Stat(l.storageLastUpdated, updated),
      ],
    );
  }
}
