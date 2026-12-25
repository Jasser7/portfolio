import "dart:math" as math;

import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:shared_preferences/shared_preferences.dart";

const Color kBg = Color(0xFF0D0F12);
const Color kSurface = Color(0xFF15181D);
const Color kText = Color(0xFFF5F2EA);
const Color kAccent = Color(0xFFF2B544);

/// خيارات تقريب نصيب الفرد لأعلى.
enum RoundingMode { none, one, five, ten }

extension RoundingModeX on RoundingMode {
  String get label => switch (this) {
    RoundingMode.none => "بدون تقريب",
    RoundingMode.one => "لأقرب 1",
    RoundingMode.five => "لأقرب 5",
    RoundingMode.ten => "لأقرب 10",
  };
  double get step => switch (this) {
    RoundingMode.none => 0,
    RoundingMode.one => 1,
    RoundingMode.five => 5,
    RoundingMode.ten => 10,
  };
}

class TipResult {
  const TipResult({
    required this.tipAmount,
    required this.total,
    required this.perPersonExact,
    required this.perPerson,
    required this.collected,
    required this.extra,
  });
  final double tipAmount;
  final double total;
  final double perPersonExact;
  final double perPerson;
  final double collected;
  final double extra;
}

/// منطق الحساب منفصل عن الواجهة عشان يتختبر لوحده.
class TipLogic {
  static TipResult calculate({
    required double amount,
    required double tipPercent,
    required int people,
    required RoundingMode rounding,
  }) {
    if (amount < 0) throw ArgumentError("المبلغ لا يمكن أن يكون سالبًا");
    if (tipPercent < 0) throw ArgumentError("البقشيش لا يمكن أن يكون سالبًا");
    if (people < 1) throw ArgumentError("عدد الأفراد لازم يكون 1 على الأقل");
    final double tipAmount = amount * tipPercent / 100;
    final double total = amount + tipAmount;
    final double exact = total / people;
    final double perPerson = rounding.step == 0
        ? exact
        : (exact / rounding.step).ceil() * rounding.step;
    final double collected = perPerson * people;
    return TipResult(
      tipAmount: tipAmount,
      total: total,
      perPersonExact: exact,
      perPerson: perPerson,
      collected: collected,
      extra: math.max(0, collected - total),
    );
  }
}

String money(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

void main() => runApp(const TipSplitterApp());

class TipSplitterApp extends StatelessWidget {
  const TipSplitterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "تقسيم فاتورة",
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
      home: const TipPage(),
    );
  }
}

class TipPage extends StatefulWidget {
  const TipPage({super.key});
  @override
  State<TipPage> createState() => _TipPageState();
}

class _TipPageState extends State<TipPage> {
  final TextEditingController _amount = TextEditingController(text: "450");
  double _tip = 10;
  int _people = 3;
  RoundingMode _rounding = RoundingMode.five;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _amount.text = prefs.getString("amount") ?? _amount.text;
      _tip = prefs.getDouble("tip") ?? _tip;
      _people = prefs.getInt("people") ?? _people;
      final int r = prefs.getInt("rounding") ?? _rounding.index;
      _rounding =
          RoundingMode.values[r.clamp(0, RoundingMode.values.length - 1)];
    });
  }

  Future<void> _save() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString("amount", _amount.text);
    await prefs.setDouble("tip", _tip);
    await prefs.setInt("people", _people);
    await prefs.setInt("rounding", _rounding.index);
  }

  void _changed() {
    setState(() {});
    _save();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double amount =
        double.tryParse(_amount.text.replaceAll(",", ".")) ?? 0;
    final TipResult r = TipLogic.calculate(
      amount: amount < 0 ? 0 : amount,
      tipPercent: _tip,
      people: _people,
      rounding: _rounding,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text("تقسيم فاتورة"),
        backgroundColor: kBg,
        foregroundColor: kText,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "احسب البقشيش ونصيب كل فرد في ثواني، "
            "وآخر إدخال بيتحفظ على الجهاز.",
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
            decoration: const InputDecoration(
              labelText: "مبلغ الفاتورة (جنيه)",
              prefixIcon: Icon(Icons.receipt_long),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("البقشيش", style: TextStyle(fontSize: 16)),
              Text(
                "${_tip.round()}٪",
                style: const TextStyle(
                  color: kAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          Slider(
            value: _tip,
            min: 0,
            max: 30,
            divisions: 30,
            activeColor: kAccent,
            label: "${_tip.round()}٪",
            onChanged: (double v) {
              _tip = v;
              _changed();
            },
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final int p in [0, 5, 10, 15, 20])
                ChoiceChip(
                  label: Text("$p٪"),
                  selected: _tip == p,
                  onSelected: (_) {
                    _tip = p.toDouble();
                    _changed();
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("عدد الأفراد", style: TextStyle(fontSize: 16)),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: _people > 1
                        ? () {
                            _people--;
                            _changed();
                          }
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      "$_people",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _people < 50
                        ? () {
                            _people++;
                            _changed();
                          }
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text("تقريب نصيب الفرد لأعلى", style: TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final RoundingMode m in RoundingMode.values)
                ChoiceChip(
                  label: Text(m.label),
                  selected: _rounding == m,
                  onSelected: (_) {
                    _rounding = m;
                    _changed();
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text("كل فرد يدفع"),
                  Text(
                    "${money(r.perPerson)} جنيه",
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: kAccent,
                    ),
                  ),
                  const Divider(height: 32),
                  _row("الفاتورة", "${money(amount < 0 ? 0 : amount)} جنيه"),
                  _row("البقشيش", "${money(r.tipAmount)} جنيه"),
                  _row("الإجمالي", "${money(r.total)} جنيه"),
                  _row("النصيب قبل التقريب", "${money(r.perPersonExact)} جنيه"),
                  if (r.extra > 0)
                    _row("الزيادة بسبب التقريب", "${money(r.extra)} جنيه"),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label), Text(value)],
    ),
  );
}
