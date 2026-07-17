import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import 'library_screen.dart';
import 'review_screen.dart';
import 'settings_screen.dart';
import 'translation_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var _index = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Accueil',
    ),
    NavigationDestination(
      icon: Icon(Icons.translate_outlined),
      selectedIcon: Icon(Icons.translate),
      label: 'Traduire',
    ),
    NavigationDestination(
      icon: Icon(Icons.local_library_outlined),
      selectedIcon: Icon(Icons.local_library),
      label: 'Bibliothèque',
    ),
    NavigationDestination(
      icon: Icon(Icons.style_outlined),
      selectedIcon: Icon(Icons.style),
      label: 'Réviser',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Paramètres',
    ),
  ];

  static const _pages = [
    DashboardScreen(),
    TranslationScreen(),
    LibraryScreen(),
    ReviewScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final content = SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              wide ? 32 : 18,
              24,
              wide ? 32 : 18,
              16,
            ),
            child: IndexedStack(index: _index, children: _pages),
          ),
        );
        if (!wide) {
          return Scaffold(
            body: content,
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              destinations: _destinations,
              onDestinationSelected: (value) => setState(() => _index = value),
            ),
          );
        }
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                extended: constraints.maxWidth >= 1180,
                onDestinationSelected: (value) =>
                    setState(() => _index = value),
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: constraints.maxWidth >= 1180
                      ? Text(
                          'MemoLingo',
                          style: Theme.of(context).textTheme.titleLarge,
                        )
                      : const Icon(Icons.language, size: 30),
                ),
                destinations: _destinations
                    .map(
                      (destination) => NavigationRailDestination(
                        icon: destination.icon,
                        selectedIcon: destination.selectedIcon,
                        label: Text(destination.label),
                      ),
                    )
                    .toList(),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          ),
        );
      },
    );
  }
}
