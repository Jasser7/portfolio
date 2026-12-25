// نماذج حجوزات الخدمات: خدمات وموظفين وحجوزات بمدة وعربون،
// ومنع تعارض لنفس الموظف.

enum BookingStatus { pending, confirmed, completed, cancelled }

extension BookingStatusLabel on BookingStatus {
  String get label => switch (this) {
        BookingStatus.pending => "قيد التأكيد",
        BookingStatus.confirmed => "مؤكد",
        BookingStatus.completed => "اكتمل",
        BookingStatus.cancelled => "ملغي",
      };
}

class BookingService {
  final String id;
  final String name;
  final double price;
  final int durationMinutes;
  const BookingService({
    required this.id,
    required this.name,
    required this.price,
    this.durationMinutes = 60,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "price": price,
        "durationMinutes": durationMinutes,
      };
  factory BookingService.fromJson(Map<String, dynamic> j) => BookingService(
        id: j["id"] as String,
        name: j["name"] as String,
        price: (j["price"] as num).toDouble(),
        durationMinutes: (j["durationMinutes"] as num?)?.toInt() ?? 60,
      );
}

class Employee {
  final String id;
  final String name;
  final String role;
  const Employee({required this.id, required this.name, this.role = ""});

  Map<String, dynamic> toJson() => {"id": id, "name": name, "role": role};
  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
        id: j["id"] as String,
        name: j["name"] as String,
        role: (j["role"] as String?) ?? "",
      );
}

class Booking {
  final String id;
  final String customerName;
  final String phone;
  final String serviceId;
  final String employeeId;
  final DateTime date;

  /// بداية الحجز بالدقائق من منتصف الليل.
  final int startMinutes;
  final int durationMinutes;

  /// سعر الخدمة وقت الحجز.
  final double price;

  /// العربون المدفوع مقدمًا.
  final double deposit;
  final BookingStatus status;

  const Booking({
    required this.id,
    required this.customerName,
    this.phone = "",
    required this.serviceId,
    required this.employeeId,
    required this.date,
    required this.startMinutes,
    required this.durationMinutes,
    required this.price,
    this.deposit = 0,
    this.status = BookingStatus.confirmed,
  });

  int get endMinutes => startMinutes + durationMinutes;

  /// المتبقي على العميل بعد العربون (ما ينزلش عن صفر).
  double get remaining {
    final r = price - deposit;
    return r < 0 ? 0 : r;
  }

  bool get isActive => status != BookingStatus.cancelled;

  Booking copyWith({BookingStatus? status, double? deposit}) {
    return Booking(
      id: id,
      customerName: customerName,
      phone: phone,
      serviceId: serviceId,
      employeeId: employeeId,
      date: date,
      startMinutes: startMinutes,
      durationMinutes: durationMinutes,
      price: price,
      deposit: deposit ?? this.deposit,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "customerName": customerName,
        "phone": phone,
        "serviceId": serviceId,
        "employeeId": employeeId,
        "date": date.toIso8601String(),
        "startMinutes": startMinutes,
        "durationMinutes": durationMinutes,
        "price": price,
        "deposit": deposit,
        "status": status.name,
      };

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: j["id"] as String,
        customerName: j["customerName"] as String,
        phone: (j["phone"] as String?) ?? "",
        serviceId: j["serviceId"] as String,
        employeeId: j["employeeId"] as String,
        date: DateTime.parse(j["date"] as String),
        startMinutes: (j["startMinutes"] as num).toInt(),
        durationMinutes: (j["durationMinutes"] as num).toInt(),
        price: (j["price"] as num).toDouble(),
        deposit: (j["deposit"] as num?)?.toDouble() ?? 0,
        status: BookingStatus.values.firstWhere((s) => s.name == j["status"],
            orElse: () => BookingStatus.confirmed),
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool intervalsOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
    aStart < bEnd && bStart < aEnd;

/// أول حجز متعارض مع [candidate] لنفس الموظف في نفس اليوم، أو null.
/// الملغي ما بيتحسبش، وحجز يبدأ لحظة انتهاء اللي قبله مش تعارض.
Booking? findConflict(List<Booking> bookings, Booking candidate,
    {String? excludeId}) {
  for (final b in bookings) {
    if (b.id == (excludeId ?? candidate.id)) continue;
    if (!b.isActive || !candidate.isActive) continue;
    if (b.employeeId != candidate.employeeId) continue;
    if (!sameDay(b.date, candidate.date)) continue;
    if (intervalsOverlap(b.startMinutes, b.endMinutes, candidate.startMinutes,
        candidate.endMinutes)) {
      return b;
    }
  }
  return null;
}

bool hasConflict(List<Booking> bookings, Booking candidate,
        {String? excludeId}) =>
    findConflict(bookings, candidate, excludeId: excludeId) != null;

List<Booking> bookingsOn(List<Booking> all, DateTime day) {
  final list = all.where((b) => sameDay(b.date, day)).toList()
    ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  return list;
}

/// إيراد اليوم المحقق: الحجوزات المكتملة بسعرها الكامل.
double dayRevenue(List<Booking> all, DateTime day) => all
    .where((b) => sameDay(b.date, day) && b.status == BookingStatus.completed)
    .fold(0.0, (sum, b) => sum + b.price);

/// عربون محصّل في حجوزات اليوم غير الملغية.
double dayDeposits(List<Booking> all, DateTime day) => all
    .where((b) => sameDay(b.date, day) && b.isActive)
    .fold(0.0, (sum, b) => sum + b.deposit);

/// متبقي مستحق من حجوزات اليوم غير الملغية وغير المكتملة.
double dayRemainingDue(List<Booking> all, DateTime day) => all
    .where((b) =>
        sameDay(b.date, day) &&
        (b.status == BookingStatus.pending ||
            b.status == BookingStatus.confirmed))
    .fold(0.0, (sum, b) => sum + b.remaining);

int countByStatus(List<Booking> all, DateTime day, BookingStatus s) =>
    all.where((b) => sameDay(b.date, day) && b.status == s).length;

/// دقائق شغل موظف في يوم (حجوزات غير ملغية).
int employeeBookedMinutes(
        List<Booking> all, String employeeId, DateTime day) =>
    all
        .where((b) =>
            b.employeeId == employeeId && sameDay(b.date, day) && b.isActive)
        .fold(0, (sum, b) => sum + b.durationMinutes);
