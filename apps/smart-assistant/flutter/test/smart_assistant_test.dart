import "package:flutter_test/flutter_test.dart";
import "package:smart_assistant/models/models.dart";

// الأحد 10 يناير 2027، 9 صباحًا.
final now = DateTime(2027, 1, 10, 9);

AssistantData seedData() => AssistantData(
      tasks: [
        TaskItem(
          id: "t1",
          title: "شراء لبن",
          dueAt: DateTime(2027, 1, 10, 12),
          createdAt: now,
        ),
        TaskItem(
          id: "t2",
          title: "تجديد اشتراك النت",
          priority: Priority.urgent,
          dueAt: DateTime(2027, 1, 9, 9),
          createdAt: now,
        ),
      ],
      reminders: [
        Reminder(id: "r1", text: "الدواء", at: DateTime(2027, 1, 10, 11)),
      ],
      events: [
        EventItem(
            id: "e1", title: "اجتماع فريق", at: DateTime(2027, 1, 10, 14)),
      ],
      expenses: [
        Expense(
            id: "x1",
            title: "أكل",
            amount: 150,
            category: "أكل وشرب",
            date: now),
        Expense(
            id: "x2",
            title: "مواصلات",
            amount: 60,
            category: "مواصلات",
            date: now),
        Expense(
            id: "x3",
            title: "قديم",
            amount: 999,
            category: "أخرى",
            date: DateTime(2026, 12, 20)),
      ],
    );

