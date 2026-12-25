import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:pantry_stock/main.dart";

PantryItem item(String name, double qty, double threshold, [int? expiryDays]) {
  return PantryItem(
    id: name,
    name: name,
    quantity: qty,
    unit: "قطعة",
    threshold: threshold,
    expiry: expiryDays == null
        ? null
        : DateTime.now().add(Duration(days: expiryDays)),
  );
}

void main() {
  group("PantryItem", () {
    test("ناقص عند حد التنبيه أو أقل", () {
      expect(item("لبن", 1, 1).isLow, isTrue);
      expect(item("لبن", 0, 1).isLow, isTrue);
      expect(item("لبن", 3, 1).isLow, isFalse);
    });

    test("قرب ينتهي خلال 7 أيام ومنتهي بعد التاريخ", () {
      expect(item("زبادي", 2, 0, 3).isExpiringSoon, isTrue);
      expect(item("زبادي", 2, 0, 30).isExpiringSoon, isFalse);
      expect(item("زبادي", 2, 0, -1).isExpired, isTrue);
      expect(item("زبادي", 2, 0, -1).isExpiringSoon, isFalse);
      expect(item("أرز", 2, 0).isExpired, isFalse);
    });

    test("حفظ واسترجاع JSON", () {
      final List<PantryItem> items = <PantryItem>[item("أرز", 2, 1, 90)];
      final List<PantryItem> back = PantryLogic.decode(
        PantryLogic.encode(items),
      );
      expect(back.single.name, "أرز");
      expect(back.single.quantity, 2);
      expect(back.single.expiry, isNotNull);
    });
  });

  group("البحث والترتيب", () {
    test("بحث بالاسم واللي محتاج انتباه الأول", () {
      final List<PantryItem> items = <PantryItem>[
        item("سكر", 5, 1),
        item("لبن", 1, 1),
        item("أرز", 4, 1),
      ];
      final List<PantryItem> all = PantryLogic.search(items, "");
      expect(all.first.name, "لبن");
      expect(PantryLogic.search(items, "أر").single.name, "أرز");
      expect(PantryLogic.search(items, "قهوة"), isEmpty);
    });
  });

  testWidgets("الواجهة تظهر الأصناف والبحث", (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      "items": PantryLogic.encode(<PantryItem>[item("أرز", 2, 1)]),
    });
    await tester.pumpWidget(const PantryApp());
    await tester.pump();
    await tester.pump();
    expect(find.text("مخزون مطبخي"), findsWidgets);
    expect(find.text("أرز"), findsOneWidget);
    expect(find.text("بحث عن صنف"), findsOneWidget);
  });
}
