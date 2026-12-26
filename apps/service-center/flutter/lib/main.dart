import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";

import "screens/home_screen.dart";
import "state/app_state.dart";

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const App());
}

/// مركز صيانة أجهزة — تطبيق عربي RTL، البيانات محفوظة محليًا على الجهاز.
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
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
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFFF59E0B),
          brightness: Brightness.dark,
        );
        return MaterialApp(
          title: "مركز صيانة أجهزة",
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: scheme,
            scaffoldBackgroundColor: const Color(0xFF0E1116),
            cardTheme: CardThemeData(
              elevation: 0,
              color: const Color(0xFF171C24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
            ),
          ),
          locale: const Locale("ar"),
          supportedLocales: const [Locale("ar"), Locale("en")],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _state.loaded
              ? HomeScreen(state: _state)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator())),
        );
      },
    );
  }
}