void main() {
  group("تطبيع النص العربي", () {
    test("تشكيل وهمزات وتاء مربوطة وأرقام مشرقية", () {
      expect(normalizeArabic("ذكّرني بالمهمة"), "ذكرني بالمهمه");
      expect(normalizeArabic("أضف مهمة ٥٠ جنيه"), "اضف مهمه 50 جنيه");
      expect(normalizeArabic("إيه الأخبار؟"), "ايه الاخبار");
    });
  });

  group("فهم القصد", () {
    test("إضافة مهمة بأولوية وموعد", () {
      final cmd = parseCommand("أضف مهمة شراء لبن بكره عاجل", now);
      expect(cmd.intent, Intent.addTask);
      expect(cmd.title, "شراء لبن");
      expect(cmd.priority, Priority.urgent);
      expect(cmd.dueAt, DateTime(2027, 1, 11, 9));
    });

    test("تذكير بعد ساعتين", () {
      final cmd = parseCommand("ذكّرني بالدواء بعد ساعتين", now);
      expect(cmd.intent, Intent.addReminder);
      expect(cmd.title, contains("دواء"));
      expect(cmd.dueAt, now.add(const Duration(hours: 2)));
    });

    test("اجتماع يوم الجمعة الساعة 5 م", () {
      final cmd =
          parseCommand("عندي اجتماع مع أحمد يوم الجمعة الساعة 5 م", now);
      expect(cmd.intent, Intent.addEvent);
      expect(cmd.dueAt!.weekday, DateTime.friday);
      expect(cmd.dueAt!.hour, 17);
      expect(cmd.dueAt!.isAfter(now), isTrue);
    });

    test("مصروف برقم مشرقي وتصنيف", () {
      final cmd = parseCommand("صرفت ١٥٠ أكل", now);
      expect(cmd.intent, Intent.addExpense);
      expect(cmd.amount, 150);
      expect(cmd.category, "أكل وشرب");
    });

    test("مصروف بمبلغ كلمات وتصنيف فواتير", () {
      final cmd = parseCommand("دفعت خمسمية فاتورة كهرباء", now);
      expect(cmd.intent, Intent.addExpense);
      expect(cmd.amount, 500);
      expect(cmd.category, "فواتير");
    });

    test("أسئلة وملخص وقوائم", () {
      expect(parseCommand("لخّص يومي", now).intent, Intent.dailySummary);
      expect(parseCommand("مهامي", now).intent, Intent.listTasks);
      expect(parseCommand("اقتراحات", now).intent, Intent.suggestions);
      expect(parseCommand("مساعدة", now).intent, Intent.help);
      final month = parseCommand("كم صرفت الشهر ده؟", now);
      expect(month.intent, Intent.expenseQuery);
      expect(month.scope, "month");
      final today = parseCommand("صرفت كام النهارده؟", now);
      expect(today.intent, Intent.expenseQuery);
      expect(today.scope, "today");
    });

    test("إنجاز مهمة وكلام مش مفهوم", () {
      expect(parseCommand("خلصت شراء اللبن", now).intent, Intent.completeTask);
      expect(parseCommand("الجو حلو", now).intent, Intent.unknown);
      expect(parseCommand("", now).intent, Intent.unknown);
    });
  });

  group("استخراج التاريخ والوقت", () {
    test("بكره وبعد غد والنهارده بالليل", () {
      expect(extractDateTime(normalizeArabic("بكره"), now),
          DateTime(2027, 1, 11, 9));
      expect(extractDateTime(normalizeArabic("بعد غد"), now),
          DateTime(2027, 1, 12, 9));
      expect(extractDateTime(normalizeArabic("النهارده بالليل"), now),
          DateTime(2027, 1, 10, 20));
    });

    test("بعد N دقيقة/ساعة/يوم", () {
      expect(extractDateTime(normalizeArabic("بعد 30 دقيقة"), now),
          now.add(const Duration(minutes: 30)));
      expect(extractDateTime(normalizeArabic("بعد 3 ساعات"), now),
          now.add(const Duration(hours: 3)));
      expect(extractDateTime(normalizeArabic("بعد يومين"), now), isNull);
      expect(extractDateTime(normalizeArabic("بعد 2 يوم"), now),
          now.add(const Duration(days: 2)));
    });

    test("الساعة من غير ص/م: 5 يعني مساءً، والوقت اللي عدى يبقى بكره", () {
      expect(extractDateTime(normalizeArabic("الساعة 5"), now),
          DateTime(2027, 1, 10, 17));
      expect(extractDateTime(normalizeArabic("الساعة 8 ص"), now),
          DateTime(2027, 1, 11, 8));
      expect(extractDateTime(normalizeArabic("الساعة 12 م"), now),
          DateTime(2027, 1, 10, 12));
    });

    test("يوم من أيام الأسبوع والأسبوع الجاي ومن غير إشارة", () {
      final friday = extractDateTime(normalizeArabic("يوم الجمعة"), now)!;
      expect(friday.weekday, DateTime.friday);
      expect(friday.isAfter(now), isTrue);
      expect(extractDateTime(normalizeArabic("الأسبوع الجاي"), now),
          DateTime(2027, 1, 17, 9));
      expect(extractDateTime(normalizeArabic("شراء لبن"), now), isNull);
    });
  });

  group("استخراج المبلغ والأولوية", () {
    test("أرقام وكلمات و«2 ألف»", () {
      expect(extractAmount(normalizeArabic("صرفت 250")), 250);
      expect(extractAmount(normalizeArabic("صرفت ألف وخمسمية")), 1500);
      expect(extractAmount(normalizeArabic("دفعت 2 ألف")), 2000);
      expect(extractAmount(normalizeArabic("صرفت شوية")), isNull);
    });

    test("أولويات", () {
      expect(extractPriority(normalizeArabic("عاجل")), Priority.urgent);
      expect(extractPriority(normalizeArabic("مهم")), Priority.high);
      expect(extractPriority(normalizeArabic("مش مستعجل")), Priority.low);
      expect(extractPriority(normalizeArabic("عادي")), Priority.normal);
    });
  });

  group("تنفيذ الأوامر", () {
    test("إضافة مهمة بتتنفذ وبتظهر في القائمة", () {
      final data = seedData();
      final reply =
          processCommand(data, "أضف مهمة مكالمة العميل بكره مهم", now);
      expect(reply, contains("مكالمة العميل"));
      expect(data.tasks.length, 3);
      expect(data.tasks.last.priority, Priority.high);
      expect(processCommand(data, "مهامي", now), contains("مكالمة العميل"));
    });

    test("إنجاز مهمة بالمطابقة التقريبية", () {
      final data = seedData();
      final reply = processCommand(data, "خلصت شراء اللبن", now);
      expect(reply, contains("قفلت"));
      expect(data.tasks.first.done, isTrue);
      expect(processCommand(data, "خلصت حاجة مش موجودة خالص", now),
          contains("مش لاقي"));
    });

    test("مصروف جديد بيأثر على سؤال المصروفات", () {
      final data = seedData();
      processCommand(data, "صرفت 90 مواصلات", now);
      expect(expensesOn(data.expenses, now), 300);
      expect(processCommand(data, "كم صرفت النهارده؟", now), contains("300"));
      expect(expensesInMonth(data.expenses, now), 300);
    });

    test("تذكير وموعد بيتنفذوا", () {
      final data = seedData();
      processCommand(data, "ذكّرني بالتمرين بعد ساعة", now);
      expect(data.reminders.length, 2);
      expect(data.reminders.last.at, now.add(const Duration(hours: 1)));
      processCommand(data, "عندي موعد دكتور بكره الساعة 6 م", now);
      expect(data.events.length, 2);
      expect(data.events.last.at, DateTime(2027, 1, 11, 18));
    });

    test("أمر مش مفهوم بيرجع إرشاد", () {
      final data = seedData();
      expect(processCommand(data, "الجو حلو", now), contains("مش فاهم"));
      expect(processCommand(data, "مساعدة", now), contains("أضف مهمة"));
    });
  });

  group("ملخص واقتراحات وحسابات", () {
    test("ملخص اليوم فيه مهام ومتأخر ومواعيد ومصروفات", () {
      final summary = buildDailySummary(seedData(), now);
      expect(summary, contains("مهام النهارده: 1"));
      expect(summary, contains("مهام متأخرة: 1"));
      expect(summary, contains("اجتماع فريق"));
      expect(summary, contains("210"));
    });

    test("الاقتراحات تبدأ بالمتأخر", () {
      final suggestions = buildSuggestions(seedData(), now);
      expect(suggestions.first, contains("متأخرة"));
      expect(suggestions.first, contains("تجديد اشتراك النت"));
    });

    test("حسابات المصروفات بالتصنيف والشهر", () {
      final data = seedData();
      expect(expensesOn(data.expenses, now), 210);
      expect(expensesInMonth(data.expenses, now), 210);
      final byCat = expensesByCategory(data.expenses, now);
      expect(byCat["أكل وشرب"], 150);
      expect(byCat["مواصلات"], 60);
    });

    test("JSON round-trip", () {
      final data = seedData();
      final task = TaskItem.fromJson(data.tasks.first.toJson());
      expect(task.title, "شراء لبن");
      expect(task.dueAt, data.tasks.first.dueAt);
      final expense = Expense.fromJson(data.expenses.first.toJson());
      expect(expense.amount, 150);
      expect(expense.category, "أكل وشرب");
    });
  });
}
