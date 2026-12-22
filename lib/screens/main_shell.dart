import 'package:flutter/material.dart';
import '../widgets/common_widgets.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'ai_assistant_screen.dart';
import 'translation_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static void switchToHome(BuildContext context) {
    context.findAncestorStateOfType<_MainShellState>()?.setTab(0);
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    ExploreScreen(),
    AIAssistantScreen(),
    TranslationScreen(),
    ProfileScreen(),
  ];

  void setTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _onNavTapped(int index) {
    setTab(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: _onNavTapped,
      ),
    );
  }
}
