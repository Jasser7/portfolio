import "package:clinic_manager/models/models.dart";
import "package:flutter_test/flutter_test.dart";

Appointment appt({
  String id = "a",
  String doctor = "d1",
  int start = 600,
  int duration = 30,
  double price = 300,
  AppointmentStatus status = AppointmentStatus.waiting,
  DateTime? date,
}) {
  return Appointment(
    id: id,
    patientId: "p1",
    doctorId: doctor,
    serviceId: "s1",
    date: date ?? DateTime(2027, 1, 10),
    startMinutes: start,
    durationMinutes: duration,
    price: price,
    status: status,
  );
}

void main() {
  group("منع تعارض المواعيد لنفس الطبيب", () {
    test("تداخل جزئي يعتبر تعارض", () {
      final existing = [appt(id: "1", start: 600, duration: 30)];
      expect(hasConflict(existing, appt(id: "2", start: 615)), isTrue);
      expect(hasConflict(existing, appt(id: "2", start: 585)), isTrue);
      expect(hasConflict(existing, appt(id: "2", start: 600)), isTrue);
    });

    test("موعد يبدأ لحظة انتهاء اللي قبله مش تعارض", () {
      final existing = [appt(id: "1", start: 600, duration: 30)];
      expect(hasConflict(existing, appt(id: "2", start: 630)), isFalse);
      expect(hasConflict(existing, appt(id: "2", start: 570)), isFalse);
    });

    test("طبيب مختلف في نفس الوقت مش تعارض", () {
      final existing = [appt(id: "1", doctor: "d1")];
      expect(hasConflict(existing, appt(id: "2", doctor: "d2")), isFalse);
    });

    test("يوم مختلف مش تعارض", () {
      final existing = [appt(id: "1")];
      expect(
        hasConflict(existing, appt(id: "2", date: DateTime(2027, 1, 11))),
        isFalse,
      );
    });

    test("الموعد الملغي ما بيمنعش حجز جديد", () {
      final existing = [appt(id: "1", status: AppointmentStatus.cancelled)];
      expect(hasConflict(existing, appt(id: "2")), isFalse);
    });

    test("تعديل نفس الموعد مستثنى من التعارض مع نفسه", () {
      final existing = [appt(id: "1")];
      expect(hasConflict(existing, appt(id: "1")), isFalse);
    });

    test("findConflict بيرجع الموعد المتعارض نفسه", () {
      final existing = [appt(id: "1"), appt(id: "2", start: 700)];
      expect(findConflict(existing, appt(id: "3", start: 610))?.id, "1");
      expect(findConflict(existing, appt(id: "3", start: 800)), isNull);
    });
  });

  group("ملخص اليوم والإيراد", () {
    final day = DateTime(2027, 1, 10);
    final all = [
      appt(id: "1", start: 700, price: 150, status: AppointmentStatus.waiting),
      appt(id: "2", start: 600, price: 300, status: AppointmentStatus.done),
      appt(id: "3", start: 650, price: 250, status: AppointmentStatus.done),
      appt(
          id: "4", start: 800, price: 999, status: AppointmentStatus.cancelled),
      appt(
          id: "5",
          price: 500,
          status: AppointmentStatus.done,
          date: DateTime(2027, 1, 11)),
    ];

    test("مواعيد اليوم مرتبة بالوقت", () {
      expect(appointmentsOn(all, day).map((a) => a.id), ["2", "3", "1", "4"]);
    });

    test("إيراد اليوم من المنتهي بس", () {
      expect(dayRevenue(all, day), 550);
    });

    test("الإيراد المتوقع بيستثني الملغي", () {
      expect(dayExpectedRevenue(all, day), 700);
    });

    test("العد حسب الحالة", () {
      expect(countByStatus(all, day, AppointmentStatus.done), 2);
      expect(countByStatus(all, day, AppointmentStatus.waiting), 1);
    });
  });

  group("بحث المرضى والحفظ", () {
    const patients = [
      Patient(id: "1", name: "محمود علي", phone: "01001234567"),
      Patient(id: "2", name: "سارة حسن", phone: "01119876543"),
    ];

    test("بحث بالاسم والرقم", () {
      expect(searchPatients(patients, "سارة").single.id, "2");
      expect(searchPatients(patients, "0100").single.id, "1");
      expect(searchPatients(patients, "").length, 2);
      expect(searchPatients(patients, "مش موجود"), isEmpty);
    });

    test("JSON round-trip للموعد", () {
      final a = appt(status: AppointmentStatus.inExam);
      final back = Appointment.fromJson(a.toJson());
      expect(back.id, a.id);
      expect(back.status, AppointmentStatus.inExam);
      expect(back.endMinutes, 630);
      expect(back.price, 300);
    });
  });
}
