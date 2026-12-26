import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة الأسطول: مركبات وسائقون ورحلات ووقود وصيانة، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "fleet_manager_v1";

  List<Vehicle> vehicles = [];
  List<Driver> drivers = [];
  List<Trip> trips = [];
  List<FuelLog> fuelLogs = [];
  List<MaintenanceRecord> maintenance = [];
  bool loaded = false;

  Vehicle? vehicleById(String id) {
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  Driver? driverById(String id) {
    for (final d in drivers) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _seed();
      await _persist();
    } else {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      vehicles = _list(j["vehicles"], Vehicle.fromJson);
      drivers = _list(j["drivers"], Driver.fromJson);
      trips = _list(j["trips"], Trip.fromJson);
      fuelLogs = _list(j["fuelLogs"], FuelLog.fromJson);
      maintenance = _list(j["maintenance"], MaintenanceRecord.fromJson);
    }
    loaded = true;
    notifyListeners();
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        "vehicles": vehicles.map((e) => e.toJson()).toList(),
        "drivers": drivers.map((e) => e.toJson()).toList(),
        "trips": trips.map((e) => e.toJson()).toList(),
        "fuelLogs": fuelLogs.map((e) => e.toJson()).toList(),
        "maintenance": maintenance.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addVehicle(Vehicle v) {
    vehicles = [...vehicles, v];
    _changed();
  }

  void setVehicleStatus(String id, VehicleStatus status) {
    vehicles = [
      for (final v in vehicles)
        if (v.id == id) v.copyWith(status: status) else v,
    ];
    _changed();
  }

  void addDriver(Driver d) {
    drivers = [...drivers, d];
    _changed();
  }

  /// إضافة رحلة — بيرجع التعارض لو المركبة أو السائق مشغولين.
  TripConflict? addTrip(Trip t) {
    final conflict = findTripConflict(trips, t);
    if (conflict != null) return conflict;
    trips = [...trips, t];
    _changed();
    return null;
  }

  void setTripStatus(String id, TripStatus status) {
    trips = [
      for (final t in trips)
        if (t.id == id) t.copyWith(status: status) else t,
    ];
    _changed();
  }

  /// إنهاء رحلة بقراءة عداد — بيحدّث عداد المركبة.
  /// بيرجع رسالة خطأ لو القراءة أقل من بداية الرحلة أو عداد المركبة.
  String? finishTrip(String id, int endKm) {
    final trip = trips.where((t) => t.id == id).firstOrNull;
    if (trip == null) return "الرحلة مش موجودة";
    if (endKm < trip.startKm) {
      return "قراءة النهاية أقل من قراءة بداية الرحلة";
    }
    final vehicle = vehicleById(trip.vehicleId);
    if (vehicle != null && endKm < vehicle.odometer) {
      return "قراءة النهاية أقل من عداد المركبة الحالي";
    }
    trips = [
      for (final t in trips)
        if (t.id == id)
          t.copyWith(status: TripStatus.done, endKm: endKm)
        else
          t,
    ];
    if (vehicle != null) {
      vehicles = [
        for (final v in vehicles)
          if (v.id == vehicle.id)
            v.copyWith(odometer: endKm, status: VehicleStatus.available)
          else
            v,
      ];
    }
    _changed();
    return null;
  }

  void deleteTrip(String id) {
    trips = trips.where((t) => t.id != id).toList();
    _changed();
  }

  /// تسجيل تموين — بيحدّث عداد المركبة لو القراءة أحدث.
  void addFuelLog(FuelLog log) {
    fuelLogs = [...fuelLogs, log];
    vehicles = [
      for (final v in vehicles)
        if (v.id == log.vehicleId && log.odometer > v.odometer)
          v.copyWith(odometer: log.odometer)
        else
          v,
    ];
    _changed();
  }

  void addMaintenance(MaintenanceRecord r) {
    maintenance = [...maintenance, r];
    _changed();
  }

  void deleteMaintenance(String id) {
    maintenance = maintenance.where((r) => r.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    vehicles = const [
      Vehicle(
          id: "v1",
          plate: "أ ب ج 1234 (مثال)",
          name: "نيسان صني (مثال)",
          odometer: 84500),
      Vehicle(
          id: "v2",
          plate: "س ص ع 5678 (مثال)",
          name: "هيونداي إلنترا (مثال)",
          odometer: 62100,
          status: VehicleStatus.onTrip),
      Vehicle(
          id: "v3",
          plate: "م ن هـ 9012 (مثال)",
          name: "تويوتا هايس (مثال)",
          odometer: 132400,
          status: VehicleStatus.maintenance),
    ];
    drivers = [
      Driver(
          id: "d1",
          name: "حسن محمود (مثال)",
          phone: "01000000001",
          licenseExpiry: today.add(const Duration(days: 400))),
      Driver(
          id: "d2",
          name: "طارق سمير (مثال)",
          phone: "01000000002",
          licenseExpiry: today.add(const Duration(days: 18))),
    ];
    trips = [
      Trip(
        id: "t1",
        vehicleId: "v1",
        driverId: "d1",
        date: today.subtract(const Duration(days: 1)),
        startMinutes: 9 * 60,
        destination: "العاصمة الإدارية (مثال)",
        startKm: 84280,
        endKm: 84410,
        status: TripStatus.done,
      ),
      Trip(
        id: "t2",
        vehicleId: "v2",
        driverId: "d2",
        date: today,
        startMinutes: 8 * 60,
        destination: "الإسكندرية (مثال)",
        startKm: 62100,
        status: TripStatus.ongoing,
      ),
      Trip(
        id: "t3",
        vehicleId: "v1",
        driverId: "d1",
        date: today.add(const Duration(days: 1)),
        startMinutes: 10 * 60,
        destination: "المنصورة (مثال)",
        startKm: 84500,
      ),
    ];
    fuelLogs = [
      FuelLog(
          id: "f1",
          vehicleId: "v1",
          date: today.subtract(const Duration(days: 12)),
          liters: 40,
          cost: 1400,
          odometer: 83800),
      FuelLog(
          id: "f2",
          vehicleId: "v1",
          date: today.subtract(const Duration(days: 5)),
          liters: 38,
          cost: 1330,
          odometer: 84300),
      FuelLog(
          id: "f3",
          vehicleId: "v1",
          date: today.subtract(const Duration(days: 1)),
          liters: 20,
          cost: 700,
          odometer: 84500),
      FuelLog(
          id: "f4",
          vehicleId: "v2",
          date: today.subtract(const Duration(days: 3)),
          liters: 45,
          cost: 1575,
          odometer: 62100),
    ];
    maintenance = [
      // تغيير الزيت مستحق بالكيلومترات (العداد عدى 84000).
      MaintenanceRecord(
        id: "m1",
        vehicleId: "v1",
        type: "تغيير زيت",
        date: today.subtract(const Duration(days: 60)),
        odometer: 79000,
        cost: 1800,
        nextDueKm: 84000,
        nextDueDate: today.add(const Duration(days: 30)),
      ),
      MaintenanceRecord(
        id: "m2",
        vehicleId: "v2",
        type: "تغيير زيت",
        date: today.subtract(const Duration(days: 20)),
        odometer: 60000,
        cost: 1700,
        nextDueKm: 65000,
        nextDueDate: today.add(const Duration(days: 70)),
      ),
      MaintenanceRecord(
        id: "m3",
        vehicleId: "v3",
        type: "فرامل",
        date: today.subtract(const Duration(days: 200)),
        odometer: 128000,
        cost: 4500,
        nextDueDate: today.subtract(const Duration(days: 5)),
      ),
    ];
  }
}
