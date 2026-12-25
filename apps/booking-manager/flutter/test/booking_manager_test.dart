import "package:booking_manager/models/models.dart";
import "package:flutter_test/flutter_test.dart";

Booking booking({
  String id = "b",
  String employee = "e1",
  int start = 720,
  int duration = 60,
  double price = 450,
  double deposit = 100,
  BookingStatus status = BookingStatus.confirmed,
  DateTime? date,
}) {
  return Booking(
    id: id,
    customerName: "عميل $id",
    serviceId: "s1",
    employeeId: employee,
    date: date ?? DateTime(2027, 1, 10),
    startMinutes: start,
    durationMinutes: duration,
    price: price,
    deposit: deposit,
    status: status,
  );
}

void main() {
  group("منع تعارض الحجوزات لنفس الموظف", () {
    test("تداخل جزئي أو احتواء كامل يعتبر تعارض", () {
      final existing = [booking(id: "1", start: 720, duration: 60)];
      expect(hasConflict(existing, booking(id: "2", start: 750)), isTrue);
      expect(hasConflict(existing, booking(id: "2", start: 690)), isTrue);
      expect(hasConflict(existing, booking(id: "2", start: 700, duration: 180)),
          isTrue);
      expect(hasConflict(existing, booking(id: "2", start: 730, duration: 10)),
          isTrue);
    });

    test("حجز يبدأ لحظة انتهاء اللي قبله مش تعارض", () {
      final existing = [booking(id: "1", start: 720, duration: 60)];
      expect(hasConflict(existing, booking(id: "2", start: 780)), isFalse);
      expect(hasConflict(existing, booking(id: "2", start: 660, duration: 60)),
          isFalse);
    });

    test("موظف مختلف أو يوم مختلف مش تعارض", () {
      final existing = [booking(id: "1")];
      expect(hasConflict(existing, booking(id: "2", employee: "e2")), isFalse);
      expect(
        hasConflict(existing, booking(id: "2", date: DateTime(2027, 1, 11))),
        isFalse,
      );
    });

    test("الحجز الملغي بيحرر الوقت", () {
      final existing = [booking(id: "1", status: BookingStatus.cancelled)];
      expect(hasConflict(existing, booking(id: "2")), isFalse);
    });

    test("findConflict بيرجع الحجز المتعارض", () {
      final existing = [booking(id: "1"), booking(id: "2", start: 900)];
      expect(findConflict(existing, booking(id: "3", start: 730))?.id, "1");
      expect(findConflict(existing, booking(id: "3", start: 1000)), isNull);
    });
  });

  group("العربون والمتبقي وملخص اليوم", () {
    final day = DateTime(2027, 1, 10);
    final all = [
      booking(id: "1", start: 900, price: 200, deposit: 50),
      booking(
          id: "2",
          start: 720,
          price: 450,
          deposit: 450,
          status: BookingStatus.completed),
      booking(
          id: "3",
          start: 800,
          price: 600,
          deposit: 200,
          status: BookingStatus.pending),
      booking(
          id: "4",
          start: 1000,
          price: 999,
          deposit: 999,
          status: BookingStatus.cancelled),
    ];

    test("المتبقي = السعر - العربون وما ينزلش عن صفر", () {
      expect(booking(price: 450, deposit: 100).remaining, 350);
      expect(booking(price: 450, deposit: 500).remaining, 0);
      expect(booking(price: 450, deposit: 450).remaining, 0);
    });

    test("حجوزات اليوم مرتبة بالوقت", () {
      expect(bookingsOn(all, day).map((b) => b.id), ["2", "3", "1", "4"]);
    });

    test("إيراد اليوم من المكتمل بس", () {
      expect(dayRevenue(all, day), 450);
    });

    test("العربون المحصل بيستثني الملغي", () {
      expect(dayDeposits(all, day), 50 + 450 + 200);
    });

    test("المتبقي المستحق من المؤكد وقيد التأكيد بس", () {
      expect(dayRemainingDue(all, day), 150 + 400);
    });

    test("دقائق شغل الموظف في اليوم", () {
      expect(employeeBookedMinutes(all, "e1", day), 60 * 3);
      expect(employeeBookedMinutes(all, "e2", day), 0);
    });

    test("JSON round-trip", () {
      final b = booking(status: BookingStatus.pending);
      final back = Booking.fromJson(b.toJson());
      expect(back.status, BookingStatus.pending);
      expect(back.remaining, b.remaining);
      expect(back.endMinutes, 780);
    });
  });
}
