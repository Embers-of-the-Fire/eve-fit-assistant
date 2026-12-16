import "dart:math" as math;

import "package:flutter/material.dart";

class AppNavigationItem {
  const AppNavigationItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.hasCenterAction = false,
    super.key,
  });

  final List<AppNavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool hasCenterAction;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
    child: BottomAppBar(
      color:
          Theme.of(context).bottomNavigationBarTheme.backgroundColor ??
          Theme.of(context).colorScheme.surface,
      elevation: 8,
      shape: hasCenterAction ? const CircularNotchedRectangle() : null,
      notchMargin: hasCenterAction ? 6 : 0,
      child: SizedBox(
        height: kBottomNavigationBarHeight,
        child: Row(
          children: [
            for (var side = 0; side < 2; side++)
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const Expanded(child: SizedBox()),
                    for (
                      var index = side * ((items.length + 1) ~/ 2);
                      index < math.min((side + 1) * ((items.length + 1) ~/ 2), items.length);
                      index++
                    ) ...[
                      if (index > side * ((items.length + 1) ~/ 2))
                        const Expanded(child: SizedBox()),
                      _NavigationItem(
                        index: index,
                        item: items[index],
                        selected: selectedIndex == index,
                        onTap: onSelect,
                      ),
                    ],
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.index,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final AppNavigationItem item;
  final bool selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final selectedLabelStyle =
        Theme.of(context).bottomNavigationBarTheme.selectedLabelStyle ??
        Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 12) ??
        const TextStyle(fontSize: 12);
    const double iconSizeDefault = 24;
    final selectedIconTheme = Theme.of(context).bottomNavigationBarTheme.selectedIconTheme;
    final unselectedIconTheme = Theme.of(context).bottomNavigationBarTheme.unselectedIconTheme;
    final double selectedIconSize = selectedIconTheme?.size ?? iconSizeDefault;
    final double unselectedIconSize = unselectedIconTheme?.size ?? iconSizeDefault;

    final double selectedIconDiff = math.max(selectedIconSize - unselectedIconSize, 0);
    final double unselectedIconDiff = math.max(unselectedIconSize - selectedIconSize, 0);
    final double selectedFontSize = selectedLabelStyle.fontSize ?? 12.0;

    const double tileWidth = 64;

    return SizedBox(
      width: tileWidth,
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        tween: Tween<double>(begin: selected ? 0.0 : 1.0, end: selected ? 1.0 : 0.0),
        builder: (context, t, child) {
          final double bottomBegin = selectedIconDiff / 2.0;
          final double bottomEnd = selectedFontSize / 2.0 - unselectedIconDiff / 2.0;
          final double topBegin = selectedFontSize + selectedIconDiff / 2.0;
          final double topEnd = selectedFontSize / 2.0 - unselectedIconDiff / 2.0;

          final double bottomPadding = bottomBegin + (bottomEnd - bottomBegin) * t;
          final double topPadding = topBegin + (topEnd - topBegin) * t;
          final double iconSize = unselectedIconSize + (selectedIconSize - unselectedIconSize) * t;
          final Color selectedColor = Theme.of(context).colorScheme.primary;
          final Color unselectedColor = Theme.of(context).iconTheme.color ?? Colors.black;
          final Color iconColor = Color.lerp(unselectedColor, selectedColor, t)!;

          return InkResponse(
            onTap: () => onTap(index),
            child: Padding(
              padding: .only(top: topPadding, bottom: bottomPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.icon, color: iconColor, size: iconSize),
                  Opacity(
                    opacity: t,
                    child: Padding(
                      padding: const .only(top: 2),
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: selectedLabelStyle.copyWith(
                          color: iconColor,
                          fontSize: selectedLabelStyle.fontSize ?? 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
