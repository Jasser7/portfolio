import "dart:math";

import "package:flutter_test/flutter_test.dart";
import "package:password_forge/main.dart";

void main() {
  group("PasswordLogic.generate", () {
    test("الطول المطلوب ويضم حرفًا من كل نوع مختار", () {
      for (int i = 0; i < 50; i++) {
        final String p = PasswordLogic.generate(
          length: 20,
          useLower: true,
          useUpper: true,
          useDigits: true,
          useSymbols: true,
        );
        expect(p.length, 20);
        expect(p.contains(RegExp(r"[a-z]")), isTrue);
        expect(p.contains(RegExp(r"[A-Z]")), isTrue);
        expect(p.contains(RegExp(r"[0-9]")), isTrue);
        expect(p.contains(RegExp(r"[^a-zA-Z0-9]")), isTrue);
      }
    });

    test("نوع واحد فقط: كل الحروف منه", () {
      final String p = PasswordLogic.generate(
        length: 12,
        useLower: false,
        useUpper: false,
        useDigits: true,
        useSymbols: false,
        random: Random(42),
      );
      expect(p, matches(RegExp(r"^[0-9]{12}$")));
    });

    test("يرفض عدم اختيار أي نوع", () {
      expect(
        () => PasswordLogic.generate(
          length: 12,
          useLower: false,
          useUpper: false,
          useDigits: false,
          useSymbols: false,
        ),
        throwsArgumentError,
      );
    });
  });

  group("القوة", () {
    test("كلمة طويلة متنوعة قوية جدًا وقصيرة ضعيفة", () {
      expect(PasswordLogic.strengthScore("Abcdef1!ghij2@klm"), 4);
      expect(PasswordLogic.strengthScore("abc"), lessThanOrEqualTo(1));
      expect(PasswordLogic.strengthLabel(4), "قوية جدًا");
    });
  });

  testWidgets("الواجهة تولّد كلمة مرور وتعرض القوة", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const PasswordForgeApp());
    await tester.pump();
    expect(find.text("مولد كلمات مرور"), findsWidgets);
    expect(find.textContaining("القوة:"), findsOneWidget);
    expect(find.text("نسخ"), findsOneWidget);
  });
}
