import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

class AppState extends ChangeNotifier {
  static const _key = "delivery_orders_v1";

  List<DeliveryOrder> orders = [];
  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _seed();
      await _persist();
    } else {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      orders = ((j["orders"] as List<dynamic>?) ?? [])
          .map((e) => DeliveryOrder.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({"orders": orders.map((e) => e.toJson()).toList()}),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addOrder(DeliveryOrder order) {
    orders = [order, ...orders];
    _changed();
  }

  /// تغيير حالة الطلب — false لو الانتقال مش مسموح.
  bool setStatus(String id, OrderStatus status) {
    final index = orders.indexWhere((o) => o.id == id);
    if (index < 0) return false;
    if (!canTransition(orders[index].status, status)) return false;
    orders = [
      for (final o in orders)
        if (o.id == id) o.copyWith(status: status) else o,
    ];
    _changed();
    return true;
  }

  bool advanceStatus(String id) {
    final order = orders.where((o) => o.id == id).firstOrNull;
    if (order == null) return false;
    final next = nextStatus(order.status);
    if (next == null) return false;
    return setStatus(id, next);
  }

  void assignCourier(String id, String courier) {
    orders = [
      for (final o in orders)
        if (o.id == id) o.copyWith(courier: courier) else o,
    ];
    _changed();
  }

  void deleteOrder(String id) {
    orders = orders.where((o) => o.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    DateTime todayAt(int h, int m) =>
        DateTime(now.year, now.month, now.day, h, m);
    orders = [
      DeliveryOrder(
        id: "o1",
        customerName: "أحمد محمود (مثال)",
        phone: "01000000001",
        address: "شارع التحرير، عمارة 5 (مثال)",
        zone: "وسط البلد",
        itemsSummary: "2 بيتزا وسط (مثال)",
        orderValue: 420,
        deliveryFee: 35,
        courier: "كريم (مثال)",
        status: OrderStatus.delivered,
        createdAt: todayAt(13, 15),
      ),
      DeliveryOrder(
        id: "o2",
        customerName: "نورهان علي (مثال)",
        phone: "01000000002",
        address: "شارع التسعين (مثال)",
        zone: "التجمع",
        itemsSummary: "وجبة عائلية (مثال)",
        orderValue: 650,
        deliveryFee: 50,
        courier: "كريم (مثال)",
        status: OrderStatus.onTheWay,
        createdAt: todayAt(15, 40),
      ),
      DeliveryOrder(
        id: "o3",
        customerName: "عمر فاروق (مثال)",
        phone: "01000000003",
        address: "شارع مصدق (مثال)",
        zone: "الدقي",
        itemsSummary: "3 سندويتش (مثال)",
        orderValue: 240,
        deliveryFee: 30,
        status: OrderStatus.preparing,
        createdAt: todayAt(16, 5),
      ),
      DeliveryOrder(
        id: "o4",
        customerName: "هبة سامي (مثال)",
        phone: "01000000004",
        address: "شارع الجمهورية (مثال)",
        zone: "وسط البلد",
        itemsSummary: "حلويات (مثال)",
        orderValue: 310,
        deliveryFee: 35,
        status: OrderStatus.newOrder,
        createdAt: todayAt(16, 20),
      ),
      DeliveryOrder(
        id: "o5",
        customerName: "طلب ملغي (مثال)",
        phone: "01000000005",
        address: "عنوان مثال",
        zone: "الدقي",
        itemsSummary: "مثال",
        orderValue: 180,
        deliveryFee: 30,
        status: OrderStatus.cancelled,
        createdAt: todayAt(12, 0),
      ),
    ];
  }
}
