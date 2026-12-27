import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة الصيدلية: موردون وأصناف وتشغيلات ومبيعات، حفظ محلي JSON.
/// نموذج تنظيمي للتجربة — مش نظام طبي أو صيدلي معتمد.
class AppState extends ChangeNotifier {
  static const _key = "pharmacy_manager_v1";

  List<Supplier> suppliers = [];
  List<Item> items = [];
  List<Batch> batches = [];
  List<Sale> sales = [];
  bool loaded = false;

  Supplier? supplierById(String id) {
    for (final s in suppliers) {
      if (s.id == id) return s;
    }
    return null;
  }

  Item? itemById(String id) {
    for (final i in items) {
      if (i.id == id) return i;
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
      suppliers = _list(j["suppliers"], Supplier.fromJson);
      items = _list(j["items"], Item.fromJson);
      batches = _list(j["batches"], Batch.fromJson);
      sales = _list(j["sales"], Sale.fromJson);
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
        "suppliers": suppliers.map((e) => e.toJson()).toList(),
        "items": items.map((e) => e.toJson()).toList(),
        "batches": batches.map((e) => e.toJson()).toList(),
        "sales": sales.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addSupplier(Supplier s) {
    suppliers = [...suppliers, s];
    _changed();
  }

  void addItem(Item item) {
    items = [...items, item];
    _changed();
  }

  String? addBatch(Batch batch) {
    if (batch.quantity <= 0) return "الكمية لازم تكون أكبر من صفر";
    if (batch.batchNo.trim().isEmpty) return "رقم التشغيلة مطلوب";
    batches = [...batches, batch];
    _changed();
    return null;
  }

  /// بيع بقاعدة FEFO — بيرجع رسالة الخطأ أو null.
  String? sell(String itemId, int quantity) {
    final item = itemById(itemId);
    if (item == null) return "الصنف مش موجود";
    final now = DateTime.now();
    final result = executeSale(
      batches,
      item,
      quantity,
      now,
      saleId: now.microsecondsSinceEpoch.toString(),
    );
    if (result == null) {
      final available = sellableStock(batches, itemId, now);
      return "المخزون الصالح $available بس (المنتهي ما بيتباعش)";
    }
    batches = result.$1;
    sales = [...sales, result.$2];
    _changed();
    return null;
  }

  void deleteItem(String id) {
    items = items.where((i) => i.id != id).toList();
    batches = batches.where((b) => b.itemId != id).toList();
    _changed();
  }

  void deleteBatch(String id) {
    batches = batches.where((b) => b.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    suppliers = const [
      Supplier(id: "s1", name: "شركة التوزيع (مثال)", phone: "01000000001"),
      Supplier(id: "s2", name: "مخزن الأدوية (مثال)", phone: "01000000002"),
    ];
    items = const [
      Item(
        id: "i1",
        name: "مسكن أقراص (مثال)",
        category: "مسكنات",
        supplierId: "s1",
        price: 45,
        minStock: 20,
      ),
      Item(
        id: "i2",
        name: "فيتامين سي فوار (مثال)",
        category: "فيتامينات",
        supplierId: "s1",
        price: 80,
        minStock: 15,
      ),
      Item(
        id: "i3",
        name: "مطهر جروح (مثال)",
        category: "إسعافات",
        supplierId: "s2",
        price: 35,
        minStock: 10,
      ),
      Item(
        id: "i4",
        name: "شراب كحة (مثال)",
        category: "برد وكحة",
        supplierId: "s2",
        price: 60,
        minStock: 12,
      ),
    ];
    batches = [
      Batch(
        id: "b1",
        itemId: "i1",
        batchNo: "B-101",
        quantity: 40,
        expiry: now.add(const Duration(days: 45)),
        cost: 30,
      ),
      Batch(
        id: "b2",
        itemId: "i1",
        batchNo: "B-102",
        quantity: 60,
        expiry: now.add(const Duration(days: 400)),
        cost: 32,
      ),
      Batch(
        id: "b3",
        itemId: "i2",
        batchNo: "B-201",
        quantity: 8,
        expiry: now.add(const Duration(days: 200)),
        cost: 55,
      ),
      Batch(
        id: "b4",
        itemId: "i3",
        batchNo: "B-301",
        quantity: 25,
        expiry: now.subtract(const Duration(days: 10)),
        cost: 20,
      ),
      Batch(
        id: "b5",
        itemId: "i4",
        batchNo: "B-401",
        quantity: 30,
        expiry: now.add(const Duration(days: 80)),
        cost: 40,
      ),
    ];
    sales = [
      Sale(
        id: "sale1",
        itemId: "i1",
        quantity: 5,
        revenue: 225,
        costTotal: 150,
        date: now,
      ),
    ];
  }
}
