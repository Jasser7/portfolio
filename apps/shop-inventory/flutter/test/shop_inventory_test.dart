import "package:flutter_test/flutter_test.dart";
import "package:shop_inventory/models/models.dart";

Product product({
  String id = "p",
  String sku = "SKU-1",
  String category = "عام",
  double buy = 80,
  double sell = 100,
  int qty = 10,
  int threshold = 5,
}) {
  return Product(
    id: id,
    name: "منتج $id",
    sku: sku,
    category: category,
    buyPrice: buy,
    sellPrice: sell,
    quantity: qty,
    lowStockThreshold: threshold,
  );
}

void main() {
  group("حركات المخزون", () {
    test("الدخول بيزود الكمية", () {
      final updated = applyMovement(product(qty: 10), MovementType.stockIn, 5);
      expect(updated?.quantity, 15);
    });

    test("الخروج بينقص الكمية", () {
      final updated = applyMovement(product(qty: 10), MovementType.stockOut, 4);
      expect(updated?.quantity, 6);
    });

    test("خروج أكبر من المتاح مرفوض والمخزون ما يبقاش سالب", () {
      expect(applyMovement(product(qty: 3), MovementType.stockOut, 4), isNull);
      expect(applyMovement(product(qty: 0), MovementType.stockOut, 1), isNull);
    });

    test("خروج بكل المتاح مسموح وبيوصل لصفر", () {
      expect(applyMovement(product(qty: 3), MovementType.stockOut, 3)?.quantity,
          0);
    });

    test("كمية صفر أو سالبة مرفوضة في الاتجاهين", () {
      expect(applyMovement(product(), MovementType.stockIn, 0), isNull);
      expect(applyMovement(product(), MovementType.stockOut, -2), isNull);
    });
  });

  group("الحسابات", () {
    final products = [
      product(id: "1", buy: 80, sell: 100, qty: 10),
      product(id: "2", sku: "SKU-2", buy: 50, sell: 40, qty: 4, threshold: 5),
      product(id: "3", sku: "SKU-3", buy: 200, sell: 300, qty: 0),
    ];

    test("قيمة المخزون بسعر الشراء", () {
      expect(totalStockValue(products), 80 * 10 + 50 * 4);
    });

    test("الربح المتوقع (ممكن يبقى سالب لو البيع أقل من الشراء)", () {
      expect(totalExpectedProfit(products), 20 * 10 + (-10) * 4);
    });

    test("قيمة البيع الإجمالية والقطع", () {
      expect(totalSellValue(products), 100 * 10 + 40 * 4);
      expect(totalUnits(products), 14);
    });

    test("هامش الربح", () {
      expect(product(buy: 80, sell: 100).marginRatio, 0.25);
      expect(product(buy: 0, sell: 100).marginRatio, 0);
    });

    test("تنبيه النقص عند الحد أو أقل", () {
      expect(product(qty: 5, threshold: 5).isLowStock, isTrue);
      expect(product(qty: 6, threshold: 5).isLowStock, isFalse);
      expect(lowStockProducts(products).map((p) => p.id), ["2", "3"]);
    });
  });

  group("بحث وفلترة وSKU", () {
    final products = [
      product(id: "1", sku: "GR-001", category: "غذائية", qty: 20),
      product(id: "2", sku: "CL-010", category: "منظفات", qty: 2),
    ];

    test("بحث بالـ SKU من غير حساسية لحالة الحروف", () {
      expect(filterProducts(products, query: "gr-").single.id, "1");
    });

    test("فلترة بالفئة والنقص مع بعض", () {
      expect(filterProducts(products, category: "منظفات").single.id, "2");
      expect(filterProducts(products, onlyLowStock: true).single.id, "2");
      expect(filterProducts(products, category: "غذائية", onlyLowStock: true),
          isEmpty);
    });

    test("SKU مكرر بيتمنع", () {
      expect(skuExists(products, " gr-001 "), isTrue);
      expect(skuExists(products, "NEW-9"), isFalse);
      expect(skuExists(products, "GR-001", excludeId: "1"), isFalse);
    });

    test("JSON round-trip", () {
      final p = product(qty: 7);
      final back = Product.fromJson(p.toJson());
      expect(back.sku, p.sku);
      expect(back.quantity, 7);
      expect(back.stockValue, p.stockValue);
    });
  });
}
