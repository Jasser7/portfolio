import "../utils/format.dart";

/// حالة الرحلة بالنسبة للنهاردة.
enum TripStatus { upcoming, ongoing, past }

/// حالة حجز الرحلة (طيران/فندق) — منفصلة عن قرب ميعادها.
enum BookingStatus { planning, partiallyBooked, fullyBooked }

extension BookingStatusLabel on BookingStatus {
  String get label => switch (this) {
        BookingStatus.planning => "قيد التخطيط",
        BookingStatus.partiallyBooked => "حجز جزئي",
        BookingStatus.fullyBooked => "مؤكدة بالكامل",
      };
}

/// رحلة واحدة: وجهة وتواريخ وميزانية.
class Trip {
  final String id;
  final String title;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;
  final String notes;
  final BookingStatus bookingStatus;

  /// رقم لون الغلاف من لوحة ألوان التطبيق.
  final int colorIndex;

  const Trip({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    this.notes = "",
    this.bookingStatus = BookingStatus.planning,
    this.colorIndex = 0,
  });

  /// عدد أيام الرحلة (شامل يوم الوصول والمغادرة).
  int get daysCount {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(start).inDays + 1;
  }

  int get nightsCount => daysCount - 1;

  /// أيام فاضلة على بداية الرحلة (سالب لو بدأت/انتهت).
  int daysUntilStart({DateTime? from}) => daysUntil(startDate, from: from);

  TripStatus status({DateTime? from}) {
    final base = from ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (today.isBefore(start)) return TripStatus.upcoming;
    if (today.isAfter(end)) return TripStatus.past;
    return TripStatus.ongoing;
  }

  /// تاريخ يوم معين في الرحلة (0 = يوم الوصول).
  DateTime dateOfDay(int dayOffset) =>
      DateTime(startDate.year, startDate.month, startDate.day + dayOffset);

  Trip copyWith({
    String? title,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
    String? notes,
    BookingStatus? bookingStatus,
    int? colorIndex,
  }) {
    return Trip(
      id: id,
      title: title ?? this.title,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      budget: budget ?? this.budget,
      notes: notes ?? this.notes,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      colorIndex: colorIndex ?? this.colorIndex,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "title": title,
        "destination": destination,
        "startDate": startDate.toIso8601String(),
        "endDate": endDate.toIso8601String(),
        "budget": budget,
        "notes": notes,
        "bookingStatus": bookingStatus.name,
        "colorIndex": colorIndex,
      };

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json["id"] as String,
      title: json["title"] as String,
      destination: json["destination"] as String,
      startDate: DateTime.parse(json["startDate"] as String),
      endDate: DateTime.parse(json["endDate"] as String),
      budget: (json["budget"] as num).toDouble(),
      notes: (json["notes"] as String?) ?? "",
      bookingStatus: BookingStatus.values.firstWhere(
        (s) => s.name == json["bookingStatus"],
        orElse: () => BookingStatus.planning,
      ),
      colorIndex: (json["colorIndex"] as num?)?.toInt() ?? 0,
    );
  }
}

/// المتبقي من ميزانية رحلة بعد المصروفات.
double budgetRemaining(double budget, double spent) => budget - spent;

/// نسبة صرف الميزانية (0 لـ 1+).
double budgetUsageRatio(double budget, double spent) =>
    budget <= 0 ? 0 : spent / budget;
