import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:kitchen_timer/main.dart";

void main() {
  group("KitchenTimer", () {
    test("العد التنازلي والانتهاء", () {
      final KitchenTimer t = KitchenTimer(
        id: "1",
        name: "بيض",
        totalSeconds: 3,
      );
      expect(t.tick(), isFalse); // مش شغال
      t.start();
      expect(t.tick(), isFalse);
      expect(t.remainingSeconds, 2);
      t.tick();
      expect(t.tick(), isTrue);
      expect(t.isDone, isTrue);
      expect(t.isRunning, isFalse);
      expect(t.remainingSeconds, 0);
    });

    test("إيقاف مؤقت وإعادة وتشغيل بعد الانتهاء", () {
      final KitchenTimer t = KitchenTimer(
        id: "1",
        name: "أرز",
        totalSeconds: 60,
      );
      t.start();
      t.tick();
      t.pause();
      t.tick();
      expect(t.remainingSeconds, 59);
      t.reset();
      expect(t.remainingSeconds, 60);
      expect(t.isDone, isFalse);
    });

    test("حفظ واسترجاع القائمة ويرجع واقف", () {
      final KitchenTimer t = KitchenTimer(
        id: "1",
        name: "مكرونة",
        totalSeconds: 600,
      );
      t.start();
      t.tick();
      final List<KitchenTimer> back = TimerLogic.decode(
        TimerLogic.encode(<KitchenTimer>[t]),
      );
      expect(back.single.name, "مكرونة");
      expect(back.single.remainingSeconds, 599);
      expect(back.single.isRunning, isFalse);
    });
  });

  group("التنسيق", () {
    test("mm:ss وساعات عند الحاجة", () {
      expect(TimerLogic.format(0), "00:00");
      expect(TimerLogic.format(65), "01:05");
      expect(TimerLogic.format(3661), "1:01:01");
    });
  });

  testWidgets("الواجهة تظهر المؤقتات", (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      "timers": TimerLogic.encode(<KitchenTimer>[
        KitchenTimer(id: "1", name: "بيض مسلوق", totalSeconds: 480),
      ]),
    });
    await tester.pumpWidget(const KitchenTimerApp());
    await tester.pump();
    await tester.pump();
    expect(find.text("مؤقت مطبخ"), findsWidgets);
    expect(find.text("بيض مسلوق"), findsOneWidget);
    expect(find.text("08:00"), findsOneWidget);
  });
}
