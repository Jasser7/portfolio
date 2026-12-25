import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";

import "screens/forms.dart";
import "screens/settings_screen.dart";
import "screens/stats_screen.dart";
import "screens/trips_screen.dart";
import "state/app_state.dart";
import "theme/app_theme.dart";

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RehlatyApp());
}

/// رحلتي — تخطيط الرحلات: برنامج، ميزانية، وشنطة.
class RehlatyApp extends StatefulWidget {
  const RehlatyApp({super.key});

  @override
  State<RehlatyApp> createState() => _RehlatyAppState();
}

class _RehlatyAppState extends State<RehlatyApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.load();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        return MaterialApp(
          title: "رحلتي",
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _state.darkMode ? ThemeMode.dark : ThemeMode.light,
          locale: const Locale("ar"),
          supportedLocales: const [Locale("ar"), Locale("en")],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _state.loaded
              ? HomeShell(state: _state)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ["رحلتي", "الإحصائيات", "الإعدادات"];

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final screens = [
      TripsScreen(state: state),
      StatsScreen(state: state),
      SettingsScreen(state: state),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            icon: Icon(state.darkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: state.darkMode ? "الوضع النهاري" : "الوضع الليلي",
            onPressed: () => state.setDarkMode(!state.darkMode),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) => screens[_index],
      ),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TripFormScreen(state: state),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text("رحلة جديدة"),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.flight_outlined),
            selectedIcon: Icon(Icons.flight),
            label: "رحلاتي",
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: "الإحصائيات",
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: "الإعدادات",
          ),
        ],
      ),
    );
  }
}
