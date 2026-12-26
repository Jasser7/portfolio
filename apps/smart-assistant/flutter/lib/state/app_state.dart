import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة المساعد الذكي: مهام وتذكيرات ومواعيد ومصروفات وسجل محادثة.
/// التحليل والتنفيذ محلي بالكامل — مفيش أي API خارجي.
class AppState extends ChangeNotifier {
  static const _key = "smart_assistant_v1";

  AssistantData data = AssistantData();
  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _seed();
      await _persist();
    } else {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      data = AssistantData(
        tasks: _list(j["tasks"], TaskItem.fromJson),
        reminders: _list(j["reminders"], Reminder.fromJson),
        events: _list(j["events"], EventItem.fromJson),
        expenses: _list(j["expenses"], Expense.fromJson),
        messages: _list(j["messages"], ChatMessage.fromJson),
      );
    }
    loaded = true;
    notifyListeners();
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        "tasks": data.tasks.map((e) => e.toJson()).toList(),
        "reminders": data.reminders.map((e) => e.toJson()).toList(),
        "events": data.events.map((e) => e.toJson()).toList(),
        "expenses": data.expenses.map((e) => e.toJson()).toList(),
        "messages": data.messages.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  /// إرسال رسالة للمساعد: بتتسجل رسالة المستخدم ورد المساعد
  /// بعد تنفيذ الأمر محليًا.
  void send(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();
    final reply = processCommand(data, trimmed, now);
    data.messages = [
      ...data.messages,
      ChatMessage(
        id: "u-${now.microsecondsSinceEpoch}",
        text: trimmed,
        fromUser: true,
        at: now,
      ),
      ChatMessage(
        id: "a-${now.microsecondsSinceEpoch}",
        text: reply,
        fromUser: false,
        at: now,
      ),
    ];
    _changed();
  }

  void toggleTask(String id) {
    data.tasks = [
      for (final t in data.tasks)
        if (t.id == id) t.copyWith(done: !t.done) else t,
    ];
    _changed();
  }

  void deleteTask(String id) {
    data.tasks = data.tasks.where((t) => t.id != id).toList();
    _changed();
  }

  void deleteExpense(String id) {
    data.expenses = data.expenses.where((e) => e.id != id).toList();
    _changed();
  }

  void deleteReminder(String id) {
    data.reminders = data.reminders.where((r) => r.id != id).toList();
    _changed();
  }

  void clearChat() {
    data.messages = [];
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);
    data = AssistantData(
      tasks: [
        TaskItem(
          id: "seed-t1",
          title: "مراجعة تقرير الشغل (مثال)",
          priority: Priority.high,
          dueAt: today.add(const Duration(hours: 3)),
          createdAt: now,
        ),
        TaskItem(
          id: "seed-t2",
          title: "شراء لبن وخبز (مثال)",
          dueAt: today.add(const Duration(days: 1)),
          createdAt: now,
        ),
        TaskItem(
          id: "seed-t3",
          title: "تجديد اشتراك النت (مثال)",
          priority: Priority.urgent,
          dueAt: today.subtract(const Duration(days: 1)),
          createdAt: now,
        ),
      ],
      reminders: [
        Reminder(
          id: "seed-r1",
          text: "الدواء (مثال)",
          at: now.add(const Duration(hours: 2)),
        ),
      ],
      events: [
        EventItem(
          id: "seed-e1",
          title: "اجتماع فريق (مثال)",
          at: today.add(const Duration(hours: 5)),
        ),
      ],
      expenses: [
        Expense(
          id: "seed-x1",
          title: "أكل (مثال)",
          amount: 150,
          category: "أكل وشرب",
          date: now,
        ),
        Expense(
          id: "seed-x2",
          title: "مواصلات (مثال)",
          amount: 60,
          category: "مواصلات",
          date: now,
        ),
      ],
      messages: [
        ChatMessage(
          id: "seed-m1",
          text: "أهلًا بيك! أنا مساعدك الذكي، وبشتغل محليًا على جهازك "
              "من غير أي API خارجي. جرّب تكتب: «لخّص يومي» أو "
              "«أضف مهمة شراء لبن بكره عاجل» أو «صرفت 150 أكل». "
              "البيانات اللي شايفها أمثلة موسومة.",
          fromUser: false,
          at: now,
        ),
      ],
    );
  }
}
