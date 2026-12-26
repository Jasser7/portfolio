// نماذج إدارة الأسطول — مركبات وسائقون ورحلات بمنع تعارض،
// وقود واستهلاك، صيانة دورية مستحقة بالكيلومترات أو التاريخ،
// وتكلفة لكل مركبة.

enum VehicleStatus { available, onTrip, maintenance }

extension VehicleStatusLabel on VehicleStatus {
  String get label => switch (this) {
        VehicleStatus.available => "متاحة",
        VehicleStatus.onTrip => "في رحلة",
        VehicleStatus.maintenance => "صيانة",
      };
}

enum TripStatus { planned, ongoing, done, cancelled }

extension TripStatusLabel on TripStatus {
  String get label => switch (this) {
        TripStatus.planned => "مخططة",
        TripStatus.ongoing => "جارية",
        TripStatus.done => "انتهت",
        TripStatus.cancelled => "ملغية",
      };
}

class Vehicle {
  final String id;
  final String plate;
  final String name;

  /// عداد الكيلومترات الحالي.
  final int odometer;
  final VehicleStatus status;
  const Vehicle({
    required this.id,
    required this.plate,
    required this.name,
    this.odometer = 0,
    this.status = VehicleStatus.available,
  });

  Vehicle copyWith({int? odometer, VehicleStatus? status}) => Vehicle(
        id: id,
        plate: plate,
        name: name,
        odometer: odometer ?? this.odometer,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "plate": plate,
        "name": name,
        "odometer": odometer,
        "status": status.name,
      };
  factory Vehicle.fromJson(Map<String, dynamic> j) => Vehicle(
        id: j["id"] as String,
        plate: j["plate"] as String,
        name: j["name"] as String,
        odometer: (j["odometer"] as num?)?.toInt() ?? 0,
        status: VehicleStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => VehicleStatus.available,
        ),
      );
}

class Driver {
  final String id;
  final String name;
  final String phone;
  final DateTime licenseExpiry;
  const Driver({
    required this.id,
    required this.name,
    this.phone = "",
    required this.licenseExpiry,
  });

  /// الرخصة منتهية أو هتنتهي خلال [withinDays] يوم.
  bool licenseNeedsRenewal(DateTime today, {int withinDays = 30}) {
    final days =
        DateTime(licenseExpiry.year, licenseExpiry.month, licenseExpiry.day)
            .difference(DateTime(today.year, today.month, today.day))
            .inDays;
    return days <= withinDays;
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "phone": phone,
        "licenseExpiry": licenseExpiry.toIso8601String(),
      };
  factory Driver.fromJson(Map<String, dynamic> j) => Driver(
        id: j["id"] as String,
        name: j["name"] as String,
        phone: (j["phone"] as String?) ?? "",
        licenseExpiry: DateTime.parse(j["licenseExpiry"] as String),
      );
}

class Trip {
  final String id;
  final String vehicleId;
  final String driverId;
  final DateTime date;
  final int startMinutes;
  final int durationMinutes;
  final String destination;
  final int startKm;
  final int? endKm;
  final TripStatus status;
  const Trip({
    required this.id,
    required this.vehicleId,
    required this.driverId,
    required this.date,
    required this.startMinutes,
    this.durationMinutes = 180,
    this.destination = "",
    this.startKm = 0,
    this.endKm,
    this.status = TripStatus.planned,
  });

  int get endMinutes => startMinutes + durationMinutes;
  bool get isActive =>
      status == TripStatus.planned || status == TripStatus.ongoing;

  /// مسافة الرحلة بالكيلومتر (صفر لو لسه ما انتهتش).
  int get distanceKm {
    if (endKm == null) return 0;
    final d = endKm! - startKm;
    return d < 0 ? 0 : d;
  }

