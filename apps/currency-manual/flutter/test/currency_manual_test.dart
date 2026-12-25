import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:currency_manual/main.dart";

void main() {
  group("CurrencyLogic", () {
    test("التحويل بالسعر اليدوي", () {
      expect(CurrencyLogic.convert(amount: 100, rate: 48.5), 4850);
      expect(CurrencyLogic.convert(amount: 0, rate: 48.5), 0);
    });

    test("السعر العكسي", () {
      expect(CurrencyLogic.inverseRate(2), 0.5);
      expect(CurrencyLogic.inverseRate(48.5), closeTo(0.0206, 0.0001));
    });

    test("يرفض سعر صفر أو سالب ومبلغ سالب", () {
      expect(
        () => CurrencyLogic.convert(amount: 10, rate: 0),
        throwsArgumentError,
      );
      expect(
        () => CurrencyLogic.convert(amount: -1, rate: 2),
        throwsArgumentError,
      );
    });

    test("العملات الخمس موجودة", () {
      expect(
        kCurrencies.map((Currency c) => c.code),
        containsAll(<String>["EGP", "USD", "EUR", "SAR", "AED"]),
      );
    });
  });

  testWidgets("الواجهة فيها تنبيه السعر اليدوي", (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const CurrencyApp());
    await tester.pump();
    expect(find.text("محول عملات"), findsWidgets);
    expect(find.textContaining("سعر الصرف هنا يدوي"), findsOneWidget);
  });
}
