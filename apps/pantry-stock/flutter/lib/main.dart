import "dart:convert";

import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:shared_preferences/shared_preferences.dart";

const Color kBg = Color(0xFF0D0F12);
const Color kSurface = Color(0xFF15181D);
const Color kText = Color(0xFFF5F2EA);
const Color kAccent = Color(0xFFFF7A59);

const List<String> kUnits = <String>[
  "قطعة",
  "كجم",
  "جرام",
  "لتر",
  "مل",
  "علبة",
  "كيس",
  "زجاجة",
];

class PantryItem {
  PantryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.threshold,
    this.expiry,
  });

  final String id;
  String name;
  double quantity;
  String unit;
  double threshold;
  DateTime? expiry;

  bool get isLow => quantity <= threshold;

  bool get isExpired {
    final DateTime? e = expiry;
    if (e == null) return false;
    final DateTime now = DateTime.now();
    return DateTime(
      e.year,
      e.month,
      e.day,
    ).isBefore(DateTime(now.year, now.month, now.day));
  }

  /// قرب ينتهي: خلال 7 أيام (ومش منتهي أصلًا).
  bool get isExpiringSoon {
    final DateTime? e = expiry;
    if (e == null || isExpired) return false;
    final DateTime now = DateTime.now();
    final int days = DateTime(
      e.year,
      e.month,
      e.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    return days <= 7;
  }

  bool get needsAttention => isLow || isExpired || isExpiringSoon;

  Map<String, Object?> toJson() => <String, Object?>{
    "id": id,
    "name": name,
    "quantity": quantity,
    "unit": unit,
    "threshold": threshold,
    "expiry": expiry?.toIso8601String(),
  };

  factory PantryItem.fromJson(Map<String, dynamic> json) => PantryItem(
    id: json["id"] as String,
    name: json["name"] as String,
    quantity: (json["quantity"] as num).toDouble(),
    unit: json["unit"] as String,
    threshold: (json["threshold"] as num).toDouble(),
    expiry: json["expiry"] == null
        ? null
        : DateTime.parse(json["expiry"] as String),
  );
}

class PantryLogic {
  static List<PantryItem> search(List<PantryItem> items, String query) {
    final String q = query.trim();
    final List<PantryItem> filtered = q.isEmpty
        ? List<PantryItem>.of(items)
        : items.where((PantryItem i) => i.name.contains(q)).toList();
    filtered.sort((PantryItem a, PantryItem b) {
      if (a.needsAttention != b.needsAttention) {
        return a.needsAttention ? -1 : 1;
      }
      return a.name.compareTo(b.name);
    });
    return filtered;
  }

  static String encode(List<PantryItem> items) =>
      jsonEncode(items.map((PantryItem i) => i.toJson()).toList());

  static List<PantryItem> decode(String raw) {
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((dynamic e) => PantryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

String fmtQty(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

String fmtDate(DateTime d) =>
    "${d.year}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}";

void main() => runApp(const PantryApp());

class PantryApp extends StatelessWidget {
  const PantryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "مخزون مطبخي",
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
      home: const PantryPage(),
    );
  }
}

class PantryPage extends StatefulWidget {
  const PantryPage({super.key});
  @override
  State<PantryPage> createState() => _PantryPageState();
}

class _PantryPageState extends State<PantryPage> {
  List<PantryItem> _items = <PantryItem>[];
  String _query = "";
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString("items");
    if (!mounted) return;
    setState(() {
      if (raw == null) {
        // أمثلة أول مرة بس، تقدر تحذفها وتضيف أصنافك.
        _items = <PantryItem>[
          PantryItem(
            id: "seed1",
            name: "أرز",
            quantity: 2,
            unit: "كجم",
            threshold: 1,
          ),
          PantryItem(
            id: "seed2",
            name: "لبن",
            quantity: 1,
            unit: "لتر",
            threshold: 1,
            expiry: DateTime.now().add(const Duration(days: 3)),
          ),
          PantryItem(
            id: "seed3",
            name: "بيض",
            quantity: 12,
            unit: "قطعة",
            threshold: 6,
          ),
        ];
      } else {
        _items = PantryLogic.decode(raw);
      }
      _loaded = true;
    });
    if (raw == null) _save();
  }

  Future<void> _save() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString("items", PantryLogic.encode(_items));
  }

  void _update(void Function() fn) {
    setState(fn);
    _save();
  }

