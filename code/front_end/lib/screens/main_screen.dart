import 'package:material_ui/material_ui.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardScreen(
        welcomeMessage: widget.welcomeMessage,
        onSeeAll: () => _goToTab(1), // History tab
        onManageBudget: () => _goToTab(3), // Settings tab
      ),
      const HistoryScreen(),
      const _ComingSoon(title: 'Reports'), // TODO: ReportsScreen
      const _ComingSoon(title: 'Settings'), // TODO: SettingsScreen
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

// Temporary placeholder for screens we haven't built yet
class _ComingSoon extends StatelessWidget {
  final String title;
  const _ComingSoon({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title screen coming soon')),
    );
  }
}