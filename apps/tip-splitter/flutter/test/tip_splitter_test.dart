import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:tip_splitter/main.dart";

void main() {
  group("TipLogic", () {
    test("يحسب البقشيش والإجمالي والنصيب", () {
      final TipResult r = TipLogic.calculate(
        amount: 450,
        tipPercent: 10,
        people: 3,
        rounding: RoundingMode.none,
      );
      expect(r.tipAmount, 45);
      expect(r.total, 495);
      expect(r.perPerson, 165);
      expect(r.extra, 0);
    });

    test("التقريب لأقرب 5 يرفع النصيب ويحسب الزيادة", () {
      final TipResult r = TipLogic.calculate(
        amount: 100,
        tipPercent: 0,
        people: 3,
        rounding: RoundingMode.five,
      );
      expect(r.perPersonExact, closeTo(33.33, 0.01));
      expect(r.perPerson, 35);
      expect(r.collected, 105);
      expect(r.extra, 5);
    });

    test("يرفض عدد أفراد أقل من 1 ومبلغ سالب", () {
      expect(
        () => TipLogic.calculate(
          amount: 100,
          tipPercent: 10,
          people: 0,
          rounding: RoundingMode.none,
        ),
        throwsArgumentError,
      );
      expect(
        () => TipLogic.calculate(
          amount: -5,
          tipPercent: 10,
          people: 2,
          rounding: RoundingMode.none,
        ),
        throwsArgumentError,
      );
    });
  });

  testWidgets("الواجهة تظهر العنوان والنتيجة", (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const TipSplitterApp());
    await tester.pump();
    expect(find.text("تقسيم فاتورة"), findsWidgets);
    expect(find.text("كل فرد يدفع"), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
  });
}
