/// Ossature de l'application : trois onglets, l'accueil en premier.
library;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'dashboard/dashboard_page.dart';
import 'history/history_page.dart';
import 'stats/stats_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: IndexedStack(
            index: _index,
            children: const [DashboardPage(), HistoryPage(), StatsPage()],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.accessibility_new_rounded), label: 'Aujourd’hui'),
              NavigationDestination(
                  icon: Icon(Icons.history_rounded), label: 'Historique'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_rounded), label: 'Statistiques'),
            ],
          ),
        ),
      );
}
