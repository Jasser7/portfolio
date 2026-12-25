import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/balances_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/members_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(GroupExpensesApp(state: state));
}

class GroupExpensesApp extends StatelessWidget {
  final AppState state;
  const GroupExpensesApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, child) {
        return MaterialApp(
          title: 'مصاريف جماعية',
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
  static const titles = ['مصاريف جماعية', 'الأرصدة والتسويات', 'الأعضاء'];

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pages = [
      ExpensesScreen(state: state),
      BalancesScreen(state: state),
      MembersScreen(state: state),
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
      floatingActionButton: index == 0
          ? FloatingActionButton.extended(
              onPressed: () => showAddExpense(context, state),
              icon: const Icon(Icons.add),
              label: const Text('مصروف'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'المصروفات'),
          NavigationDestination(
              icon: Icon(Icons.balance_outlined),
              selectedIcon: Icon(Icons.balance),
              label: 'التسويات'),
          NavigationDestination(
              icon: Icon(Icons.group_outlined),
              selectedIcon: Icon(Icons.group),
              label: 'الأعضاء'),
        ],
      ),
    );
  }
}
