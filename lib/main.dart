import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'modules/challenges/screens/challenges_page.dart';
import 'modules/komunitas/screens/komunitas_page.dart';
import 'modules/profil/profil_page.dart';
import 'modules/profil/profile_dashboard.dart';
import 'modules/shared/auth_session.dart';
import 'modules/shared/cs_theme.dart';
import 'modules/tracker/screens/tracker_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthSession.restore();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.client});

  final http.Client? client;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Carbon Sense',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Font bawaan semua modul, termasuk tombol dan snackbar.
        fontFamily: 'Figtree',
        // Label tombol tebal.
        textTheme: const TextTheme(
          labelLarge: TextStyle(fontWeight: FontWeight.w700),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: csPrimary,
          // Tanpa ini FilledButton memakai hijau turunan, bukan hijau Figma.
          primary: csPrimary,
          onPrimary: csOnPrimary,
          surface: csSurface,
          onSurface: csInk,
        ),
        scaffoldBackgroundColor: csCanvas,
        appBarTheme: const AppBarTheme(
          backgroundColor: csCanvas,
          foregroundColor: csInk,
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: csSurface,
          indicatorColor: csLichen,
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: _NavigationShell(client: client),
    );
  }
}

class _NavigationShell extends StatefulWidget {
  const _NavigationShell({required this.client});

  final http.Client? client;

  @override
  State<_NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<_NavigationShell> {
  late final List<Widget> _pages = [
    TrackerPage(
      client: widget.client,
      onSignIn: () => setState(
        () => _selectedIndex = _pages.indexWhere((page) => page is ProfilPage),
      ),
    ),
    ProfilPage(client: widget.client),
    ChallengesPage(
      client: widget.client,
      onSignIn: () => setState(
        () => _selectedIndex = _pages.indexWhere((page) => page is ProfilPage),
      ),
    ),
    KomunitasPage(
      client: widget.client,
      onSignIn: () => setState(
        () => _selectedIndex = _pages.indexWhere((page) => page is ProfilPage),
      ),
    ),
  ];

  static const _destinations = [
    (Icons.bar_chart, 'Tracker'),
    (Icons.person_outline, 'Profil'),
    (Icons.emoji_events_outlined, 'Challenges'),
    (Icons.groups_outlined, 'Komunitas'),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Profil, Tracker, Challenges, dan Community memakai header sendiri dan
    // navigasi pil dari design system.
    final page = _pages[_selectedIndex];
    final usesPillNavigation =
        page is ProfilPage ||
        page is TrackerPage ||
        page is ChallengesPage ||
        page is KomunitasPage;

    return Scaffold(
      appBar: usesPillNavigation
          ? null
          : AppBar(
              title: const Row(
                children: [
                  Icon(Icons.eco_outlined),
                  SizedBox(width: 8),
                  Text('Carbon Sense'),
                ],
              ),
            ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: usesPillNavigation
          ? _profileNavigation()
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              destinations: [
                for (final (icon, label) in _destinations)
                  NavigationDestination(icon: Icon(icon), label: label),
              ],
            ),
    );
  }

  Widget _profileNavigation() => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(18, 6, 18, 18),
    child: Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: profileWidth - 36),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: profilePaper,
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: profileInk, width: 2),
            boxShadow: const [
              BoxShadow(color: profileInk, offset: Offset(0, 4)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                for (final index in const [0, 2, 3, 1])
                  Expanded(
                    child: Semantics(
                      selected: index == _selectedIndex,
                      child: Material(
                        color: index == _selectedIndex
                            ? profileInk
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => setState(() => _selectedIndex = index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 7,
                              horizontal: 1,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  index == 3
                                      ? Icons.chat_bubble_outline
                                      : _destinations[index].$1,
                                  size: 19,
                                  color: index == _selectedIndex
                                      ? profilePaper
                                      : profileInk,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  index == 3
                                      ? 'Community'
                                      : _destinations[index].$2,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Figtree',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: index == _selectedIndex
                                        ? profilePaper
                                        : profileInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