  Trip copyWith({TripStatus? status, int? endKm}) => Trip(
        id: id,
        vehicleId: vehicleId,
        driverId: driverId,
        date: date,
        startMinutes: startMinutes,
        durationMinutes: durationMinutes,
        destination: destination,
        startKm: startKm,
        endKm: endKm ?? this.endKm,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "vehicleId": vehicleId,
        "driverId": driverId,
        "date": date.toIso8601String(),
        "startMinutes": startMinutes,
        "durationMinutes": durationMinutes,
        "destination": destination,
        "startKm": startKm,
        "endKm": endKm,
        "status": status.name,
      };
  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
        id: j["id"] as String,
        vehicleId: j["vehicleId"] as String,
        driverId: j["driverId"] as String,
        date: DateTime.parse(j["date"] as String),
        startMinutes: (j["startMinutes"] as num).toInt(),
        durationMinutes: (j["durationMinutes"] as num?)?.toInt() ?? 180,
        destination: (j["destination"] as String?) ?? "",
        startKm: (j["startKm"] as num?)?.toInt() ?? 0,
        endKm: (j["endKm"] as num?)?.toInt(),
        status: TripStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => TripStatus.planned,
        ),
      );
}

class FuelLog {
  final String id;
  final String vehicleId;
  final DateTime date;
  final double liters;
  final double cost;

  /// قراءة العداد وقت التموين.
  final int odometer;
  const FuelLog({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.liters,
    required this.cost,
    required this.odometer,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "vehicleId": vehicleId,
        "date": date.toIso8601String(),
        "liters": liters,
        "cost": cost,
        "odometer": odometer,
      };
  factory FuelLog.fromJson(Map<String, dynamic> j) => FuelLog(
        id: j["id"] as String,
        vehicleId: j["vehicleId"] as String,
        date: DateTime.parse(j["date"] as String),
        liters: (j["liters"] as num).toDouble(),
        cost: (j["cost"] as num).toDouble(),
        odometer: (j["odometer"] as num).toInt(),
      );
}

class MaintenanceRecord {
  final String id;
  final String vehicleId;
  final String type; // تغيير زيت / فرامل / إطارات...
  final DateTime date;
  final int odometer;
  final double cost;

