// مساعد ذكي شخصي — فهم قصد بقواعد تحليل نص عربي محلية بالكامل.
// مفيش أي API خارجي ولا مفتاح ولا إنترنت: كل التحليل والتنفيذ
// بيحصل على الجهاز، والبيانات محفوظة محليًا بس.

enum Priority { urgent, high, normal, low }

extension PriorityX on Priority {
  String get label => switch (this) {
        Priority.urgent => "عاجل",
        Priority.high => "عالية",
        Priority.normal => "عادية",
        Priority.low => "منخفضة",
      };
  int get rank => index;
}

class TaskItem {
  final String id;
  final String title;
  final Priority priority;
  final DateTime? dueAt;
  final bool done;
  final DateTime createdAt;
  const TaskItem({
    required this.id,
    required this.title,
    this.priority = Priority.normal,
    this.dueAt,
    this.done = false,
    required this.createdAt,
  });

  bool isOverdue(DateTime now) =>
      !done && dueAt != null && dueAt!.isBefore(now);

  bool isDueOn(DateTime day) => dueAt != null && sameDay(dueAt!, day);

  TaskItem copyWith({bool? done}) => TaskItem(
        id: id,
        title: title,
        priority: priority,
        dueAt: dueAt,
        done: done ?? this.done,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "priority": priority.name,
        "dueAt": dueAt?.toIso8601String(),
        "done": done,
        "createdAt": createdAt.toIso8601String(),
      };
  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
        id: j["id"] as String,
        title: j["title"] as String,
        priority: Priority.values.firstWhere(
          (p) => p.name == j["priority"],
          orElse: () => Priority.normal,
        ),
        dueAt: j["dueAt"] == null ? null : DateTime.parse(j["dueAt"] as String),
        done: (j["done"] as bool?) ?? false,
        createdAt: DateTime.parse(j["createdAt"] as String),
      );
}

class Reminder {
  final String id;
  final String text;
  final DateTime at;
  final bool done;
  const Reminder({
    required this.id,
    required this.text,
    required this.at,
    this.done = false,
  });

  Reminder copyWith({bool? done}) =>
      Reminder(id: id, text: text, at: at, done: done ?? this.done);

  Map<String, dynamic> toJson() => {
        "id": id,
        "text": text,
        "at": at.toIso8601String(),
        "done": done,
      };
  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
        id: j["id"] as String,
        text: j["text"] as String,
        at: DateTime.parse(j["at"] as String),
        done: (j["done"] as bool?) ?? false,
      );
}

class EventItem {
  final String id;
  final String title;
  final DateTime at;
  const EventItem({required this.id, required this.title, required this.at});

  Map<String, dynamic> toJson() =>
      {"id": id, "title": title, "at": at.toIso8601String()};
  factory EventItem.fromJson(Map<String, dynamic> j) => EventItem(
        id: j["id"] as String,
        title: j["title"] as String,
        at: DateTime.parse(j["at"] as String),
      );
}

class Expense {
  final String id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    this.category = "أخرى",
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "amount": amount,
        "category": category,
        "date": date.toIso8601String(),
      };
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j["id"] as String,
        title: j["title"] as String,
        amount: (j["amount"] as num).toDouble(),
        category: (j["category"] as String?) ?? "أخرى",
        date: DateTime.parse(j["date"] as String),
      );
}

class ChatMessage {
  final String id;
  final String text;
  final bool fromUser;
  final DateTime at;
  const ChatMessage({
    required this.id,
    required this.text,
    required this.fromUser,
    required this.at,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "text": text,
        "fromUser": fromUser,
        "at": at.toIso8601String(),
      };
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j["id"] as String,
        text: j["text"] as String,
        fromUser: j["fromUser"] as bool,
        at: DateTime.parse(j["at"] as String),
      );
}

