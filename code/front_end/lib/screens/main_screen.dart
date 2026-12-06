import 'package:material_ui/material_ui.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'budget_screen.dart';

/// Holds the bottom navigation bar (Home, History, Reports, Settings).
class MainScreen extends StatefulWidget {
  /// Optional toast shown on the Dashboard (for example after sign up).
  final String? welcomeMessage;

  const MainScreen({super.key, this.welcomeMessage});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  void _goToTab(int index) => setState(() => _currentIndex = index);

  Future<void> _openBudget() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BudgetScreen()),
    );
    if (mounted) setState(() {}); // refresh the budget card
  }

  @override
  Widget build(BuildContext context) {
    // Not const on purpose: these rebuild when you switch tabs,
    // so they always show the latest expenses and budget.
    final pages = <Widget>[
      DashboardScreen(
        welcomeMessage: widget.welcomeMessage,
        onSeeAll: () => _goToTab(1), // History tab
        onManageBudget: _openBudget, // Budget screen
      ),
      HistoryScreen(onProfileTap: () => _goToTab(3)), // profile -> Settings
      ReportsScreen(onProfileTap: () => _goToTab(3)), // profile -> Settings
      SettingsScreen(),
    ];

    return Scaffold(
      // IndexedStack keeps each tab's state when you switch tabs
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _goToTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}