import "dart:async";
import "dart:convert";

import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:shared_preferences/shared_preferences.dart";

const Color kBg = Color(0xFF0D0F12);
const Color kSurface = Color(0xFF15181D);
const Color kText = Color(0xFFF5F2EA);
const Color kAccent = Color(0xFF38B6FF);

class KitchenTimer {
  KitchenTimer({
    required this.id,
    required this.name,
    required this.totalSeconds,
    int? remainingSeconds,
    this.isRunning = false,
    this.isDone = false,
  }) : remainingSeconds = remainingSeconds ?? totalSeconds;

  final String id;
  String name;
  int totalSeconds;
  int remainingSeconds;
  bool isRunning;
  bool isDone;

  double get progress =>
      totalSeconds == 0 ? 1 : 1 - (remainingSeconds / totalSeconds);

  /// خطوة عدّ واحدة (ثانية). بترجع true لو المؤقت خلّص في الخطوة دي.
  bool tick() {
    if (!isRunning || isDone) return false;
    if (remainingSeconds > 0) remainingSeconds--;
    if (remainingSeconds <= 0) {
      remainingSeconds = 0;
      isRunning = false;
      isDone = true;
      return true;
    }
    return false;
  }

  void start() {
    if (isDone || remainingSeconds == 0) reset();
    isRunning = true;
  }

  void pause() => isRunning = false;

  void reset() {
    remainingSeconds = totalSeconds;
    isRunning = false;
    isDone = false;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    "id": id,
    "name": name,
    "totalSeconds": totalSeconds,
    "remainingSeconds": remainingSeconds,
    "isDone": isDone,
    // المؤقت الشغال بيتحفظ ويرجع واقف، عشان الوقت ما يعدّيش
    // والتطبيق مقفول من غير ما حد ياخد باله.
  };

  factory KitchenTimer.fromJson(Map<String, dynamic> json) => KitchenTimer(
    id: json["id"] as String,
    name: json["name"] as String,
    totalSeconds: json["totalSeconds"] as int,
    remainingSeconds: json["remainingSeconds"] as int,
    isDone: json["isDone"] as bool? ?? false,
  );
}

class TimerLogic {
  static String format(int seconds) {
    final int s = seconds < 0 ? 0 : seconds;
    final int h = s ~/ 3600;
    final int m = (s % 3600) ~/ 60;
    final int sec = s % 60;
    String two(int v) => v.toString().padLeft(2, "0");
    return h > 0 ? "$h:${two(m)}:${two(sec)}" : "${two(m)}:${two(sec)}";
  }

  static String encode(List<KitchenTimer> timers) =>
      jsonEncode(timers.map((KitchenTimer t) => t.toJson()).toList());

  static List<KitchenTimer> decode(String raw) {
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((dynamic e) => KitchenTimer.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

void main() => runApp(const KitchenTimerApp());

class KitchenTimerApp extends StatelessWidget {
  const KitchenTimerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "مؤقت مطبخ",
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
      home: const TimerPage(),
    );
  }
}

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});
  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  List<KitchenTimer> _timers = <KitchenTimer>[];
  Timer? _ticker;
  bool _flash = false;

  @override
  void initState() {
    super.initState();
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_timers.any((KitchenTimer t) => t.isRunning)) return;
      bool anyDone = false;
      for (final KitchenTimer t in _timers) {
        if (t.tick()) anyDone = true;
      }
      setState(() => _flash = !_flash);
      if (anyDone) _save();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString("timers");
    if (!mounted) return;
    setState(() {
      if (raw == null) {
        _timers = <KitchenTimer>[
          KitchenTimer(id: "seed1", name: "بيض مسلوق", totalSeconds: 8 * 60),
          KitchenTimer(id: "seed2", name: "أرز", totalSeconds: 20 * 60),
        ];
      } else {
        _timers = TimerLogic.decode(raw);
      }
    });
    if (raw == null) _save();
  }

  Future<void> _save() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString("timers", TimerLogic.encode(_timers));
  }

  void _update(void Function() fn) {
    setState(fn);
    _save();
  }

  Future<void> _showAdd() async {
    final TextEditingController name = TextEditingController();
    final TextEditingController minutes = TextEditingController(text: "10");
    final TextEditingController seconds = TextEditingController(text: "0");
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text("مؤقت جديد"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(
                labelText: "الاسم (مثال: مكرونة)",
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "دقائق"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: seconds,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "ثواني"),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("إلغاء"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("إضافة"),
          ),
        ],
      ),
    );
    if (saved != true) return;
    final int total =
        (int.tryParse(minutes.text) ?? 0) * 60 +
        (int.tryParse(seconds.text) ?? 0);
    if (total <= 0) return;
    _update(() {
      _timers.add(
        KitchenTimer(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name.text.trim().isEmpty ? "مؤقت" : name.text.trim(),
          totalSeconds: total,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<KitchenTimer> done = _timers
        .where((KitchenTimer t) => t.isDone)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text("مؤقت مطبخ"),
        backgroundColor: kBg,
        foregroundColor: kText,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAdd,
        backgroundColor: kAccent,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text("مؤقت جديد"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "مؤقتات متعددة شغالة مع بعض، والقائمة بتتحفظ على الجهاز. "
            "المؤقت اللي كان شغال بيرجع واقف لما تفتح التطبيق تاني.",
          ),
          const SizedBox(height: 16),
          if (done.isNotEmpty)
            Card(
              color: _flash ? const Color(0xFF123A1E) : const Color(0xFF1E5A2E),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.alarm_on, color: Colors.greenAccent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "خلّص: ${done.map((KitchenTimer t) => t.name).join("، ")}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_timers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text(
                "لا توجد مؤقتات.\nاضغط «مؤقت جديد» للإضافة.",
                textAlign: TextAlign.center,
              ),
            ),
          for (final KitchenTimer t in _timers) _tile(t),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _tile(KitchenTimer t) {
    return Card(
      color: t.isDone
          ? (_flash ? const Color(0xFF123A1E) : const Color(0xFF1E5A2E))
          : kSurface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (t.isDone)
                  const Chip(
                    label: Text("انتهى"),
                    avatar: Icon(Icons.check, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                IconButton(
                  tooltip: "حذف",
                  onPressed: () => _update(() => _timers.remove(t)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                TimerLogic.format(t.remainingSeconds),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                  color: t.isDone ? Colors.greenAccent : kAccent,
                ),
              ),
            ),
            Text(
              "من أصل ${TimerLogic.format(t.totalSeconds)}",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: t.progress.clamp(0, 1),
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: t.isDone ? Colors.greenAccent : kAccent,
              backgroundColor: Colors.white12,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _update(() {
                      if (t.isRunning) {
                        t.pause();
                      } else {
                        t.start();
                      }
                    }),
                    icon: Icon(t.isRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(
                      t.isRunning
                          ? "إيقاف مؤقت"
                          : (t.isDone ? "تشغيل من جديد" : "بدء"),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _update(t.reset),
                    icon: const Icon(Icons.restart_alt),
                    label: const Text("إعادة"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