/// كل بيانات المساعد في مكان واحد عشان المحرك يشتغل عليها ويتختبر.
class AssistantData {
  List<TaskItem> tasks;
  List<Reminder> reminders;
  List<EventItem> events;
  List<Expense> expenses;
  List<ChatMessage> messages;
  AssistantData({
    List<TaskItem>? tasks,
    List<Reminder>? reminders,
    List<EventItem>? events,
    List<Expense>? expenses,
    List<ChatMessage>? messages,
  })  : tasks = tasks ?? [],
        reminders = reminders ?? [],
        events = events ?? [],
        expenses = expenses ?? [],
        messages = messages ?? [];
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ---------------------------------------------------------------------------
// تطبيع النص العربي
// ---------------------------------------------------------------------------

/// توحيد الحروف وحذف التشكيل والتطويل وتحويل الأرقام المشرقية،
/// عشان المطابقة تشتغل مهما المستخدم كتب: «ذكّرني» = «ذكرني»، «٥٠» = «50».
String normalizeArabic(String input) {
  var s = input;
  const arabicDigits = "٠١٢٣٤٥٦٧٨٩";
  for (var i = 0; i < arabicDigits.length; i++) {
    s = s.replaceAll(arabicDigits[i], "$i");
  }
  s = s.replaceAll(RegExp("[ً-ٰٟـ]"), "");
  s = s
      .replaceAll(RegExp("[إأآ]"), "ا")
      .replaceAll("ى", "ي")
      .replaceAll("ة", "ه")
      .replaceAll("ؤ", "و")
      .replaceAll("ئ", "ي");
  s = s.replaceAll(RegExp("[؟?!.،,:؛]"), " ");
  return s.replaceAll(RegExp(r"\s+"), " ").trim().toLowerCase();
}

// ---------------------------------------------------------------------------
// استخراج المبلغ والأولوية والتصنيف
// ---------------------------------------------------------------------------

const Map<String, double> _numberWords = {
  "عشره": 10,
  "عشرين": 20,
  "ثلاثين": 30,
  "تلاتين": 30,
  "اربعين": 40,
  "خمسين": 50,
  "ستين": 60,
  "سبعين": 70,
  "ثمانين": 80,
  "تمانين": 80,
  "تسعين": 90,
  "ميه": 100,
  "مائه": 100,
  "مئه": 100,
  "ميتين": 200,
  "مائتين": 200,
  "خمسميه": 500,
  "الف": 1000,
  "الفين": 2000,
};

/// أول مبلغ في النص: رقم (مع كسور) أو كلمة عددية، ويدعم «الف وخمسميه».
double? extractAmount(String normalized) {
  final numMatch = RegExp(r"(\d+(?:\.\d+)?)").firstMatch(normalized);
  double? wordAmount;
  var wordTotal = 0.0;
  var foundWord = false;
  for (final token in normalized.split(" ")) {
    // «وخمسمية» = و + خمسمية
    final bare =
        token.startsWith("و") && token.length > 2 ? token.substring(1) : token;
    final v = _numberWords[token] ?? _numberWords[bare];
    if (v != null) {
      wordTotal += v;
      foundWord = true;
    }
  }
  if (foundWord) wordAmount = wordTotal;
  if (numMatch != null && wordAmount != null) {
    // «2 الف» = 2000، غير كده الرقم الصريح يكسب.
    final n = double.parse(numMatch.group(1)!);
    if (normalized.contains("الف") && n < 100) return n * 1000;
    return n;
  }
  if (numMatch != null) return double.parse(numMatch.group(1)!);
  return wordAmount;
}

Priority extractPriority(String normalized) {
  if (RegExp(r"عاجل|ضروري جدا|فورا|حالا|طارئ").hasMatch(normalized)) {
    return Priority.urgent;
  }
  if (RegExp(r"مهم|ضروري|اولويه عاليه|اولويه").hasMatch(normalized)) {
    return Priority.high;
  }
  if (RegExp(r"مش مستعجل|علي مهلك|وقت ما تفضي|منخفض").hasMatch(normalized)) {
    return Priority.low;
  }
  return Priority.normal;
}

const Map<String, List<String>> _categoryKeywords = {
  "أكل وشرب": [
    "اكل",
    "مطعم",
    "قهوه",
    "سوبر ماركت",
    "بقاله",
    "غداء",
    "عشاء",
    "فطار"
  ],
  "مواصلات": ["مواصلات", "بنزين", "اوبر", "تاكسي", "مترو", "عربيه"],
  "فواتير": ["فاتوره", "كهرباء", "مياه", "نت", "انترنت", "موبايل", "غاز"],
  "تسوق": ["لبس", "هدوم", "تسوق", "شراء", "حذاء", "شنطه"],
  "صحة": ["دواء", "صيدليه", "دكتور", "تحليل", "علاج"],
  "ترفيه": ["سينما", "خروجه", "لعبه", "اشتراك"],
};

String extractCategory(String normalized) {
  for (final entry in _categoryKeywords.entries) {
    for (final kw in entry.value) {
      if (normalized.contains(kw)) return entry.key;
    }
  }
  return "أخرى";
}

// ---------------------------------------------------------------------------
// استخراج التاريخ والوقت
// ---------------------------------------------------------------------------

const Map<String, int> _weekdays = {
  "الاثنين": DateTime.monday,
  "الثلاثاء": DateTime.tuesday,
  "الاربعاء": DateTime.wednesday,
  "الخميس": DateTime.thursday,
  "الجمعه": DateTime.friday,
  "السبت": DateTime.saturday,
  "الاحد": DateTime.sunday,
};

/// استخراج موعد من النص بالنسبة لـ now:
/// «بعد ساعتين»، «بعد 30 دقيقه»، «بكره»، «بعد غد»، «يوم الجمعه»،
/// «الاسبوع الجاي»، «الساعه 5 م»، «النهارده بالليل».
/// بيرجع null لو مفيش أي إشارة زمنية.
DateTime? extractDateTime(String normalized, DateTime now) {
  // بعد N دقيقة/ساعة/يوم
  final after = RegExp(r"بعد (\d+) (دقيقه|دقائق|ساعه|ساعات|يوم|ايام)")
      .firstMatch(normalized);
  if (after != null) {
    final n = int.parse(after.group(1)!);
    final unit = after.group(2)!;
    if (unit.startsWith("دق")) return now.add(Duration(minutes: n));
    if (unit.startsWith("ساع")) return now.add(Duration(hours: n));
    return now.add(Duration(days: n));
  }
  if (normalized.contains("بعد ساعه")) return now.add(const Duration(hours: 1));
  if (normalized.contains("بعد ساعتين")) {
    return now.add(const Duration(hours: 2));
  }
  if (normalized.contains("بعد نص ساعه")) {
    return now.add(const Duration(minutes: 30));
  }

  DateTime? day;
  if (RegExp(r"بعد غد|بعد بكره").hasMatch(normalized)) {
    day = now.add(const Duration(days: 2));
  } else if (RegExp(r"غدا|بكره|بكرة").hasMatch(normalized)) {
    day = now.add(const Duration(days: 1));
  } else if (normalized.contains("الاسبوع الجاي") ||
      normalized.contains("الاسبوع القادم")) {
    day = now.add(const Duration(days: 7));
  } else if (RegExp(r"اليوم|النهارده|النهرده").hasMatch(normalized)) {
    day = now;
  } else {
    for (final entry in _weekdays.entries) {
      if (normalized.contains(entry.key)) {
        var diff = (entry.value - now.weekday) % 7;
        if (diff == 0) diff = 7; // «يوم الجمعة» والنهارده جمعة = الجمعة الجاية
        day = now.add(Duration(days: diff));
        break;
      }
    }
  }

  // وقت صريح: الساعه 5 / الساعه 5 م / 5:30 ص
  int? hour;
  var minute = 0;
  final timeMatch = RegExp(r"الساعه (\d{1,2})(?::(\d{2}))?\s*(ص|م|صباحا|مساء)?")
      .firstMatch(normalized);
  if (timeMatch != null) {
    hour = int.parse(timeMatch.group(1)!);
    minute = int.tryParse(timeMatch.group(2) ?? "") ?? 0;
    final suffix = timeMatch.group(3);
    if ((suffix == "م" || suffix == "مساء") && hour < 12) hour += 12;
    if ((suffix == "ص" || suffix == "صباحا") && hour == 12) hour = 0;
    // من غير ص/م: 1-7 غالبًا مساءً في الكلام اليومي.
    if (suffix == null && hour >= 1 && hour <= 7) hour += 12;
  } else if (normalized.contains("بالليل") || normalized.contains("مساء")) {
    hour = 20;
  } else if (normalized.contains("الصبح") || normalized.contains("صباحا")) {
    hour = 9;
  } else if (normalized.contains("الظهر")) {
    hour = 13;
  }

  if (day == null && hour == null) return null;
  final base = day ?? now;
  var result = DateTime(base.year, base.month, base.day, hour ?? 9, minute);
  // وقت النهارده عدى خلاص؟ يبقى المقصود بكره.
  if (day == null && hour != null && result.isBefore(now)) {
    result = result.add(const Duration(days: 1));
  }
  return result;
}

// ---------------------------------------------------------------------------
// فهم القصد
// ---------------------------------------------------------------------------

enum Intent {
  addTask,
  addReminder,
  addExpense,
  addEvent,
  completeTask,
  dailySummary,
  expenseQuery,
  listTasks,
  suggestions,
  help,
  unknown,
}

class ParsedCommand {
  final Intent intent;
  final String title;
  final double? amount;
  final String category;
  final Priority priority;
  final DateTime? dueAt;

