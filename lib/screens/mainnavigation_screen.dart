import 'package:flutter/material.dart';
import 'package:goalify/screens/dashboard_screen.dart';
import 'package:goalify/screens/profile_screen.dart';
import 'package:goalify/screens/statistics_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  // Use a private variable with a more conventional name.
  // Start with the Dashboard (index 1) as the default screen.
  int _selectedIndex = 1;

  // This list of screens is constant and never changes.
  // Making it 'static const' is a good practice for performance.
  static const List<Widget> _screens = <Widget>[
    StatisticsScreen(),
    DashboardScreen(),
    ProfileScreen(),
  ];

  /// This method is called when a user taps on a navigation bar item.
  /// It updates the state with the new index.
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The body of the scaffold displays the currently selected screen.
      body: Center(
        child: _screens.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        // Set properties for better visual feedback.
        type: BottomNavigationBarType.fixed, // Good for 3-5 items.
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary, // Use theme color.
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped, // Link the tap event to our state-updating method.
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart), // Shows a filled icon when selected.
            label: 'Statistics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
