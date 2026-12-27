import "package:flutter_test/flutter_test.dart";
import "package:pharmacy_manager/models/models.dart";

final now = DateTime(2027, 1, 10);

Batch batch(String id, int qty, int expiryInDays, {double cost = 30}) {
  return Batch(
    id: id,
    itemId: "i1",
    batchNo: "B-$id",
    quantity: qty,
    expiry: now.add(Duration(days: expiryInDays)),
    cost: cost,
  );
}

const item = Item(id: "i1", name: "صنف", price: 45, minStock: 20);

void main() {
  group("الصلاحية", () {
    test("منتهي وقرب انتهاء وصالح", () {
      expect(batch("1", 5, -1).isExpired(now), isTrue);
      expect(batch("2", 5, 45).isExpiringSoon(now), isTrue);
      expect(batch("3", 5, 400).isExpiringSoon(now), isFalse);
      expect(batch("4", 5, 0).isExpired(now), isFalse);
      expect(batch("4", 5, 0).isExpiringSoon(now), isTrue);
    });

    test("المخزون الصالح بيستبعد المنتهي", () {
      final batches = [
        batch("1", 40, 45),
        batch("2", 60, 400),
        batch("3", 25, -10)
      ];
      expect(sellableStock(batches, "i1", now), 100);
      expect(totalStock(batches, "i1"), 125);
    });

    test("تنبيهات قرب الانتهاء والمنتهي", () {
      final batches = [
        batch("1", 40, 45),
        batch("2", 60, 400),
        batch("3", 25, -10)
      ];
      expect(expiringSoonBatches(batches, now).map((b) => b.id), ["1"]);
      expect(expiredBatches(batches, now).map((b) => b.id), ["3"]);
    });

    test("نقص المخزون تحت الحد الأدنى", () {
      expect(isLowStock(item, [batch("1", 8, 200)], now), isTrue);
      expect(isLowStock(item, [batch("1", 25, 200)], now), isFalse);
      // مخزون كبير بس منتهي = نقص برضه
      expect(isLowStock(item, [batch("1", 100, -5)], now), isTrue);
    });
  });

  group("بيع FEFO", () {
    test("الأقرب انتهاءً يتصرف الأول", () {
      final batches = [batch("late", 60, 400), batch("soon", 40, 45)];
      final plan = planFefoSale(batches, "i1", 50, now)!;
      expect(plan.length, 2);
      expect(plan[0].$1.id, "soon");
      expect(plan[0].$2, 40);
      expect(plan[1].$1.id, "late");
      expect(plan[1].$2, 10);
    });

    test("المنتهي ما بيتباعش حتى لو هو المخزون الوحيد", () {
      final batches = [batch("old", 100, -1)];
      expect(planFefoSale(batches, "i1", 1, now), isNull);
      expect(executeSale(batches, item, 1, now, saleId: "s"), isNull);
    });

    test("كمية أكبر من الصالح تترفض", () {
      final batches = [batch("1", 10, 100), batch("2", 100, -1)];
      expect(planFefoSale(batches, "i1", 11, now), isNull);
      expect(planFefoSale(batches, "i1", 0, now), isNull);
    });

    test("تنفيذ البيع ينقص التشغيلات ويحسب الإيراد والربح", () {
      final batches = [
        batch("soon", 40, 45, cost: 30),
        batch("late", 60, 400, cost: 32),
      ];
      final (updated, sale) =
          executeSale(batches, item, 50, now, saleId: "s1")!;
      expect(updated.firstWhere((b) => b.id == "soon").quantity, 0);
      expect(updated.firstWhere((b) => b.id == "late").quantity, 50);
      expect(sale.revenue, 45 * 50);
      expect(sale.costTotal, 40 * 30 + 10 * 32);
      expect(sale.profit, sale.revenue - sale.costTotal);
    });
  });

  group("قيمة ومبيعات وبحث", () {
    test("قيمة المخزون الصالح بالتكلفة", () {
      final batches = [
        batch("1", 10, 100, cost: 30),
        batch("2", 10, -1, cost: 99)
      ];
      expect(inventoryValue(batches, now), 300);
    });

    test("مبيعات اليوم إيراد وربح", () {
      final sales = [
        Sale(
            id: "1",
            itemId: "i1",
            quantity: 5,
            revenue: 225,
            costTotal: 150,
            date: now),
        Sale(
            id: "2",
            itemId: "i1",
            quantity: 1,
            revenue: 45,
            costTotal: 30,
            date: now.subtract(const Duration(days: 1))),
      ];
      expect(salesRevenueOn(sales, now), 225);
      expect(salesProfitOn(sales, now), 75);
    });

    test("أقرب صلاحية وبحث وJSON", () {
      final batches = [batch("1", 10, 400), batch("2", 10, 45)];
      expect(
          nearestExpiry(batches, "i1", now), now.add(const Duration(days: 45)));
      expect(searchItems([item], "صنف").length, 1);
      expect(searchItems([item], "مش موجود"), isEmpty);
      final back = Batch.fromJson(batches.first.toJson());
      expect(back.batchNo, batches.first.batchNo);
      expect(back.quantity, 10);
    });
  });
}