  Future<void> _showForm([PantryItem? existing]) async {
    final TextEditingController name = TextEditingController(
      text: existing?.name ?? "",
    );
    final TextEditingController qty = TextEditingController(
      text: existing == null ? "1" : fmtQty(existing.quantity),
    );
    final TextEditingController threshold = TextEditingController(
      text: existing == null ? "1" : fmtQty(existing.threshold),
    );
    String unit = existing?.unit ?? kUnits.first;
    DateTime? expiry = existing?.expiry;
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialog) => AlertDialog(
          title: Text(existing == null ? "إضافة صنف" : "تعديل صنف"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: "اسم الصنف"),
                ),
                TextField(
                  controller: qty,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: "الكمية"),
                ),
                DropdownButtonFormField<String>(
                  initialValue: unit,
                  decoration: const InputDecoration(labelText: "الوحدة"),
                  items: [
                    for (final String u in kUnits)
                      DropdownMenuItem<String>(value: u, child: Text(u)),
                  ],
                  onChanged: (String? v) {
                    if (v != null) setDialog(() => unit = v);
                  },
                ),
                TextField(
                  controller: threshold,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: "حد التنبيه (ناقص لو وصلت له)",
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        expiry == null
                            ? "تاريخ الصلاحية: غير محدد"
                            : "الصلاحية: ${fmtDate(expiry!)}",
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: expiry ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialog(() => expiry = picked);
                        }
                      },
                      child: const Text("اختيار"),
                    ),
                    if (expiry != null)
                      TextButton(
                        onPressed: () => setDialog(() => expiry = null),
                        child: const Text("مسح"),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text("إلغاء"),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text("حفظ"),
            ),
          ],
        ),
      ),
    );
    if (saved != true || name.text.trim().isEmpty) return;
    final double q = double.tryParse(qty.text) ?? 0;
    final double t = double.tryParse(threshold.text) ?? 0;
    _update(() {
      if (existing == null) {
        _items.add(
          PantryItem(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: name.text.trim(),
            quantity: q < 0 ? 0 : q,
            unit: unit,
            threshold: t < 0 ? 0 : t,
            expiry: expiry,
          ),
        );
      } else {
        existing.name = name.text.trim();
        existing.quantity = q < 0 ? 0 : q;
        existing.unit = unit;
        existing.threshold = t < 0 ? 0 : t;
        existing.expiry = expiry;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<PantryItem> visible = PantryLogic.search(_items, _query);
    final int low = _items.where((PantryItem i) => i.isLow).length;
    final int expiring = _items
        .where((PantryItem i) => i.isExpiringSoon || i.isExpired)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text("مخزون مطبخي"),
        backgroundColor: kBg,
        foregroundColor: kText,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: kAccent,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text("صنف جديد"),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.kitchen, size: 18),
                      label: Text("${_items.length} صنف"),
                    ),
                    Chip(
                      avatar: const Icon(
                        Icons.warning_amber,
                        size: 18,
                        color: Colors.orange,
                      ),
                      label: Text("$low ناقص"),
                    ),
                    Chip(
                      avatar: const Icon(
                        Icons.event_busy,
                        size: 18,
                        color: Colors.redAccent,
                      ),
                      label: Text("$expiring قرب ينتهي/منتهي"),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (String v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    labelText: "بحث عن صنف",
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      "لا توجد أصناف مطابقة.\nاضغط «صنف جديد» للإضافة.",
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final PantryItem item in visible) _tile(item),
                const SizedBox(height: 80),
              ],
            ),
    );
  }

  Widget _tile(PantryItem item) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: "تعديل",
                  onPressed: () => _showForm(item),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: "حذف",
                  onPressed: () => _update(() => _items.remove(item)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (item.isLow)
                  const Chip(
                    label: Text("ناقص"),
                    backgroundColor: Color(0xFF3A2A12),
                    visualDensity: VisualDensity.compact,
                  ),
                if (item.isExpired)
                  const Chip(
                    label: Text("منتهي الصلاحية"),
                    backgroundColor: Color(0xFF3A1414),
                    visualDensity: VisualDensity.compact,
                  ),
                if (item.isExpiringSoon)
                  const Chip(
                    label: Text("قرب ينتهي"),
                    backgroundColor: Color(0xFF3A2A12),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: "إنقاص",
                  onPressed: item.quantity > 0
                      ? () => _update(() {
                          item.quantity = (item.quantity - 1).clamp(
                            0,
                            double.infinity,
                          );
                        })
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Text(
                    "${fmtQty(item.quantity)} ${item.unit}"
                    "  •  حد التنبيه ${fmtQty(item.threshold)}",
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: "زيادة",
                  onPressed: () => _update(() => item.quantity += 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (item.expiry != null)
              Text(
                "الصلاحية: ${fmtDate(item.expiry!)}",
                style: const TextStyle(color: Colors.white60),
              ),
          ],
        ),
      ),
    );
  }
}
