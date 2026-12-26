import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة مركز الصيانة: فنيون وقطع غيار وبلاغات، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "service_center_v1";

  List<Technician> technicians = [];
  List<SparePart> parts = [];
  List<Ticket> tickets = [];
  bool loaded = false;

  Technician? technicianById(String id) {
    for (final t in technicians) {
      if (t.id == id) return t;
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
      technicians = _list(j["technicians"], Technician.fromJson);
      parts = _list(j["parts"], SparePart.fromJson);
      tickets = _list(j["tickets"], Ticket.fromJson);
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
        "technicians": technicians.map((e) => e.toJson()).toList(),
        "parts": parts.map((e) => e.toJson()).toList(),
        "tickets": tickets.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addTechnician(Technician t) {
    technicians = [...technicians, t];
    _changed();
  }

  void addPart(SparePart p) {
    parts = [...parts, p];
    _changed();
  }

  /// فتح بلاغ — بيرجع رسالة الخطأ أو null لو اتفتح.
  String? addTicket(Ticket ticket) {
    final tech = technicianById(ticket.technicianId);
    if (tech == null) return "اختار فني الأول";
    final error = validateNewTicket(tickets, tech, ticket);
    if (error != null) return error;
    tickets = [...tickets, ticket];
    _changed();
    return null;
  }

  /// تغيير حالة بقواعد الانتقال — بيرجع رسالة الخطأ أو null.
  String? setStatus(String id, TicketStatus status) {
    final ticket = tickets.where((t) => t.id == id).firstOrNull;
    if (ticket == null) return "البلاغ مش موجود";
    if (!canTransition(ticket.status, status)) {
      return "انتقال غير مسموح من «${ticket.status.label}» "
          "إلى «${status.label}»";
    }
    tickets = [
      for (final t in tickets)
        if (t.id == id)
          t.copyWith(
            status: status,
            deliveredAt:
                status == TicketStatus.delivered ? DateTime.now() : null,
          )
        else
          t,
    ];
    _changed();
    return null;
  }

  /// استخدام قطعة غيار في بلاغ: ينقص المخزون ويضيف التكلفة.
  String? usePart(String ticketId, String partId) {
    final part = parts.where((p) => p.id == partId).firstOrNull;
    final ticket = tickets.where((t) => t.id == ticketId).firstOrNull;
    if (part == null || ticket == null) return "بيانات ناقصة";
    if (!ticket.isOpen) return "البلاغ مقفول";
    if (part.stock <= 0) return "قطعة «${part.name}» خلصت من المخزون";
    parts = [
      for (final p in parts)
        if (p.id == partId) p.copyWith(stock: p.stock - 1) else p,
    ];
    tickets = [
      for (final t in tickets)
        if (t.id == ticketId)
          t.copyWith(partsCost: t.partsCost + part.price)
        else
          t,
    ];
    _changed();
    return null;
  }

  String? pay(String ticketId, double amount) {
    final ticket = tickets.where((t) => t.id == ticketId).firstOrNull;
    if (ticket == null) return "البلاغ مش موجود";
    final updated = applyPayment(ticket, amount);
    if (updated == null) {
      return "مبلغ غير صالح — المتبقي ${ticket.remaining.toStringAsFixed(0)} ج";
    }
    tickets = [
      for (final t in tickets)
        if (t.id == ticketId) updated else t,
    ];
    _changed();
    return null;
  }

  void deleteTicket(String id) {
    tickets = tickets.where((t) => t.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    technicians = const [
      Technician(
          id: "t1", name: "أحمد الفني (مثال)", specialty: "غسالات وثلاجات"),
      Technician(id: "t2", name: "كريم الفني (مثال)", specialty: "تكييفات"),
    ];
    parts = const [
      SparePart(id: "p1", name: "موتور غسالة (مثال)", stock: 3, price: 1800),
      SparePart(id: "p2", name: "كمبروسر ثلاجة (مثال)", stock: 2, price: 3200),
      SparePart(id: "p3", name: "كارتة تكييف (مثال)", stock: 0, price: 950),
      SparePart(id: "p4", name: "طلمبة صرف (مثال)", stock: 8, price: 350),
    ];
    tickets = [
      Ticket(
        id: "k1",
        customer: "محمود علي (مثال)",
        phone: "01000000001",
        device: "غسالة أوتوماتيك",
        issue: "مش بتعصر",
        technicianId: "t1",
        priority: Priority.urgent,
        status: TicketStatus.repairing,
        createdAt: now.subtract(const Duration(hours: 6)),
        dueAt: now.add(const Duration(days: 1)),
        partsCost: 350,
        laborCost: 400,
        paid: 300,
      ),
      Ticket(
        id: "k2",
        customer: "سارة حسن (مثال)",
        phone: "01000000002",
        device: "ثلاجة",
        issue: "تبريد ضعيف",
        technicianId: "t1",
        priority: Priority.high,
        status: TicketStatus.ready,
        createdAt: now.subtract(const Duration(days: 1)),
        dueAt: now.add(const Duration(hours: 5)),
        partsCost: 3200,
        laborCost: 600,
        paid: 2000,
      ),
      Ticket(
        id: "k3",
        customer: "يوسف عمر (مثال)",
        device: "تكييف",
        issue: "بينقط مياه",
        technicianId: "t2",
        status: TicketStatus.diagnosing,
        createdAt: now.subtract(const Duration(hours: 3)),
        dueAt: now.add(const Duration(days: 2)),
        laborCost: 250,
      ),
      Ticket(
        id: "k4",
        customer: "منى خالد (مثال)",
        device: "سخان",
        issue: "مش بيسخن",
        technicianId: "t2",
        status: TicketStatus.delivered,
        createdAt: now.subtract(const Duration(days: 5)),
        dueAt: now.subtract(const Duration(days: 3)),
        partsCost: 450,
        laborCost: 300,
        paid: 750,
        deliveredAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }
}
