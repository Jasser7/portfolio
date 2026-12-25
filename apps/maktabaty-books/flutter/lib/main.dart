import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/books_screen.dart';
import 'screens/stats_screen.dart';
import 'state/app_state.dart';

void main() => runApp(const MaktabatyApp());

class MaktabatyApp extends StatefulWidget {
  const MaktabatyApp({super.key});
  @override
  State<MaktabatyApp> createState() => _MaktabatyAppState();
}

class _MaktabatyAppState extends State<MaktabatyApp> {
  final AppState state = AppState();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    state.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        const seed = Color(0xFF92400E);
        return MaterialApp(
          title: 'مكتبتي',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: seed),
              useMaterial3: true),
          darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                  seedColor: seed, brightness: Brightness.dark),
              useMaterial3: true),
          themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            appBar: AppBar(title: const Text('مكتبتي'), actions: [
              IconButton(
                icon: Icon(state.darkMode ? Icons.light_mode : Icons.dark_mode),
                tooltip: 'الوضع الليلي',
                onPressed: state.toggleDark,
              ),
            ]),
            body: !state.loaded
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(index: _index, children: [
                    BooksScreen(state: state),
                    StatsScreen(state: state),
                  ]),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.library_books), label: 'الكتب'),
                NavigationDestination(
                    icon: Icon(Icons.bar_chart), label: 'الإحصائيات'),
              ],
            ),
          ),
        );
      },
    );
  }
}