  /// الصيانة الجاية مستحقة عند العداد ده أو التاريخ ده (أيهما أقرب).
  final int? nextDueKm;
  final DateTime? nextDueDate;
  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.type,
    required this.date,
    required this.odometer,
    this.cost = 0,
    this.nextDueKm,
    this.nextDueDate,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "vehicleId": vehicleId,
        "type": type,
        "date": date.toIso8601String(),
        "odometer": odometer,
        "cost": cost,
        "nextDueKm": nextDueKm,
        "nextDueDate": nextDueDate?.toIso8601String(),
      };
  factory MaintenanceRecord.fromJson(Map<String, dynamic> j) =>
      MaintenanceRecord(
        id: j["id"] as String,
        vehicleId: j["vehicleId"] as String,
        type: j["type"] as String,
        date: DateTime.parse(j["date"] as String),
        odometer: (j["odometer"] as num).toInt(),
        cost: (j["cost"] as num?)?.toDouble() ?? 0,
        nextDueKm: (j["nextDueKm"] as num?)?.toInt(),
        nextDueDate: j["nextDueDate"] == null
            ? null
            : DateTime.parse(j["nextDueDate"] as String),
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool intervalsOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
    aStart < bEnd && bStart < aEnd;

enum TripConflictKind { vehicle, driver }

class TripConflict {
  final Trip trip;
  final TripConflictKind kind;
  const TripConflict(this.trip, this.kind);
  String get reason =>
      kind == TripConflictKind.vehicle ? "المركبة مشغولة" : "السائق مشغول";
}

/// تعارض رحلة: نفس المركبة أو نفس السائق في نفس اليوم ووقت متداخل.
TripConflict? findTripConflict(List<Trip> trips, Trip candidate) {
  if (!candidate.isActive) return null;
  for (final t in trips) {
    if (t.id == candidate.id || !t.isActive) continue;
    if (!sameDay(t.date, candidate.date)) continue;
    if (!intervalsOverlap(t.startMinutes, t.endMinutes, candidate.startMinutes,
        candidate.endMinutes)) {
      continue;
    }
    if (t.vehicleId == candidate.vehicleId) {
      return TripConflict(t, TripConflictKind.vehicle);
    }
    if (t.driverId == candidate.driverId) {
      return TripConflict(t, TripConflictKind.driver);
    }
  }
  return null;
}

/// استهلاك الوقود (لتر/100كم) بين أول وآخر تموين مسجلين:
/// مجموع اللترات بعد أول تموينة ÷ المسافة بين القراءتين.
/// null لو أقل من تموينتين أو المسافة صفر.
double? fuelConsumption(String vehicleId, List<FuelLog> logs) {
  final mine = logs.where((l) => l.vehicleId == vehicleId).toList()
    ..sort((a, b) => a.odometer.compareTo(b.odometer));
  if (mine.length < 2) return null;
  final distance = mine.last.odometer - mine.first.odometer;
  if (distance <= 0) return null;
  final liters = mine.skip(1).fold(0.0, (sum, l) => sum + l.liters);
  return liters / distance * 100;
}

class MaintenanceDue {
  final MaintenanceRecord record;
  final bool byKm;
  final bool byDate;
  const MaintenanceDue(this.record, {this.byKm = false, this.byDate = false});
}

/// صيانات مستحقة لمركبة: آخر سجل لكل نوع صيانة، ومستحق لو العداد
/// وصل لحد الاستحقاق أو التاريخ عدى.
List<MaintenanceDue> maintenanceDue(
  Vehicle vehicle,
  List<MaintenanceRecord> records,
  DateTime today,
) {
  final mine = records.where((r) => r.vehicleId == vehicle.id).toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  final seenTypes = <String>{};
  final result = <MaintenanceDue>[];
  for (final r in mine) {
    if (!seenTypes.add(r.type)) continue; // الأحدث لكل نوع بس
    final byKm = r.nextDueKm != null && vehicle.odometer >= r.nextDueKm!;
    final byDate = r.nextDueDate != null &&
        !DateTime(r.nextDueDate!.year, r.nextDueDate!.month, r.nextDueDate!.day)
            .isAfter(DateTime(today.year, today.month, today.day));
    if (byKm || byDate) {
      result.add(MaintenanceDue(r, byKm: byKm, byDate: byDate));
    }
  }
  return result;
}

/// كيلومترات متبقية لأقرب صيانة دورية (سالب لو مستحقة)، أو null.
int? kmUntilService(Vehicle vehicle, List<MaintenanceRecord> records) {
  final mine = records
      .where((r) => r.vehicleId == vehicle.id && r.nextDueKm != null)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  final seenTypes = <String>{};
  int? nearest;
  for (final r in mine) {
    if (!seenTypes.add(r.type)) continue;
    final left = r.nextDueKm! - vehicle.odometer;
    if (nearest == null || left < nearest) nearest = left;
  }
  return nearest;
}

/// إجمالي تكلفة مركبة: وقود + صيانة.
double vehicleTotalCost(
  String vehicleId,
  List<FuelLog> fuel,
  List<MaintenanceRecord> maintenance,
) {
  final fuelCost = fuel
      .where((l) => l.vehicleId == vehicleId)
      .fold(0.0, (sum, l) => sum + l.cost);
  final maintCost = maintenance
      .where((r) => r.vehicleId == vehicleId)
      .fold(0.0, (sum, r) => sum + r.cost);
  return fuelCost + maintCost;
}

/// إجمالي كيلومترات رحلات مركبة المنتهية.
int vehicleTripKm(String vehicleId, List<Trip> trips) => trips
    .where((t) => t.vehicleId == vehicleId && t.status == TripStatus.done)
    .fold(0, (sum, t) => sum + t.distanceKm);

/// تكلفة الكيلومتر لمركبة، أو null لو مفيش رحلات منتهية.
double? costPerKm(
  String vehicleId,
  List<Trip> trips,
  List<FuelLog> fuel,
  List<MaintenanceRecord> maintenance,
) {
  final km = vehicleTripKm(vehicleId, trips);
  if (km <= 0) return null;
  return vehicleTotalCost(vehicleId, fuel, maintenance) / km;
}

List<Vehicle> searchVehicles(List<Vehicle> vehicles, String query) {
  final q = query.trim();
  if (q.isEmpty) return vehicles;
  return vehicles
      .where((v) => v.name.contains(q) || v.plate.contains(q))
      .toList();
}
