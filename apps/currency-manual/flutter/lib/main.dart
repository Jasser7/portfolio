import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:shared_preferences/shared_preferences.dart";

const Color kBg = Color(0xFF0D0F12);
const Color kSurface = Color(0xFF15181D);
const Color kText = Color(0xFFF5F2EA);
const Color kAccent = Color(0xFF2FBF71);

class Currency {
  const Currency(this.code, this.name);
  final String code;
  final String name;
  String get label => "$code — $name";
}

const List<Currency> kCurrencies = <Currency>[
  Currency("EGP", "جنيه مصري"),
  Currency("USD", "دولار أمريكي"),
  Currency("EUR", "يورو"),
  Currency("SAR", "ريال سعودي"),
  Currency("AED", "درهم إماراتي"),
];

/// تحويل بسعر يدوي: [rate] يعني 1 من عملة المصدر = rate من عملة الهدف.
class CurrencyLogic {
  static double convert({required double amount, required double rate}) {
    if (amount < 0) throw ArgumentError("المبلغ لا يمكن أن يكون سالبًا");
    if (rate <= 0) throw ArgumentError("سعر الصرف لازم يكون أكبر من صفر");
    return amount * rate;
  }

  static double inverseRate(double rate) {
    if (rate <= 0) throw ArgumentError("سعر الصرف لازم يكون أكبر من صفر");
    return 1 / rate;
  }
}

String fmt(double v) {
  if (v == 0) return "0";
  if (v >= 100) return v.toStringAsFixed(2);
  if (v >= 1) return v.toStringAsFixed(4);
  return v.toStringAsFixed(6);
}

void main() => runApp(const CurrencyApp());

class CurrencyApp extends StatelessWidget {
  const CurrencyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "محول عملات",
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
      home: const CurrencyPage(),
    );
  }
}

class CurrencyPage extends StatefulWidget {
  const CurrencyPage({super.key});
  @override
  State<CurrencyPage> createState() => _CurrencyPageState();
}

class _CurrencyPageState extends State<CurrencyPage> {
  final TextEditingController _amount = TextEditingController(text: "100");
  final TextEditingController _rate = TextEditingController(text: "48.5");
  String _from = "USD";
  String _to = "EGP";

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
      _rate.text = prefs.getString("rate") ?? _rate.text;
      _from = prefs.getString("from") ?? _from;
      _to = prefs.getString("to") ?? _to;
    });
  }

  Future<void> _save() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString("amount", _amount.text);
    await prefs.setString("rate", _rate.text);
    await prefs.setString("from", _from);
    await prefs.setString("to", _to);
  }

  void _changed() {
    setState(() {});
    _save();
  }

  void _swap() {
    final String tmp = _from;
    _from = _to;
    _to = tmp;
    final double? rate = double.tryParse(_rate.text);
    if (rate != null && rate > 0) {
      _rate.text = fmt(CurrencyLogic.inverseRate(rate));
    }
    _changed();
  }

  @override
  void dispose() {
    _amount.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double amount = double.tryParse(_amount.text) ?? 0;
    final double rate = double.tryParse(_rate.text) ?? 0;
    final bool valid = amount >= 0 && rate > 0;
    final double result = valid
        ? CurrencyLogic.convert(amount: amount, rate: rate)
        : 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text("محول عملات"),
        backgroundColor: kBg,
        foregroundColor: kText,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Card(
            color: Color(0xFF2A2113),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "تنبيه: سعر الصرف هنا يدوي — إنت اللي بتكتبه. "
                      "التطبيق مش بيجيب أسعار سوق مباشرة، فاتأكد من السعر "
                      "من مصدرك قبل أي قرار مالي.",
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
            decoration: const InputDecoration(
              labelText: "المبلغ",
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _dropdown("من", _from, (String? v) {
                  if (v != null) _from = v;
                  _changed();
                }),
              ),
              IconButton.filledTonal(
                onPressed: _swap,
                tooltip: "عكس اتجاه التحويل",
                icon: const Icon(Icons.swap_horiz),
              ),
              Expanded(
                child: _dropdown("إلى", _to, (String? v) {
                  if (v != null) _to = v;
                  _changed();
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _rate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
            decoration: InputDecoration(
              labelText: "سعر الصرف اليدوي",
              helperText: "يعني: 1 $_from = كم $_to؟ وبيتحفظ على الجهاز.",
              prefixIcon: const Icon(Icons.currency_exchange),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text("${fmt(amount)} $_from ="),
                  const SizedBox(height: 8),
                  Text(
                    valid ? "${fmt(result)} $_to" : "اكتب سعر صرف صحيح",
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: kAccent,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (valid) ...[
                    const Divider(height: 32),
                    Text("1 $_from = ${fmt(rate)} $_to"),
                    Text(
                      "1 $_to = ${fmt(CurrencyLogic.inverseRate(rate))} $_from",
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final Currency c in kCurrencies)
          DropdownMenuItem<String>(value: c.code, child: Text(c.label)),
      ],
      onChanged: onChanged,
    );
  }
}
