import 'package:flutter/material.dart';
import '../widgets/app_bottom_nav_bar.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'rewards_screen.dart';
import 'scan_screen.dart';

/// Main bottom-navigation shell hosting Home, Rewards, and Profile tabs,
/// while opening the full-screen Scan experience on Scan tap.
class MainShellScreen extends StatefulWidget {
  final int initialTab;

  const MainShellScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab == 1 ? 0 : widget.initialTab;
  }

  void _openScanScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
  }

  void _onTabTapped(int index) {
    if (index == 1) {
      _openScanScreen();
      return;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onOpenScan: _openScanScreen,
        onOpenRewards: () => setState(() => _currentIndex = 2),
      ),
      const SizedBox.shrink(), // Scan opens full-screen via _openScanScreen
      const RewardsScreen(),
      ProfileScreen(
        onOpenRewards: () => setState(() => _currentIndex = 2),
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
