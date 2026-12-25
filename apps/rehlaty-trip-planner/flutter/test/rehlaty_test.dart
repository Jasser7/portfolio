import "package:flutter_test/flutter_test.dart";
import "package:rehlaty_trip_planner/models/itinerary_item.dart";
import "package:rehlaty_trip_planner/models/packing_item.dart";
import "package:rehlaty_trip_planner/models/trip.dart";
import "package:rehlaty_trip_planner/models/trip_expense.dart";
import "package:rehlaty_trip_planner/utils/format.dart";

void main() {
  group("الرحلة والعد التنازلي", () {
    final trip = Trip(
      id: "t1",
      title: "إجازة على البحر",
      destination: "الغردقة",
      startDate: DateTime(2027, 1, 10),
      endDate: DateTime(2027, 1, 14),
      budget: 14000,
    );

    test("عدد الأيام والليالي", () {
      expect(trip.daysCount, 5);
      expect(trip.nightsCount, 4);
      expect(trip.dateOfDay(0), DateTime(2027, 1, 10));
      expect(trip.dateOfDay(4), DateTime(2027, 1, 14));
    });

    test("الحالة: قادمة / جارية / سابقة", () {
      expect(trip.status(from: DateTime(2027, 1, 1)), TripStatus.upcoming);
      expect(trip.status(from: DateTime(2027, 1, 12)), TripStatus.ongoing);
      expect(trip.status(from: DateTime(2027, 1, 20)), TripStatus.past);
    });

    test("أيام فاضلة على السفر", () {
      expect(trip.daysUntilStart(from: DateTime(2027, 1, 1)), 9);
      expect(trip.daysUntilStart(from: DateTime(2027, 1, 10)), 0);
    });

    test("وصف العد التنازلي بالعربي", () {
      expect(countdownLabel(0), "النهاردة!");
      expect(countdownLabel(1), "بكرة!");
      expect(countdownLabel(12), "فاضل 12 يوم");
    });

    test("JSON رايح جاي", () {
      final restored = Trip.fromJson(trip.toJson());
      expect(restored.destination, "الغردقة");
      expect(restored.budget, 14000);
      expect(restored.startDate, DateTime(2027, 1, 10));
    });
  });

  group("ميزانية الرحلة", () {
    final expenses = [
      TripExpense(
        id: "1",
        tripId: "t1",
        title: "فندق",
        amount: 7600,
        category: "إقامة",
        date: DateTime(2026, 12, 1),
      ),
      TripExpense(
        id: "2",
        tripId: "t1",
        title: "رحلة بحرية",
        amount: 1100,
        category: "أنشطة وجولات",
        date: DateTime(2026, 12, 2),
      ),
      TripExpense(
        id: "3",
        tripId: "t1",
        title: "عشا",
        amount: 600,
        category: "أكل وشرب",
        date: DateTime(2026, 12, 3),
      ),
    ];

    test("الإجمالي والمتبقي ونسبة الصرف", () {
      final spent = totalTripExpenses(expenses);
      expect(spent, 9300);
      expect(budgetRemaining(14000, spent), 4700);
      expect(budgetUsageRatio(14000, spent), closeTo(0.664, 0.001));
      expect(budgetUsageRatio(0, spent), 0);
    });

    test("تجميع حسب التصنيف", () {
      final breakdown = tripExpensesByCategory(expenses);
      expect(breakdown["إقامة"], 7600);
      expect(breakdown.keys.first, "إقامة");
    });
  });

  group("البرنامج والشنطة", () {
    test("تجميع البرنامج حسب اليوم مرتب بالوقت", () {
      final items = [
        const ItineraryItem(
            id: "1", tripId: "t1", dayOffset: 1, title: "ب", time: "15:00"),
        const ItineraryItem(
            id: "2", tripId: "t1", dayOffset: 0, title: "أ", time: "09:00"),
        const ItineraryItem(
            id: "3", tripId: "t1", dayOffset: 1, title: "ج", time: "08:00"),
      ];
      final grouped = groupItineraryByDay(items);
      expect(grouped.keys.toList(), [0, 1]);
      expect(grouped[1]!.map((i) => i.title).toList(), ["ج", "ب"]);
    });

    test("نسبة تجهيز الشنطة", () {
      final items = [
        const PackingItem(
            id: "1",
            tripId: "t1",
            title: "بطاقة",
            category: "مستندات وفلوس",
            packed: true),
        const PackingItem(
            id: "2", tripId: "t1", title: "مايوه", category: "ملابس"),
        const PackingItem(
            id: "3",
            tripId: "t1",
            title: "شاحن",
            category: "إلكترونيات",
            packed: true),
        const PackingItem(
            id: "4", tripId: "t1", title: "واقي شمس", category: "عناية شخصية"),
      ];
      expect(packingProgress(items), 0.5);
      expect(packingProgress(const []), 0);
    });
  });

  group("حالة الحجز", () {
    test("القيمة الافتراضية قيد التخطيط والعناوين بالعربي", () {
      final t = Trip(
        id: "x",
        title: "رحلة",
        destination: "دهب",
        startDate: DateTime(2027, 2, 1),
        endDate: DateTime(2027, 2, 4),
        budget: 8000,
      );
      expect(t.bookingStatus, BookingStatus.planning);
      expect(BookingStatus.planning.label, "قيد التخطيط");
      expect(BookingStatus.partiallyBooked.label, "حجز جزئي");
      expect(BookingStatus.fullyBooked.label, "مؤكدة بالكامل");
    });

    test("JSON round-trip بيحفظ حالة الحجز", () {
      final t = Trip(
        id: "x",
        title: "رحلة",
        destination: "دهب",
        startDate: DateTime(2027, 2, 1),
        endDate: DateTime(2027, 2, 4),
        budget: 8000,
        bookingStatus: BookingStatus.fullyBooked,
      );
      expect(
          Trip.fromJson(t.toJson()).bookingStatus, BookingStatus.fullyBooked);
    });

    test("بيانات قديمة من غير حالة حجز بتتقرأ قيد التخطيط", () {
      final json = {
        "id": "old",
        "title": "رحلة قديمة",
        "destination": "سيوة",
        "startDate": "2027-03-01T00:00:00.000",
        "endDate": "2027-03-03T00:00:00.000",
        "budget": 5000,
      };
      expect(Trip.fromJson(json).bookingStatus, BookingStatus.planning);
    });
  });
}
