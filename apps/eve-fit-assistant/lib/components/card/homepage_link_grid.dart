import "package:eve_fit_assistant/config/workspace_layout.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

const double _maxWidth = 1200;
const double _maxTileExtent = 300;
const double _spacing = 12;

typedef HomepageLinkGridItemBuilder =
    Widget Function(BuildContext context, int index, {bool compact});

class HomepageLinkGrid extends ConsumerWidget {
  const HomepageLinkGrid({required this.itemCount, required this.itemBuilder, super.key});

  final int itemCount;
  final HomepageLinkGridItemBuilder itemBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tileStyle = ref.watch(appSettingServiceProvider.select((s) => s.workspaceTileStyle));
    final columnMode = ref.watch(appSettingServiceProvider.select((s) => s.workspaceColumnMode));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final responsiveColumnCount = constraints.maxWidth <= 0
                  ? 1
                  : (constraints.maxWidth / (_maxTileExtent + _spacing)).ceil();
              final columnCount = switch (columnMode) {
                WorkspaceColumnMode.automatic => responsiveColumnCount,
                WorkspaceColumnMode.forceList => 1,
                WorkspaceColumnMode.forceTwoColumns => 2,
              };
              final useCompactCards = switch (tileStyle) {
                WorkspaceTileStyle.automatic => columnCount == 1,
                WorkspaceTileStyle.square => false,
                WorkspaceTileStyle.compact => true,
              };

              if (useCompactCards) {
                final rowCount = (itemCount + columnCount - 1) ~/ columnCount;
                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: rowCount,
                  itemBuilder: (context, rowIndex) {
                    final rowStart = rowIndex * columnCount;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var columnIndex = 0; columnIndex < columnCount; columnIndex++) ...[
                          if (columnIndex > 0) const SizedBox(width: _spacing),
                          Expanded(
                            child: rowStart + columnIndex < itemCount
                                ? itemBuilder(context, rowStart + columnIndex, compact: true)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    );
                  },
                  separatorBuilder: (context, index) => const SizedBox(height: _spacing),
                );
              }

              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columnCount,
                  crossAxisSpacing: _spacing,
                  mainAxisSpacing: _spacing,
                ),
                itemCount: itemCount,
                itemBuilder: itemBuilder,
              );
            },
          ),
        ),
      ),
    );
  }
}
