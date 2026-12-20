import "package:flutter/material.dart";

/// Material destinations with an optional notch for a center-docked create action.
class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.hasCenterAction = false,
    super.key,
  });

  final List<NavigationDestination> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool hasCenterAction;

  @override
  Widget build(BuildContext context) {
    assert(!hasCenterAction || items.length.isEven);
    final colors = Theme.of(context).colorScheme;
    return BottomAppBar(
      height: 64,
      shape: hasCenterAction ? const CircularNotchedRectangle() : null,
      notchMargin: hasCenterAction ? 6 : 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      // BottomAppBar owns the safe area, even when the keyboard hides its padding.
      child: Builder(
        builder: (context) => MediaQuery.removeViewPadding(
          context: context,
          removeBottom: true,
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: selectedIndex,
            onTap: onSelect,
            backgroundColor: Colors.transparent,
            elevation: 0,
            showUnselectedLabels: false,
            selectedFontSize: 12,
            selectedItemColor: colors.primary,
            unselectedItemColor: colors.onSurfaceVariant,
            items: [
              for (final item in items)
                BottomNavigationBarItem(icon: item.icon, label: item.label, tooltip: item.label),
            ],
          ),
        ),
      ),
    );
  }
}
