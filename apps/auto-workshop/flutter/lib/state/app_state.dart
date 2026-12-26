import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة الورشة: فنيون وقطع غيار وأوامر شغل، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "auto_workshop_v1";

  List<Technician> technicians = [];
  List<Part> parts = [];
  List<WorkOrder> orders = [];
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
      parts = _list(j["parts"], Part.fromJson);
      orders = _list(j["orders"], WorkOrder.fromJson);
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
        "orders": orders.map((e) => e.toJson()).toList(),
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

  void addPart(Part p) {
    parts = [...parts, p];
    _changed();
  }

  String? addOrder(WorkOrder order) {
    final tech = technicianById(order.technicianId);
    if (tech == null) return "اختار فني الأول";
    final error = validateNewOrder(orders, tech, order);
    if (error != null) return error;
    orders = [...orders, order];
    _changed();
    return null;
  }

  String? setStatus(String id, OrderStatus status) {
    final order = orders.where((o) => o.id == id).firstOrNull;
    if (order == null) return "الأمر مش موجود";
    final error = validateTransition(orders, order, status);
    if (error != null) return error;
    orders = [
      for (final o in orders)
        if (o.id == id) o.copyWith(status: status) else o,
    ];
    _changed();
    return null;
  }

  /// إضافة قطعة لأمر شغل: تنقص المخزون وتدخل في الفاتورة.
  String? addPartToOrder(String orderId, String partId, int quantity) {
    final part = parts.where((p) => p.id == partId).firstOrNull;
    final order = orders.where((o) => o.id == orderId).firstOrNull;
    if (part == null || order == null) return "بيانات ناقصة";
    if (!order.isOpen) return "الأمر مقفول";
    if (quantity <= 0) return "الكمية لازم تكون أكبر من صفر";
    if (part.stock < quantity) {
      return "مخزون «${part.name}» ${part.stock} بس";
    }
    parts = [
      for (final p in parts)
        if (p.id == partId) p.copyWith(stock: p.stock - quantity) else p,
    ];
    orders = [
      for (final o in orders)
        if (o.id == orderId)
          o.copyWith(partLines: [
            ...o.partLines,
            PartLine(
              partId: part.id,
              name: part.name,
              quantity: quantity,
              unitPrice: part.price,
            ),
          ])
        else
          o,
    ];
    _changed();
    return null;
  }

  String? setLabor(String orderId, double hours, double discountPercent) {
    if (hours < 0) return "ساعات المصنعية ما تكونش سالبة";
    if (discountPercent < 0 || discountPercent > 100) {
      return "نسبة الخصم لازم تكون بين 0 و100";
    }
    orders = [
      for (final o in orders)
        if (o.id == orderId)
          o.copyWith(laborHours: hours, discountPercent: discountPercent)
        else
          o,
    ];
    _changed();
    return null;
  }

  String? pay(String orderId, double amount) {
    final order = orders.where((o) => o.id == orderId).firstOrNull;
    if (order == null) return "الأمر مش موجود";
    final updated = applyPayment(order, amount);
    if (updated == null) {
      return "مبلغ غير صالح — المتبقي ${order.remaining.toStringAsFixed(0)} ج";
    }
    orders = [
      for (final o in orders)
        if (o.id == orderId) updated else o,
    ];
    _changed();
    return null;
  }

  void deleteOrder(String id) {
    orders = orders.where((o) => o.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    technicians = const [
      Technician(id: "t1", name: "حسن الميكانيكي (مثال)", specialty: "محركات"),
      Technician(id: "t2", name: "عمر الكهربائي (مثال)", specialty: "كهرباء"),
    ];
    parts = const [
      Part(id: "p1", name: "تيل فرامل (مثال)", stock: 6, price: 850),
      Part(id: "p2", name: "بطارية 70 أمبير (مثال)", stock: 3, price: 3400),
      Part(id: "p3", name: "فلتر زيت (مثال)", stock: 20, price: 180),
      Part(id: "p4", name: "دينامو (مثال)", stock: 0, price: 4200),
    ];
    orders = [
      WorkOrder(
        id: "o1",
        customer: "محمود علي (مثال)",
        phone: "01000000001",
        car: "هيونداي إلنترا",
        plate: "أ ب ج 1234",
        issue: "صوت في الفرامل",
        technicianId: "t1",
        status: OrderStatus.repairing,
        createdAt: now.subtract(const Duration(hours: 5)),
        dueAt: now.add(const Duration(days: 1)),
        partLines: const [
          PartLine(
              partId: "p1",
              name: "تيل فرامل (مثال)",
              quantity: 1,
              unitPrice: 850),
        ],
        laborHours: 2,
        laborRate: 250,
        paid: 500,
      ),
      WorkOrder(
        id: "o2",
        customer: "سارة حسن (مثال)",
        car: "كيا سيراتو",
        plate: "د هـ و 5678",
        issue: "العربية مش بتدور",
        technicianId: "t2",
        status: OrderStatus.ready,
        createdAt: now.subtract(const Duration(days: 1)),
        dueAt: now.add(const Duration(hours: 4)),
        partLines: const [
          PartLine(
              partId: "p2",
              name: "بطارية 70 أمبير (مثال)",
              quantity: 1,
              unitPrice: 3400),
        ],
        laborHours: 1,
        laborRate: 250,
        discountPercent: 10,
        paid: 2000,
      ),
      WorkOrder(
        id: "o3",
        customer: "يوسف عمر (مثال)",
        car: "تويوتا كورولا",
        issue: "تغيير زيت وفلاتر",
        technicianId: "t1",
        status: OrderStatus.inspecting,
        createdAt: now.subtract(const Duration(hours: 2)),
        dueAt: now.add(const Duration(days: 2)),
        laborHours: 1,
      ),
    ];
  }
}
