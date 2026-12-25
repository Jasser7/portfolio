// نماذج إدارة العيادة — نموذج محلي للتجربة والتنظيم،
// مش نظام طبي معتمد ولا بديل عن أنظمة المستشفيات والعيادات الرسمية.

enum AppointmentStatus { waiting, inExam, done, cancelled }

extension AppointmentStatusLabel on AppointmentStatus {
  String get label => switch (this) {
        AppointmentStatus.waiting => "في الانتظار",
        AppointmentStatus.inExam => "في الكشف",
        AppointmentStatus.done => "انتهى",
        AppointmentStatus.cancelled => "ملغي",
      };
}

class Doctor {
  final String id;
  final String name;
  final String specialty;
  const Doctor({required this.id, required this.name, this.specialty = ""});

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "specialty": specialty};
  factory Doctor.fromJson(Map<String, dynamic> j) => Doctor(
        id: j["id"] as String,
        name: j["name"] as String,
        specialty: (j["specialty"] as String?) ?? "",
      );
}

class Patient {
  final String id;
  final String name;
  final String phone;
  final int age;
  const Patient(
      {required this.id, required this.name, this.phone = "", this.age = 0});

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "phone": phone, "age": age};
  factory Patient.fromJson(Map<String, dynamic> j) => Patient(
        id: j["id"] as String,
        name: j["name"] as String,
        phone: (j["phone"] as String?) ?? "",
        age: (j["age"] as num?)?.toInt() ?? 0,
      );
}

class ClinicService {
  final String id;
  final String name;
  final double price;
  final int durationMinutes;
  const ClinicService({
    required this.id,
    required this.name,
    required this.price,
    this.durationMinutes = 30,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "price": price,
        "durationMinutes": durationMinutes,
      };
  factory ClinicService.fromJson(Map<String, dynamic> j) => ClinicService(
        id: j["id"] as String,
        name: j["name"] as String,
        price: (j["price"] as num).toDouble(),
        durationMinutes: (j["durationMinutes"] as num?)?.toInt() ?? 30,
      );
}

class Appointment {
  final String id;
  final String patientId;
  final String doctorId;
  final String serviceId;
  final DateTime date;

  /// بداية الموعد بالدقائق من منتصف الليل (600 = 10:00 ص).
  final int startMinutes;
  final int durationMinutes;

  /// سعر الخدمة وقت الحجز (بيتثبت حتى لو سعر الخدمة اتغير بعدين).
  final double price;
  final AppointmentStatus status;
  final String notes;

  const Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.serviceId,
    required this.date,
    required this.startMinutes,
    required this.durationMinutes,
    required this.price,
    this.status = AppointmentStatus.waiting,
    this.notes = "",
  });

  int get endMinutes => startMinutes + durationMinutes;

  bool get isActive => status != AppointmentStatus.cancelled;

  Appointment copyWith({AppointmentStatus? status, int? startMinutes}) {
    return Appointment(
      id: id,
      patientId: patientId,
      doctorId: doctorId,
      serviceId: serviceId,
      date: date,
      startMinutes: startMinutes ?? this.startMinutes,
      durationMinutes: durationMinutes,
      price: price,
      status: status ?? this.status,
      notes: notes,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "patientId": patientId,
        "doctorId": doctorId,
        "serviceId": serviceId,
        "date": date.toIso8601String(),
        "startMinutes": startMinutes,
        "durationMinutes": durationMinutes,
        "price": price,
        "status": status.name,
        "notes": notes,
      };

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
        id: j["id"] as String,
        patientId: j["patientId"] as String,
        doctorId: j["doctorId"] as String,
        serviceId: j["serviceId"] as String,
        date: DateTime.parse(j["date"] as String),
        startMinutes: (j["startMinutes"] as num).toInt(),
        durationMinutes: (j["durationMinutes"] as num).toInt(),
        price: (j["price"] as num).toDouble(),
        status: AppointmentStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => AppointmentStatus.waiting,
        ),
        notes: (j["notes"] as String?) ?? "",
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// تداخل فترتين [start, end) — الموعد اللي بيبدأ لحظة انتهاء اللي قبله
/// مش تعارض.
bool intervalsOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
    aStart < bEnd && bStart < aEnd;

/// أول موعد متعارض مع [candidate] لنفس الطبيب في نفس اليوم، أو null.
/// المواعيد الملغية ما بتتحسبش، وتعديل نفس الموعد مستثنى بـ excludeId.
Appointment? findConflict(
  List<Appointment> appointments,
  Appointment candidate, {
  String? excludeId,
}) {
  for (final a in appointments) {
    if (a.id == (excludeId ?? candidate.id)) continue;
    if (!a.isActive || !candidate.isActive) continue;
    if (a.doctorId != candidate.doctorId) continue;
    if (!sameDay(a.date, candidate.date)) continue;
    if (intervalsOverlap(a.startMinutes, a.endMinutes, candidate.startMinutes,
        candidate.endMinutes)) {
      return a;
    }
  }
  return null;
}

bool hasConflict(List<Appointment> appointments, Appointment candidate,
        {String? excludeId}) =>
    findConflict(appointments, candidate, excludeId: excludeId) != null;

/// مواعيد يوم معين مرتبة بالوقت.
List<Appointment> appointmentsOn(List<Appointment> all, DateTime day) {
  final list = all.where((a) => sameDay(a.date, day)).toList()
    ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  return list;
}

/// إيراد اليوم: المواعيد المنتهية بس (اللي اتكشف عليها فعلًا).
double dayRevenue(List<Appointment> all, DateTime day) => all
    .where((a) => sameDay(a.date, day) && a.status == AppointmentStatus.done)
    .fold(0.0, (sum, a) => sum + a.price);

/// إيراد متوقع لليوم: كل المواعيد غير الملغية.
double dayExpectedRevenue(List<Appointment> all, DateTime day) => all
    .where((a) => sameDay(a.date, day) && a.isActive)
    .fold(0.0, (sum, a) => sum + a.price);

int countByStatus(List<Appointment> all, DateTime day, AppointmentStatus s) =>
    all.where((a) => sameDay(a.date, day) && a.status == s).length;

/// بحث بالاسم أو رقم الموبايل (من غير حساسية لمسافات زايدة).
List<Patient> searchPatients(List<Patient> patients, String query) {
  final q = query.trim();
  if (q.isEmpty) return patients;
  return patients
      .where((p) => p.name.contains(q) || p.phone.contains(q))
      .toList();
}
