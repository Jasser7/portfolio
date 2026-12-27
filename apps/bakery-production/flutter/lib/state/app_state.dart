import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة المخبز: مكونات ووصفات ودفعات وطلبات، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "bakery_production_v1";

  List<Ingredient> ingredients = [];
  List<Recipe> recipes = [];
  List<ProductionBatch> batches = [];
  List<BakeryOrder> orders = [];
  bool loaded = false;

  Recipe? recipeById(String id) {
    for (final r in recipes) {
      if (r.id == id) return r;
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
      ingredients = _list(j["ingredients"], Ingredient.fromJson);
      recipes = _list(j["recipes"], Recipe.fromJson);
      batches = _list(j["batches"], ProductionBatch.fromJson);
      orders = _list(j["orders"], BakeryOrder.fromJson);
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
        "ingredients": ingredients.map((e) => e.toJson()).toList(),
        "recipes": recipes.map((e) => e.toJson()).toList(),
        "batches": batches.map((e) => e.toJson()).toList(),
        "orders": orders.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addIngredient(Ingredient i) {
    ingredients = [...ingredients, i];
    _changed();
  }

  void addRecipe(Recipe r) {
    recipes = [...recipes, r];
    _changed();
  }

  /// بدء دفعة إنتاج: بيتحقق من كفاية المخزون ويخصم الكميات.
  /// بيرجع رسالة النقص لو المخزون مش كافي، و null لو اتضافت.
  String? addBatch(ProductionBatch batch) {
    final recipe = recipeById(batch.recipeId);
    if (recipe == null) return "الوصفة مش موجودة";
    final missing = shortages(recipe, batch.batches, ingredients);
    if (missing.isNotEmpty) {
      final parts = missing.entries.map((e) {
        final ing = ingredientById(ingredients, e.key);
        return "${ing?.name ?? e.key} ناقص ${e.value.toStringAsFixed(1)} "
            "${ing?.unit ?? ""}";
      }).join("، ");
      return "المخزون مش كافي: $parts";
    }
    ingredients = deductStock(recipe, batch.batches, ingredients);
    batches = [...batches, batch];
    _changed();
    return null;
  }

  /// تغيير حالة دفعة — الإلغاء بيرجع المكونات للمخزون.
  void setBatchStatus(String id, BatchStatus status) {
    final batch = batches.where((b) => b.id == id).firstOrNull;
    if (batch == null) return;
    if (status == BatchStatus.cancelled &&
        batch.status != BatchStatus.cancelled) {
      final recipe = recipeById(batch.recipeId);
      if (recipe != null) {
        ingredients = restoreStock(recipe, batch.batches, ingredients);
      }
    }
    batches = [
      for (final b in batches)
        if (b.id == id) b.copyWith(status: status) else b,
    ];
    _changed();
  }

  void finishBatch(String id, int produced, int waste) {
    batches = [
      for (final b in batches)
        if (b.id == id)
          b.copyWith(status: BatchStatus.done, produced: produced, waste: waste)
        else
          b,
    ];
    _changed();
  }

  void deleteBatch(String id) {
    final batch = batches.where((b) => b.id == id).firstOrNull;
    if (batch != null && batch.status != BatchStatus.cancelled) {
      final recipe = recipeById(batch.recipeId);
      if (recipe != null) {
        ingredients = restoreStock(recipe, batch.batches, ingredients);
      }
    }
    batches = batches.where((b) => b.id != id).toList();
    _changed();
  }

  void addOrder(BakeryOrder o) {
    orders = [...orders, o];
    _changed();
  }

  void setOrderStatus(String id, OrderStatus status) {
    orders = [
      for (final o in orders)
        if (o.id == id) o.copyWith(status: status) else o,
    ];
    _changed();
  }

  void deleteOrder(String id) {
    orders = orders.where((o) => o.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    ingredients = const [
      Ingredient(id: "i1", name: "دقيق (مثال)", costPerUnit: 25, stock: 120),
      Ingredient(id: "i2", name: "سكر (مثال)", costPerUnit: 35, stock: 40),
      Ingredient(id: "i3", name: "زبدة (مثال)", costPerUnit: 320, stock: 15),
      Ingredient(
          id: "i4",
          name: "بيض (مثال)",
          unit: "قطعة",
          costPerUnit: 6,
          stock: 300),
      Ingredient(id: "i5", name: "خميرة (مثال)", costPerUnit: 90, stock: 5),
      Ingredient(id: "i6", name: "كاكاو (مثال)", costPerUnit: 450, stock: 4),
    ];
    recipes = const [
      Recipe(
        id: "r1",
        name: "كرواسون زبدة (مثال)",
        salePrice: 35,
        batchYield: 24,
        lines: [
          RecipeLine(ingredientId: "i1", qtyPerBatch: 2),
          RecipeLine(ingredientId: "i3", qtyPerBatch: 1),
          RecipeLine(ingredientId: "i2", qtyPerBatch: 0.2),
          RecipeLine(ingredientId: "i5", qtyPerBatch: 0.05),
        ],
      ),
      Recipe(
        id: "r2",
        name: "رغيف بلدي (مثال)",
        salePrice: 5,
        batchYield: 100,
        lines: [
          RecipeLine(ingredientId: "i1", qtyPerBatch: 10),
          RecipeLine(ingredientId: "i5", qtyPerBatch: 0.2),
        ],
      ),
      Recipe(
        id: "r3",
        name: "كيك شوكولاتة (مثال)",
        salePrice: 180,
        batchYield: 4,
        lines: [
          RecipeLine(ingredientId: "i1", qtyPerBatch: 1.2),
          RecipeLine(ingredientId: "i2", qtyPerBatch: 1),
          RecipeLine(ingredientId: "i6", qtyPerBatch: 0.4),
          RecipeLine(ingredientId: "i4", qtyPerBatch: 12),
          RecipeLine(ingredientId: "i3", qtyPerBatch: 0.5),
        ],
      ),
    ];
    batches = [
      ProductionBatch(
        id: "b1",
        recipeId: "r2",
        date: today,
        batches: 2,
        produced: 198,
        waste: 6,
        status: BatchStatus.done,
      ),
      ProductionBatch(
        id: "b2",
        recipeId: "r1",
        date: today,
        batches: 3,
        produced: 70,
        waste: 2,
        status: BatchStatus.inProgress,
      ),
      ProductionBatch(
        id: "b3",
        recipeId: "r3",
        date: today.add(const Duration(days: 1)),
        batches: 1,
      ),
    ];
    orders = [
      BakeryOrder(
        id: "o1",
        customer: "كافيه النيل (مثال)",
        recipeId: "r1",
        qty: 48,
        dueDate: today,
        unitPrice: 35,
        status: OrderStatus.preparing,
      ),
      BakeryOrder(
        id: "o2",
        customer: "سوبر ماركت السلام (مثال)",
        recipeId: "r2",
        qty: 300,
        dueDate: today.add(const Duration(days: 1)),
        unitPrice: 5,
      ),
    ];
  }
}
