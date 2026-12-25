import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/history_screen.dart';
import 'screens/plants_screen.dart';
import 'screens/today_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(NabatyApp(state: state));
}

class NabatyApp extends StatelessWidget {
  final AppState state;
  const NabatyApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, child) {
        return MaterialApp(
          title: 'نباتي',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(false),
          darkTheme: buildTheme(true),
          themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: HomeShell(state: state),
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
  int index = 0;
  static const titles = ['نباتي', 'نباتاتي', 'سجل العناية'];

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pages = [
      TodayScreen(state: state),
      PlantsScreen(state: state),
      HistoryScreen(state: state),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[index]),
        actions: [
          IconButton(
            tooltip: state.darkMode ? 'الوضع النهاري' : 'الوضع الليلي',
            icon: Icon(state.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => state.toggleDark(!state.darkMode),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, child) => pages[index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today),
              label: 'النهاردة'),
          NavigationDestination(
              icon: Icon(Icons.eco_outlined),
              selectedIcon: Icon(Icons.eco),
              label: 'نباتاتي'),
          NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'السجل'),
        ],
      ),
    );
  }
}