  /// نطاق سؤال المصروفات: "today" أو "month".
  final String scope;
  const ParsedCommand({
    required this.intent,
    this.title = "",
    this.amount,
    this.category = "أخرى",
    this.priority = Priority.normal,
    this.dueAt,
    this.scope = "today",
  });
}

/// استخراج عنوان نظيف من كلام المستخدم الأصلي (بحروفه زي ما كتبها):
/// بنشيل أفعال الأمر والإشارات الزمنية والمبالغ، ونسيب الباقي.
String _cleanTitle(String original) {
  const drop = {
    "اضف",
    "ضيف",
    "سجل",
    "مهمه",
    "جديده",
    "ذكرني",
    "فكرني",
    "تذكير",
    "عندي",
    "اجتماع",
    "موعد",
    "مقابله",
    "صرفت",
    "دفعت",
    "اشتريت",
    "خلصت",
    "انجزت",
    "عملت",
    "تم",
    "غدا",
    "بكره",
    "اليوم",
    "النهارده",
    "الاسبوع",
    "الجاي",
    "القادم",
    "بالليل",
    "الصبح",
    "الظهر",
    "مساء",
    "صباحا",
    "عاجل",
    "ضروري",
    "جدا",
    "مهم",
    "فورا",
    "حالا",
    "جنيه",
    "جنيها",
    "ج",
    "يوم",
    "ساعه",
    "ساعتين",
    "دقيقه",
    "دقائق",
    "ساعات",
    "ايام",
    "نص",
    "ص",
    "م",
  };
  final kept = <String>[];
  var skipNext = false;
  for (final token in original.split(RegExp(r"\s+"))) {
    final n = normalizeArabic(token);
    if (n.isEmpty) continue;
    if (skipNext) {
      skipNext = false;
      // «بعد 30 دقيقة» / «الساعة 5 م»: اللي بعد الرقم وحدة أو ص/م تتشال برضه
      if (RegExp(r"^\d+$").hasMatch(n)) skipNext = true;
      continue;
    }
    if (n == "بعد" || n == "الساعه") {
      skipNext = true;
      continue;
    }
    if (drop.contains(n)) continue;
    if (_weekdays.containsKey(n)) continue;
    if (_numberWords.containsKey(n)) continue;
    if (n.startsWith("و") && _numberWords.containsKey(n.substring(1))) {
      continue;
    }
    if (RegExp(r"^\d+(\.\d+)?$").hasMatch(n)) continue;
    kept.add(token.replaceAll(RegExp("[؟?!.،,:؛]"), ""));
  }
  return kept.join(" ").trim();
}

ParsedCommand parseCommand(String text, DateTime now) {
  final n = normalizeArabic(text);
  final due = extractDateTime(n, now);
  final priority = extractPriority(n);

  if (n.isEmpty) return const ParsedCommand(intent: Intent.unknown);

  if (RegExp(r"مساعده|بتعمل ايه|تعمل ايه|الاوامر|ازاي استخدم").hasMatch(n)) {
    return const ParsedCommand(intent: Intent.help);
  }
  if (RegExp(r"لخص|ملخص|يومي عامل ايه|ايه اخبار اليوم|جدول اليوم")
      .hasMatch(n)) {
    return const ParsedCommand(intent: Intent.dailySummary);
  }
  if (RegExp(r"كم صرفت|صرفت كم|صرفت كام|مصروفاتي|مصاريف").hasMatch(n) &&
      !RegExp(r"^صرفت \d").hasMatch(n)) {
    final scope = RegExp(r"الشهر|شهري").hasMatch(n) ? "month" : "today";
    return ParsedCommand(intent: Intent.expenseQuery, scope: scope);
  }
  if (RegExp(r"اقترح|اقتراحات|ابدأ بايه|ابدا بايه|المتاخر|اولوياتي")
      .hasMatch(n)) {
    return const ParsedCommand(intent: Intent.suggestions);
  }
  if (RegExp(r"مهامي|ايه اللي عليا|اللي عليا|قائمه المهام|عندي ايه")
      .hasMatch(n)) {
    return const ParsedCommand(intent: Intent.listTasks);
  }
  if (RegExp(r"^(خلصت|انجزت|عملت|تم انجاز)").hasMatch(n)) {
    return ParsedCommand(
      intent: Intent.completeTask,
      title: _cleanTitle(text),
    );
  }
  if (RegExp(r"ذكرني|فكرني|تذكير").hasMatch(n)) {
    return ParsedCommand(
      intent: Intent.addReminder,
      title: _cleanTitle(text),
      dueAt: due ?? now.add(const Duration(hours: 1)),
    );
  }
  if (RegExp(r"اجتماع|موعد|مقابله").hasMatch(n) &&
      RegExp(r"عندي|اضف|ضيف|سجل").hasMatch(n)) {
    return ParsedCommand(
      intent: Intent.addEvent,
      title: _cleanTitle(text),
      dueAt: due ?? now.add(const Duration(days: 1)),
    );
  }
  if (RegExp(r"صرفت|دفعت|اشتريت|كلفني").hasMatch(n)) {
    final amount = extractAmount(n);
    if (amount != null && amount > 0) {
      return ParsedCommand(
        intent: Intent.addExpense,
        title: _cleanTitle(text),
        amount: amount,
        category: extractCategory(n),
        dueAt: due,
      );
    }
  }
  if (RegExp(r"مهمه|اضف|ضيف|سجل|لازم|محتاج اعمل|عايز اعمل").hasMatch(n)) {
    return ParsedCommand(
      intent: Intent.addTask,
      title: _cleanTitle(text),
      priority: priority,
      dueAt: due,
    );
  }
  return const ParsedCommand(intent: Intent.unknown);
}

// ---------------------------------------------------------------------------
// حسابات وملخص واقتراحات
// ---------------------------------------------------------------------------

List<TaskItem> openTasks(List<TaskItem> tasks) =>
    tasks.where((t) => !t.done).toList();

List<TaskItem> overdueTasks(List<TaskItem> tasks, DateTime now) =>
    openTasks(tasks).where((t) => t.isOverdue(now)).toList()
      ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));

