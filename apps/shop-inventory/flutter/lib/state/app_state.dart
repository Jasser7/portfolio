import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

class AppState extends ChangeNotifier {
  static const _key = "shop_inventory_v1";

  List<Product> products = [];
  List<StockMovement> movements = [];
  bool loaded = false;

  Product? productById(String id) {
    for (final p in products) {
      if (p.id == id) return p;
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
      products = _list(j["products"], Product.fromJson);
      movements = _list(j["movements"], StockMovement.fromJson);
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
        "products": products.map((e) => e.toJson()).toList(),
        "movements": movements.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  /// إضافة منتج — false لو الـ SKU مكرر.
  bool addProduct(Product p) {
    if (skuExists(products, p.sku)) return false;
    products = [...products, p];
    _changed();
    return true;
  }

  void deleteProduct(String id) {
    products = products.where((p) => p.id != id).toList();
    movements = movements.where((m) => m.productId != id).toList();
    _changed();
  }

  /// تسجيل حركة دخول/خروج — false لو مرفوضة (خروج أكبر من المتاح مثلًا).
  bool recordMovement(StockMovement movement) {
    final product = productById(movement.productId);
    if (product == null) return false;
    final updated = applyMovement(product, movement.type, movement.quantity);
    if (updated == null) return false;
    products = [
      for (final p in products)
        if (p.id == updated.id) updated else p,
    ];
    movements = [movement, ...movements];
    _changed();
    return true;
  }

  List<StockMovement> movementsFor(String productId) =>
      movements.where((m) => m.productId == productId).toList();

  void _seed() {
    products = const [
      Product(
        id: "p1",
        name: "سكر أبيض 1 كجم (مثال)",
        sku: "GR-001",
        category: "مواد غذائية",
        buyPrice: 32,
        sellPrice: 40,
        quantity: 48,
        lowStockThreshold: 10,
      ),
      Product(
        id: "p2",
        name: "زيت عباد الشمس 1 لتر (مثال)",
        sku: "GR-002",
        category: "مواد غذائية",
        buyPrice: 85,
        sellPrice: 105,
        quantity: 6,
        lowStockThreshold: 8,
      ),
      Product(
        id: "p3",
        name: "مسحوق غسيل 3 كجم (مثال)",
        sku: "CL-010",
        category: "منظفات",
        buyPrice: 210,
        sellPrice: 265,
        quantity: 14,
        lowStockThreshold: 5,
      ),
      Product(
        id: "p4",
        name: "شامبو 400 مل (مثال)",
        sku: "PC-020",
        category: "عناية شخصية",
        buyPrice: 95,
        sellPrice: 130,
        quantity: 0,
        lowStockThreshold: 5,
      ),
    ];
    final now = DateTime.now();
    movements = [
      StockMovement(
        id: "m1",
        productId: "p1",
        type: MovementType.stockIn,
        quantity: 50,
        date: now.subtract(const Duration(days: 3)),
        note: "توريد مثال",
      ),
      StockMovement(
        id: "m2",
        productId: "p1",
        type: MovementType.stockOut,
        quantity: 2,
        date: now.subtract(const Duration(days: 1)),
        note: "بيع مثال",
      ),
    ];
  }
}
