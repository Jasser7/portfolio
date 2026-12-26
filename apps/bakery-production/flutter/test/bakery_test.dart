import "package:bakery_production/models/models.dart";
import "package:flutter_test/flutter_test.dart";

const ingredients = [
  Ingredient(id: "flour", name: "دقيق", costPerUnit: 20, stock: 50),
  Ingredient(id: "butter", name: "زبدة", costPerUnit: 300, stock: 2),
  Ingredient(id: "sugar", name: "سكر", costPerUnit: 40, stock: 10),
];

const croissant = Recipe(
  id: "r1",
  name: "كرواسون",
  salePrice: 35,
  batchYield: 20,
  lines: [
    RecipeLine(ingredientId: "flour", qtyPerBatch: 2), // 40
    RecipeLine(ingredientId: "butter", qtyPerBatch: 1), // 300
    RecipeLine(ingredientId: "sugar", qtyPerBatch: 0.25), // 10
  ],
); // تكلفة الدفعة 350، القطعة 17.5

void main() {
  group("تكلفة الوحدة والربح", () {
    test("تكلفة الدفعة مجموع كميات المكونات في أسعارها", () {
      expect(recipeBatchCost(croissant, ingredients), 350);
    });

    test("تكلفة القطعة وربحها وهامشها", () {
      expect(unitCost(croissant, ingredients), 17.5);
      expect(unitProfit(croissant, ingredients), 17.5);
      expect(marginPercent(croissant, ingredients), 50);
    });

    test("وصفة من غير مكونات تكلفتها صفر ومش بتقسم على صفر", () {
      const empty =
          Recipe(id: "x", name: "فاضية", salePrice: 10, batchYield: 0);
      expect(unitCost(empty, ingredients), 0);
      expect(marginPercent(empty, ingredients), 100);
    });

    test("مكون محذوف من القائمة ما بيكسرش الحساب", () {
      const ghost = Recipe(
        id: "g",
        name: "شبح",
        salePrice: 10,
        batchYield: 10,
        lines: [RecipeLine(ingredientId: "مش-موجود", qtyPerBatch: 5)],
      );
      expect(recipeBatchCost(ghost, ingredients), 0);
    });
  });

  group("المخزون والنقص", () {
    test("الكميات المطلوبة بتتضرب في عدد الدفعات", () {
      expect(requiredQuantities(croissant, 3),
          {"flour": 6.0, "butter": 3.0, "sugar": 0.75});
    });

    test("النقص بيتحسب لكل مكون لوحده", () {
      // 3 دفعات محتاجة 3 كجم زبدة والمخزون 2
      expect(shortages(croissant, 3, ingredients), {"butter": 1.0});
      expect(canProduce(croissant, 3, ingredients), isFalse);
      expect(canProduce(croissant, 2, ingredients), isTrue);
      expect(canProduce(croissant, 0, ingredients), isFalse);
    });

    test("الخصم والإرجاع بيرجعوا المخزون زي ما كان", () {
      final after = deductStock(croissant, 2, ingredients);
      expect(ingredientById(after, "flour")!.stock, 46);
      expect(ingredientById(after, "butter")!.stock, 0);
      final back = restoreStock(croissant, 2, after);
      expect(ingredientById(back, "flour")!.stock, 50);
      expect(ingredientById(back, "butter")!.stock, 2);
      // الأصلية ما اتعدلتش
      expect(ingredientById(ingredients, "flour")!.stock, 50);
    });
  });

  group("الدفعات والهالك وملخص اليوم", () {
    final day = DateTime(2027, 3, 5);
    ProductionBatch batch({
      String id = "b",
      int produced = 100,
      int waste = 5,
      int batches = 2,
      BatchStatus status = BatchStatus.done,
      DateTime? date,
    }) =>
        ProductionBatch(
          id: id,
          recipeId: "r1",
          date: date ?? day,
          batches: batches,
          produced: produced,
          waste: waste,
          status: status,
        );

    test("نسبة الهالك والقطع السليمة", () {
      final b = batch(produced: 200, waste: 10);
      expect(b.wastePercent, 5);
      expect(b.sellable, 190);
      expect(batch(produced: 0, waste: 0).wastePercent, 0);
    });

    test("ملخص اليوم بيستثني الملغي وأيام تانية", () {
      final all = [
        batch(id: "1", produced: 100, waste: 5, batches: 2),
        batch(id: "2", produced: 50, waste: 5, batches: 1),
        batch(id: "3", produced: 999, waste: 0, status: BatchStatus.cancelled),
        batch(id: "4", produced: 999, date: DateTime(2027, 3, 6)),
      ];
      final s = daySummary(all, [croissant], ingredients, day);
      expect(s.produced, 150);
      expect(s.waste, 10);
      expect(s.sellable, 140);
      expect(s.cost, 350 * 3);
      expect(s.wastePercent, closeTo(6.67, 0.01));
    });
  });

  group("الطلبات والبحث والحفظ", () {
    test("ربح الطلب من سعر البيع ناقص تكلفة الوحدة", () {
      final order = BakeryOrder(
        id: "o1",
        customer: "كافيه",
        recipeId: "r1",
        qty: 40,
        dueDate: DateTime(2027, 3, 5),
        unitPrice: 35,
      );
      expect(order.total, 1400);
      expect(orderProfit(order, croissant, ingredients), 1400 - 17.5 * 40);
    });

    test("الطلبات المستحقة: المفتوحة اللي معادها جه أو عدى بس", () {
      BakeryOrder o(String id, DateTime due, OrderStatus s) => BakeryOrder(
            id: id,
            customer: id,
            recipeId: "r1",
            qty: 1,
            dueDate: due,
            unitPrice: 35,
            status: s,
          );
      final today = DateTime(2027, 3, 5);
      final all = [
        o("متأخر", DateTime(2027, 3, 3), OrderStatus.fresh),
        o("النهاردة", today, OrderStatus.preparing),
        o("بكرة", DateTime(2027, 3, 6), OrderStatus.fresh),
        o("اتسلم", DateTime(2027, 3, 1), OrderStatus.delivered),
      ];
      expect(dueOrders(all, today).map((e) => e.id), ["متأخر", "النهاردة"]);
    });

    test("بحث الوصفات وJSON round-trip", () {
      expect(searchRecipes([croissant], "كرو").single.id, "r1");
      expect(searchRecipes([croissant], "").length, 1);
      final back = Recipe.fromJson(croissant.toJson());
      expect(back.lines.length, 3);
      expect(back.lines.first.qtyPerBatch, 2);
      expect(unitCost(back, ingredients), 17.5);
    });
  });
}
