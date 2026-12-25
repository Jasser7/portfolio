import "dart:math";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_localizations/flutter_localizations.dart";

const Color kBg = Color(0xFF0D0F12);
const Color kSurface = Color(0xFF15181D);
const Color kText = Color(0xFFF5F2EA);
const Color kAccent = Color(0xFF9D7BFF);

/// مولّد كلمات مرور آمن باستخدام [Random.secure].
class PasswordLogic {
  static const String lower = "abcdefghijklmnopqrstuvwxyz";
  static const String upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
  static const String digits = "0123456789";
  static const String symbols = "!@#\$%^&*()-_=+[]{};:,.?";

  static String generate({
    required int length,
    required bool useLower,
    required bool useUpper,
    required bool useDigits,
    required bool useSymbols,
    Random? random,
  }) {
    final List<String> pools = <String>[
      if (useLower) lower,
      if (useUpper) upper,
      if (useDigits) digits,
      if (useSymbols) symbols,
    ];
    if (pools.isEmpty) {
      throw ArgumentError("اختر نوعًا واحدًا على الأقل من الحروف");
    }
    if (length < pools.length) {
      throw ArgumentError("الطول أصغر من عدد الأنواع المختارة");
    }
    final Random rng = random ?? Random.secure();
    final String all = pools.join();
    final List<String> chars = <String>[
      // ضمان حرف واحد على الأقل من كل نوع مختار.
      for (final String pool in pools) pool[rng.nextInt(pool.length)],
      for (int i = pools.length; i < length; i++) all[rng.nextInt(all.length)],
    ];
    chars.shuffle(rng);
    return chars.join();
  }

  /// قوة من 0 إلى 4.
  static int strengthScore(String password) {
    if (password.isEmpty) return 0;
    int variety = 0;
    if (password.contains(RegExp(r"[a-z]"))) variety++;
    if (password.contains(RegExp(r"[A-Z]"))) variety++;
    if (password.contains(RegExp(r"[0-9]"))) variety++;
    if (password.contains(RegExp(r"[^a-zA-Z0-9]"))) variety++;
    int score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.length >= 16) score++;
    if (variety >= 3) score++;
    if (password.length < 8) return score > 1 ? 1 : score;
    return score.clamp(0, 4);
  }

  static String strengthLabel(int score) => switch (score) {
    0 => "ضعيفة جدًا",
    1 => "ضعيفة",
    2 => "متوسطة",
    3 => "قوية",
    _ => "قوية جدًا",
  };
}

void main() => runApp(const PasswordForgeApp());

class PasswordForgeApp extends StatelessWidget {
  const PasswordForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "مولد كلمات مرور",
      debugShowCheckedModeBanner: false,
      locale: const Locale("ar"),
      supportedLocales: const [Locale("ar"), Locale("en")],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kAccent,
          surface: kSurface,
          onSurface: kText,
        ),
        cardTheme: const CardThemeData(color: kSurface),
        useMaterial3: true,
      ),
      home: const PasswordPage(),
    );
  }
}

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  int _length = 16;
  bool _lower = true;
  bool _upper = true;
  bool _digits = true;
  bool _symbols = true;
  String _password = "";

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    setState(() {
      _password = PasswordLogic.generate(
        length: _length,
        useLower: _lower,
        useUpper: _upper,
        useDigits: _digits,
        useSymbols: _symbols,
      );
    });
  }

  bool get _anySelected => _lower || _upper || _digits || _symbols;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _password));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("تم نسخ كلمة المرور")));
  }

  @override
  Widget build(BuildContext context) {
    final int score = PasswordLogic.strengthScore(_password);
    final List<Color> barColors = <Color>[
      Colors.red,
      Colors.orange,
      Colors.amber,
      Colors.lightGreen,
      Colors.green,
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text("مولد كلمات مرور"),
        backgroundColor: kBg,
        foregroundColor: kText,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "كلمات مرور عشوائية آمنة بتتولد على جهازك بس، "
            "ومش بتتحفظ ولا بتتبعت لأي مكان.",
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: SelectableText(
                      _password,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: (score + 1) / 5,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: barColors[score],
                    backgroundColor: Colors.white12,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "القوة: ${PasswordLogic.strengthLabel(score)}",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _anySelected ? _generate : null,
                          icon: const Icon(Icons.refresh),
                          label: const Text("توليد جديد"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _password.isEmpty ? null : _copy,
                          icon: const Icon(Icons.copy),
                          label: const Text("نسخ"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("الطول", style: TextStyle(fontSize: 16)),
              Text(
                "$_length حرف",
                style: const TextStyle(
                  color: kAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          Slider(
            value: _length.toDouble(),
            min: 6,
            max: 64,
            divisions: 58,
            activeColor: kAccent,
            label: "$_length",
            onChanged: (double v) => setState(() => _length = v.round()),
            onChangeEnd: (_) {
              if (_anySelected) _generate();
            },
          ),
          _option("حروف صغيرة (a-z)", _lower, (bool v) => _lower = v),
          _option("حروف كبيرة (A-Z)", _upper, (bool v) => _upper = v),
          _option("أرقام (0-9)", _digits, (bool v) => _digits = v),
          _option("رموز (!@#\$…)", _symbols, (bool v) => _symbols = v),
          if (!_anySelected)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                "اختر نوعًا واحدًا على الأقل عشان تقدر تولّد.",
                style: TextStyle(color: Colors.orange),
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            "نصيحة: استخدم كلمة مرور مختلفة لكل حساب، "
            "وفعّل التحقق بخطوتين لو متاح.",
            style: TextStyle(color: Colors.white60),
          ),
        ],
      ),
    );
  }

  Widget _option(String label, bool value, ValueChanged<bool> set) {
    return SwitchListTile(
      title: Text(label),
      value: value,
      activeThumbColor: kAccent,
      onChanged: (bool v) {
        setState(() => set(v));
        if (_anySelected) _generate();
      },
    );
  }
}
