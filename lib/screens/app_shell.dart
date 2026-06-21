import 'package:flutter/material.dart';

import '../state/timer_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/active_timer_bar.dart';
import '../widgets/app_bottom_nav.dart';
import 'focus/focus_screen.dart';
import 'home/home_screen.dart';
import 'money/money_screen.dart';
import 'more/more_screen.dart';
import 'tasks/tasks_screen.dart';

/// Root navigation shell. Hosts the five top-level tabs and keeps their state
/// alive via an [IndexedStack].
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const List<NavDestination> _destinations = <NavDestination>[
    NavDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    NavDestination(
      label: 'Tasks',
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
    ),
    NavDestination(
      label: 'Focus',
      icon: Icons.center_focus_weak_rounded,
      activeIcon: Icons.center_focus_strong_rounded,
    ),
    NavDestination(
      label: 'Money',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
    NavDestination(
      label: 'More',
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
    ),
  ];

  void _openTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final TimerController timer = TimerScope.of(context, listen: false);
    final List<Widget> screens = <Widget>[
      HomeScreen(onOpenTasks: () => _openTab(1), onOpenMoney: () => _openTab(3)),
      const TasksScreen(),
      const FocusScreen(),
      const MoneyScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ActiveTimerBar(controller: timer),
          AppBottomNav(
            destinations: _destinations,
            currentIndex: _index,
            onSelect: (int i) => setState(() => _index = i),
          ),
        ],
      ),
    );
  }
}
