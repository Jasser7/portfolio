import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة مكتب المحاماة: عملاء وقضايا وجلسات ودفعات، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "law_office_v1";

  List<Client> clients = [];
  List<LegalCase> cases = [];
  List<Hearing> hearings = [];
  List<FeePayment> payments = [];
  bool loaded = false;

  Client? clientById(String id) {
    for (final c in clients) {
      if (c.id == id) return c;
    }
    return null;
  }

  LegalCase? caseById(String id) {
    for (final c in cases) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _seed();
      await _persist();
    } else {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      clients = _list(j["clients"], Client.fromJson);
      cases = _list(j["cases"], LegalCase.fromJson);
      hearings = _list(j["hearings"], Hearing.fromJson);
      payments = _list(j["payments"], FeePayment.fromJson);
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
        "clients": clients.map((e) => e.toJson()).toList(),
        "cases": cases.map((e) => e.toJson()).toList(),
        "hearings": hearings.map((e) => e.toJson()).toList(),
        "payments": payments.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addClient(Client c) {
    clients = [...clients, c];
    _changed();
  }

  void addCase(LegalCase c) {
    cases = [...cases, c];
    _changed();
  }

  void setCaseStatus(String id, CaseStatus status) {
    cases = [
      for (final c in cases)
        if (c.id == id) c.copyWith(status: status) else c,
    ];
    _changed();
  }

  void deleteCase(String id) {
    cases = cases.where((c) => c.id != id).toList();
    hearings = hearings.where((h) => h.caseId != id).toList();
    payments = payments.where((p) => p.caseId != id).toList();
    _changed();
  }

  /// إضافة جلسة — بيرجع الجلسة المتعارضة لو المحامي مشغول،
  /// و null لو اتضافت بنجاح.
  Hearing? addHearing(Hearing h) {
    final conflict = findHearingConflict(hearings, cases, h);
    if (conflict != null) return conflict;
    hearings = [...hearings, h];
    _changed();
    return null;
  }

  void setHearingStatus(String id, HearingStatus status) {
    hearings = [
      for (final h in hearings)
        if (h.id == id) h.copyWith(status: status) else h,
    ];
    _changed();
  }

  void deleteHearing(String id) {
    hearings = hearings.where((h) => h.id != id).toList();
    _changed();
  }

  /// تسجيل دفعة أتعاب — بيرجع رسالة خطأ لو المبلغ أكبر من الباقي.
  String? addPayment(FeePayment p) {
    final c = caseById(p.caseId);
    if (c == null) return "القضية مش موجودة";
    if (p.amount <= 0) return "المبلغ لازم يكون أكبر من صفر";
    final balance = caseBalance(c, payments);
    if (p.amount > balance) {
      return "المبلغ أكبر من الباقي على القضية ($balance ج)";
    }
    payments = [...payments, p];
    _changed();
    return null;
  }

  void deletePayment(String id) {
    payments = payments.where((p) => p.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    clients = const [
      Client(id: "c1", name: "أحمد الشاذلي (مثال)", phone: "01000000001"),
      Client(id: "c2", name: "شركة النور للتجارة (مثال)", phone: "01000000002"),
      Client(id: "c3", name: "منى عبد الرحمن (مثال)", phone: "01000000003"),
    ];
    cases = [
      LegalCase(
        id: "k1",
        clientId: "c1",
        title: "نزاع على عقد بيع شقة (مثال)",
        caseNumber: "1234/2026 مدني",
        court: "محكمة جنوب القاهرة",
        lawyer: "أ. كريم عادل (مثال)",
        status: CaseStatus.inCourt,
        fee: 30000,
        feeDueDate: today.subtract(const Duration(days: 10)),
      ),
      LegalCase(
        id: "k2",
        clientId: "c2",
        title: "مطالبة بمستحقات توريد (مثال)",
        caseNumber: "567/2026 تجاري",
        court: "المحكمة الاقتصادية",
        lawyer: "أ. كريم عادل (مثال)",
        fee: 50000,
        feeDueDate: today.add(const Duration(days: 20)),
      ),
      LegalCase(
        id: "k3",
        clientId: "c3",
        title: "قضية أحوال شخصية (مثال)",
        caseNumber: "890/2026 أسرة",
        court: "محكمة الأسرة بالجيزة",
        lawyer: "أ. سارة محمود (مثال)",
        status: CaseStatus.appeal,
        fee: 15000,
        feeDueDate: today.add(const Duration(days: 5)),
      ),
    ];
    hearings = [
      Hearing(
        id: "h1",
        caseId: "k1",
        date: today.add(const Duration(days: 1)),
        startMinutes: 10 * 60,
        location: "قاعة 3",
      ),
      Hearing(
        id: "h2",
        caseId: "k3",
        date: today.add(const Duration(days: 2)),
        startMinutes: 11 * 60,
        location: "قاعة 1",
      ),
      Hearing(
        id: "h3",
        caseId: "k2",
        date: today.add(const Duration(days: 9)),
        startMinutes: 9 * 60 + 30,
        location: "قاعة 5",
      ),
    ];
    payments = [
      FeePayment(
          id: "p1",
          caseId: "k1",
          amount: 10000,
          date: today.subtract(const Duration(days: 40)),
          note: "دفعة أولى"),
      FeePayment(
          id: "p2",
          caseId: "k1",
          amount: 5000,
          date: today.subtract(const Duration(days: 15)),
          note: "دفعة ثانية"),
      FeePayment(
          id: "p3",
          caseId: "k2",
          amount: 20000,
          date: today.subtract(const Duration(days: 7)),
          note: "مقدم أتعاب"),
      FeePayment(
          id: "p4",
          caseId: "k3",
          amount: 15000,
          date: today.subtract(const Duration(days: 30)),
          note: "سداد كامل"),
    ];
  }
}
