import "package:fleet_manager/models/models.dart";
import "package:flutter_test/flutter_test.dart";

final today = DateTime(2027, 6, 10);

Trip trip({
  String id = "t",
  String vehicle = "v1",
  String driver = "d1",
  int start = 540,
  int duration = 180,
  DateTime? date,
  int startKm = 84000,
  int? endKm,
  TripStatus status = TripStatus.planned,
}) =>
    Trip(
      id: id,
      vehicleId: vehicle,
      driverId: driver,
      date: date ?? today,
      startMinutes: start,
      durationMinutes: duration,
      startKm: startKm,
      endKm: endKm,
      status: status,
    );

void main() {
  group("منع تعارض الرحلات", () {
    final existing = [trip(id: "1")];

    test("نفس المركبة في وقت متداخل تعارض مركبة", () {
      final c =
          findTripConflict(existing, trip(id: "2", driver: "d2", start: 600));
      expect(c?.kind, TripConflictKind.vehicle);
    });

    test("نفس السائق على مركبة تانية تعارض سائق", () {
      final c =
          findTripConflict(existing, trip(id: "2", vehicle: "v2", start: 600));
      expect(c?.kind, TripConflictKind.driver);
    });

    test("رحلة تبدأ لحظة انتهاء اللي قبلها مش تعارض", () {
      expect(findTripConflict(existing, trip(id: "2", start: 720)), isNull);
    });

    test("يوم مختلف أو رحلة ملغية مش تعارض", () {
      expect(
        findTripConflict(existing, trip(id: "2", date: DateTime(2027, 6, 11))),
        isNull,
      );
      final cancelled = [trip(id: "1", status: TripStatus.cancelled)];
      expect(findTripConflict(cancelled, trip(id: "2")), isNull);
      final done = [trip(id: "1", status: TripStatus.done, endKm: 84200)];
      expect(findTripConflict(done, trip(id: "2")), isNull);
    });
  });

  group("استهلاك الوقود", () {
    FuelLog log(int odo, double liters) => FuelLog(
          id: "f$odo",
          vehicleId: "v1",
          date: today,
          liters: liters,
          cost: liters * 35,
          odometer: odo,
        );

    test("لتر/100كم بين أول وآخر تموين", () {
      // 700 كم، واللترات بعد أول تموينة 38+20=58
      final logs = [log(83800, 40), log(84300, 38), log(84500, 20)];
      expect(fuelConsumption("v1", logs), closeTo(58 / 700 * 100, 0.001));
    });

    test("تموينة واحدة أو مركبة تانية بيرجع null", () {
      expect(fuelConsumption("v1", [log(83800, 40)]), isNull);
      expect(fuelConsumption("vX", [log(1, 10), log(2, 10)]), isNull);
      expect(fuelConsumption("v1", [log(100, 10), log(100, 10)]), isNull);
    });
  });

  group("الصيانة الدورية المستحقة", () {
    const vehicle =
        Vehicle(id: "v1", plate: "123", name: "صني", odometer: 84500);

    MaintenanceRecord rec({
      String type = "تغيير زيت",
      int? nextKm,
      DateTime? nextDate,
      DateTime? date,
      double cost = 1800,
    }) =>
        MaintenanceRecord(
          id: "$type-$nextKm",
          vehicleId: "v1",
          type: type,
          date: date ?? DateTime(2027, 4, 1),
          odometer: 79000,
          cost: cost,
          nextDueKm: nextKm,
          nextDueDate: nextDate,
        );

    test("مستحقة بالكيلومترات لما العداد يوصل للحد", () {
      final due = maintenanceDue(vehicle, [rec(nextKm: 84000)], today);
      expect(due.single.byKm, isTrue);
      expect(due.single.byDate, isFalse);
      expect(kmUntilService(vehicle, [rec(nextKm: 84000)]), -500);
    });

    test("مستحقة بالتاريخ لما المعاد يعدي", () {
      final due =
          maintenanceDue(vehicle, [rec(nextDate: DateTime(2027, 6, 1))], today);
      expect(due.single.byDate, isTrue);
    });

    test("مش مستحقة لو لسه بدري، والأحدث لكل نوع بس بيتحسب", () {
      final records = [
        rec(nextKm: 80000, date: DateTime(2027, 1, 1)), // قديم ومستحق
        rec(nextKm: 90000, date: DateTime(2027, 5, 1)), // الأحدث
      ];
      expect(maintenanceDue(vehicle, records, today), isEmpty);
      expect(kmUntilService(vehicle, records), 5500);
    });

    test("أنواع صيانة مختلفة بتتحسب كل واحدة لوحدها", () {
      final records = [
        rec(type: "تغيير زيت", nextKm: 84000),
        rec(type: "فرامل", nextDate: DateTime(2027, 6, 20)),
      ];
      final due = maintenanceDue(vehicle, records, today);
      expect(due.single.record.type, "تغيير زيت");
    });
  });

  group("التكلفة والرخص والبحث", () {
    test("تكلفة المركبة وتكلفة الكيلومتر", () {
      final trips = [
        trip(id: "1", startKm: 84000, endKm: 84500, status: TripStatus.done),
        trip(id: "2", startKm: 84500, status: TripStatus.ongoing),
      ];
      final fuel = [
        FuelLog(
            id: "f",
            vehicleId: "v1",
            date: today,
            liters: 40,
            cost: 1400,
            odometer: 84500),
      ];
      final maint = [
        MaintenanceRecord(
            id: "m",
            vehicleId: "v1",
            type: "زيت",
            date: today,
            odometer: 84000,
            cost: 600),
      ];
      expect(vehicleTripKm("v1", trips), 500);
      expect(vehicleTotalCost("v1", fuel, maint), 2000);
      expect(costPerKm("v1", trips, fuel, maint), 4);
      expect(costPerKm("vX", trips, fuel, maint), isNull);
    });

    test("مسافة الرحلة مش بالسالب", () {
      expect(trip(startKm: 100, endKm: 90).distanceKm, 0);
      expect(trip(startKm: 100).distanceKm, 0);
    });

    test("تنبيه تجديد الرخصة", () {
      final soon = Driver(
          id: "d1",
          name: "حسن",
          licenseExpiry: today.add(const Duration(days: 18)));
      final fine = Driver(
          id: "d2",
          name: "طارق",
          licenseExpiry: today.add(const Duration(days: 400)));
      final expired = Driver(
          id: "d3",
          name: "سامي",
          licenseExpiry: today.subtract(const Duration(days: 1)));
      expect(soon.licenseNeedsRenewal(today), isTrue);
      expect(fine.licenseNeedsRenewal(today), isFalse);
      expect(expired.licenseNeedsRenewal(today), isTrue);
    });

    test("بحث المركبات وJSON round-trip", () {
      const vehicles = [
        Vehicle(id: "v1", plate: "أ ب ج 1234", name: "نيسان صني"),
        Vehicle(id: "v2", plate: "س ص ع 5678", name: "هيونداي إلنترا"),
      ];
      expect(searchVehicles(vehicles, "1234").single.id, "v1");
      expect(searchVehicles(vehicles, "إلنترا").single.id, "v2");
      expect(searchVehicles(vehicles, "").length, 2);
      final t = trip(endKm: 84200, status: TripStatus.done);
      final back = Trip.fromJson(t.toJson());
      expect(back.distanceKm, 200);
      expect(back.status, TripStatus.done);
    });
  });
}