List<TaskItem> tasksDueOn(List<TaskItem> tasks, DateTime day) =>
    openTasks(tasks).where((t) => t.isDueOn(day)).toList()
      ..sort((a, b) => a.priority.rank.compareTo(b.priority.rank));

double expensesOn(List<Expense> expenses, DateTime day) => expenses
    .where((e) => sameDay(e.date, day))
    .fold(0.0, (s, e) => s + e.amount);

double expensesInMonth(List<Expense> expenses, DateTime now) => expenses
    .where((e) => e.date.year == now.year && e.date.month == now.month)
    .fold(0.0, (s, e) => s + e.amount);

Map<String, double> expensesByCategory(List<Expense> expenses, DateTime now) {
  final map = <String, double>{};
  for (final e in expenses) {
    if (e.date.year == now.year && e.date.month == now.month) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
  }
  return map;
}

String _money(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

String timeLabel(DateTime d) {
  final suffix = d.hour < 12 ? "ص" : "م";
  var h = d.hour % 12;
  if (h == 0) h = 12;
  return "$h:${d.minute.toString().padLeft(2, "0")} $suffix";
}

String dayLabel(DateTime d, DateTime now) {
  if (sameDay(d, now)) return "النهارده ${timeLabel(d)}";
  if (sameDay(d, now.add(const Duration(days: 1)))) {
    return "بكره ${timeLabel(d)}";
  }
  return "${d.day}/${d.month} ${timeLabel(d)}";
}

/// ملخص اليوم كنص جاهز للعرض في المحادثة.
String buildDailySummary(AssistantData data, DateTime now) {
  final today = tasksDueOn(data.tasks, now);
  final overdue =
      overdueTasks(data.tasks, now).where((t) => !t.isDueOn(now)).toList();
  final events = data.events.where((e) => sameDay(e.at, now)).toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  final reminders = data.reminders
      .where((r) => !r.done && sameDay(r.at, now))
      .toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  final spentToday = expensesOn(data.expenses, now);
  final spentMonth = expensesInMonth(data.expenses, now);

  final buf = StringBuffer("ملخص يومك:\n");
  buf.writeln("• مهام النهارده: ${today.length}");
  for (final t in today) {
    buf.writeln("  - ${t.title} (${t.priority.label})");
  }
  if (overdue.isNotEmpty) {
    buf.writeln("• مهام متأخرة: ${overdue.length}");
    for (final t in overdue.take(5)) {
      buf.writeln("  - ${t.title} (كانت ${dayLabel(t.dueAt!, now)})");
    }
  }
  buf.writeln("• مواعيد النهارده: ${events.length}");
  for (final e in events) {
    buf.writeln("  - ${e.title} ${timeLabel(e.at)}");
  }
  buf.writeln("• تذكيرات النهارده: ${reminders.length}");
  for (final r in reminders) {
    buf.writeln("  - ${r.text} ${timeLabel(r.at)}");
  }
  buf.writeln("• صرفت النهارده ${_money(spentToday)} ج، "
      "والشهر ده ${_money(spentMonth)} ج");
  final doneToday = data.tasks.where((t) => t.done).length;
  if (doneToday > 0) buf.writeln("• أنجزت $doneToday مهمة إجمالًا. برافو!");
  return buf.toString().trim();
}

/// اقتراحات ذكية مرتبة: المتأخر، العاجل، القريب، ثم ملحوظة مصروفات.
List<String> buildSuggestions(AssistantData data, DateTime now) {
  final out = <String>[];
  for (final t in overdueTasks(data.tasks, now).take(3)) {
    out.add("مهمة متأخرة: «${t.title}» كانت ${dayLabel(t.dueAt!, now)} — "
        "ابدأ بيها أو أجّلها.");
  }
  final urgent = openTasks(data.tasks)
      .where((t) => t.priority == Priority.urgent && !t.isOverdue(now))
      .toList();
  for (final t in urgent.take(2)) {
    out.add("عندك مهمة عاجلة: «${t.title}»"
        "${t.dueAt != null ? " (${dayLabel(t.dueAt!, now)})" : ""}.");
  }
  final soon = data.reminders
      .where((r) =>
          !r.done &&
          r.at.isAfter(now) &&
          r.at.isBefore(now.add(const Duration(hours: 3))))
      .toList();
  for (final r in soon.take(2)) {
    out.add("تذكير قريب: «${r.text}» ${timeLabel(r.at)}.");
  }
  final byCat = expensesByCategory(data.expenses, now);
  if (byCat.isNotEmpty) {
    final top = byCat.entries.reduce((a, b) => a.value >= b.value ? a : b);
    out.add("أكبر مصروف الشهر ده: ${top.key} "
        "(${_money(top.value)} ج).");
  }
  if (out.isEmpty) {
    out.add("كل حاجة تحت السيطرة — مفيش مهام متأخرة ولا عاجلة. "
        "جرّب «أضف مهمة ...» لو عندك حاجة جديدة.");
  }
  return out;
}

// ---------------------------------------------------------------------------
// محرك التنفيذ
// ---------------------------------------------------------------------------

int _seq = 0;
String _newId() => "${DateTime.now().microsecondsSinceEpoch}-${_seq++}";

const String helpText = "أقدر أساعدك بكلام عادي، جرّب:\n"
    "• «أضف مهمة شراء لبن بكره عاجل»\n"
    "• «ذكّرني بالدواء بعد ساعتين»\n"
    "• «عندي اجتماع مع أحمد يوم الجمعة الساعة 5 م»\n"
    "• «صرفت 150 أكل» أو «دفعت خمسمية فاتورة كهرباء»\n"
    "• «لخّص يومي» · «كم صرفت الشهر ده؟» · «مهامي» · «اقتراحات»\n"
    "• «خلصت شراء اللبن» عشان أقفل مهمة\n"
    "كل ده بيتحلل وبيتنفذ محليًا على جهازك، من غير أي API خارجي.";

/// تنفيذ أمر المستخدم على البيانات وإرجاع رد المساعد كنص.
String processCommand(AssistantData data, String text, DateTime now) {
  final cmd = parseCommand(text, now);
  switch (cmd.intent) {
    case Intent.help:
      return helpText;
    case Intent.dailySummary:
      return buildDailySummary(data, now);
    case Intent.suggestions:
      return "اقتراحاتي:\n${buildSuggestions(data, now).map((s) => "• $s").join("\n")}";
    case Intent.expenseQuery:
      if (cmd.scope == "month") {
        final total = expensesInMonth(data.expenses, now);
        final byCat = expensesByCategory(data.expenses, now);
        final detail = byCat.entries
            .map((e) => "  - ${e.key}: ${_money(e.value)} ج")
            .join("\n");
        return "صرفت الشهر ده ${_money(total)} ج"
            "${detail.isEmpty ? "" : ":\n$detail"}";
      }
      return "صرفت النهارده ${_money(expensesOn(data.expenses, now))} ج.";
    case Intent.listTasks:
      final open = openTasks(data.tasks)
        ..sort((a, b) {
          final p = a.priority.rank.compareTo(b.priority.rank);
          if (p != 0) return p;
          return (a.dueAt ?? DateTime(2100))
              .compareTo(b.dueAt ?? DateTime(2100));
        });
      if (open.isEmpty) return "مفيش مهام مفتوحة. يومك فاضي!";
      return "مهامك المفتوحة (${open.length}):\n${open.map((t) {
        final when = t.dueAt != null ? " — ${dayLabel(t.dueAt!, now)}" : "";
        final late = t.isOverdue(now) ? " (متأخرة)" : "";
        return "• ${t.title} [${t.priority.label}]$when$late";
      }).join("\n")}";
    case Intent.addTask:
      if (cmd.title.isEmpty) {
        return "اكتب المهمة نفسها، مثال: «أضف مهمة شراء لبن بكره».";
      }
      data.tasks = [
        ...data.tasks,
        TaskItem(
          id: _newId(),
          title: cmd.title,
          priority: cmd.priority,
          dueAt: cmd.dueAt,
          createdAt: now,
        ),
      ];
      final when = cmd.dueAt != null ? " — ${dayLabel(cmd.dueAt!, now)}" : "";
      return "تمام، أضفت مهمة «${cmd.title}» "
          "بأولوية ${cmd.priority.label}$when.";
    case Intent.addReminder:
      if (cmd.title.isEmpty) {
        return "أذكّرك بإيه؟ مثال: «ذكّرني بالدواء بعد ساعتين».";
      }
      data.reminders = [
        ...data.reminders,
        Reminder(id: _newId(), text: cmd.title, at: cmd.dueAt!),
      ];
      return "حاضر، هذكّرك بـ«${cmd.title}» ${dayLabel(cmd.dueAt!, now)}.";
    case Intent.addEvent:
      if (cmd.title.isEmpty) {
        return "اكتب الموعد، مثال: «عندي اجتماع مع أحمد بكره الساعة 5 م».";
      }
      data.events = [
        ...data.events,
        EventItem(id: _newId(), title: cmd.title, at: cmd.dueAt!),
      ];
      return "تمام، سجلت موعد «${cmd.title}» ${dayLabel(cmd.dueAt!, now)}.";
    case Intent.addExpense:
      final title = cmd.title.isEmpty ? cmd.category : cmd.title;
      data.expenses = [
        ...data.expenses,
        Expense(
          id: _newId(),
          title: title,
          amount: cmd.amount!,
          category: cmd.category,
          date: cmd.dueAt ?? now,
        ),
      ];
      return "سجلت مصروف ${_money(cmd.amount!)} ج "
          "(${cmd.category}) — إجمالي النهارده "
          "${_money(expensesOn(data.expenses, now))} ج.";
    case Intent.completeTask:
      final q = normalizeArabic(cmd.title);
      String stripAl(String s) => s
          .split(" ")
          .map((w) => w.startsWith("ال") && w.length > 3 ? w.substring(2) : w)
          .join(" ");
      final qTokens = stripAl(q).split(" ").where((w) => w.length > 2).toSet();
      TaskItem? match;
      for (final t in openTasks(data.tasks)) {
        final title = normalizeArabic(t.title);
        final titleTokens =
            stripAl(title).split(" ").where((w) => w.length > 2).toSet();
        if (title.contains(q) ||
            q.contains(title) ||
            qTokens.intersection(titleTokens).isNotEmpty) {
          match = t;
          break;
        }
      }
      if (match == null) {
        return "مش لاقي مهمة مفتوحة باسم «${cmd.title}». "
            "اكتب «مهامي» عشان تشوف القائمة.";
      }
      data.tasks = [
        for (final t in data.tasks)
          if (t.id == match.id) t.copyWith(done: true) else t,
      ];
      final left = openTasks(data.tasks).length;
      return "برافو! قفلت مهمة «${match.title}». "
          "فاضل $left مهمة مفتوحة.";
    case Intent.unknown:
      return "مش فاهم قصدك بالظبط. جرّب «أضف مهمة ...» أو «لخّص يومي» "
          "أو اكتب «مساعدة» عشان تشوف اللي أقدر أعمله.";
  }
}
