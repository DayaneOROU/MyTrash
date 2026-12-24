import 'package:material_ui/material_ui.dart';

import '../../core/widgets/floating_nav_bar.dart';

class ShellTab {
  final IconData icon;
  final String label;
  final Widget screen;

  const ShellTab(this.icon, this.label, this.screen);
}

class TabShellScope extends InheritedWidget {
  const TabShellScope({
    super.key,
    required this.onSelect,
    required super.child,
  });

  final ValueChanged<int> onSelect;

  static void select(BuildContext context, int index) {
    context.getInheritedWidgetOfExactType<TabShellScope>()?.onSelect(index);
  }

  @override
  bool updateShouldNotify(TabShellScope oldWidget) => false;
}

class TabShell extends StatefulWidget {
  final List<ShellTab> tabs;
  final bool floatingNavBar;

  const TabShell({
    super.key,
    required this.tabs,
    this.floatingNavBar = false,
  });

  @override
  State<TabShell> createState() => _TabShellState();
}

class _TabShellState extends State<TabShell> {
  int _index = 0;
  final Set<int> _visited = {0};

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return TabShellScope(
      onSelect: _select,
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < widget.tabs.length; i++)
              _visited.contains(i)
                  ? widget.tabs[i].screen
                  : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: widget.floatingNavBar
            ? FloatingNavBar(
                items: [
                  for (final tab in widget.tabs)
                    FloatingNavItem(icon: tab.icon, label: tab.label),
                ],
                currentIndex: _index,
                onTap: _select,
              )
            : NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _select,
                destinations: [
                  for (final tab in widget.tabs)
                    NavigationDestination(icon: Icon(tab.icon), label: tab.label),
                ],
              ),
      ),
    );
  }
}
