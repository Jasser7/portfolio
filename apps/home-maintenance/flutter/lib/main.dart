import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/tasks_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(HomeMaintenanceApp(state: state));
}

class HomeMaintenanceApp extends StatelessWidget {
  final AppState state;
  const HomeMaintenanceApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, child) {
        return MaterialApp(
          title: 'صيانة بيتي',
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

class HomeShell extends StatelessWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('صيانة بيتي'),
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
        builder: (context, child) => TasksScreen(state: state),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddTask(context, state),
        icon: const Icon(Icons.add),
        label: const Text('مهمة'),
      ),
    );
  }
}
