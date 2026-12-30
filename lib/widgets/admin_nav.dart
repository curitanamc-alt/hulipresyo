import 'package:flutter/material.dart';
import 'huli_ui.dart';
import '../screens/admin_screen.dart';
import '../screens/catch_log_screen.dart';
import '../screens/admin_analytics_screen.dart';

/// Admin bottom navigation: Home, Approvals, Prices, Log, Stats.
class AdminBottomNav extends StatelessWidget {
  final int selectedIndex;
  const AdminBottomNav({super.key, required this.selectedIndex});

  void _go(BuildContext context, Widget page) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomNav(
      selectedIndex: selectedIndex,
      items: [
        AppNavItem(
          icon: Icons.home_outlined,
          label: 'Home',
          onTap: () {
            if (selectedIndex != 0) _go(context, const AdminScreen());
          },
        ),
        AppNavItem(
          icon: Icons.assignment_outlined,
          label: 'Approvals',
          onTap: () {
            if (selectedIndex != 1) _go(context, const AdminScreen(initialTab: 1));
          },
        ),
        AppNavItem(
          icon: Icons.payments_outlined,
          label: 'Prices',
          onTap: () {
            if (selectedIndex != 2) _go(context, const AdminScreen(initialTab: 2));
          },
        ),
        AppNavItem(
          icon: Icons.menu_book_outlined,
          label: 'Log',
          onTap: () {
            if (selectedIndex != 3) _go(context, const CatchLogScreen());
          },
        ),
        AppNavItem(
          icon: Icons.bar_chart_outlined,
          label: 'Stats',
          onTap: () {
            if (selectedIndex != 4) _go(context, const AdminAnalyticsScreen());
          },
        ),
      ],
    );
  }
}
