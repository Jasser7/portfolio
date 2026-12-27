// نماذج مكتب المحاماة — قضايا وعملاء، جلسات ومواعيد نهائية،
// أتعاب ودفعات ومتأخرات، ومنع تعارض جلسات لنفس المحامي.

enum CaseStatus { open, inCourt, appeal, closed }

extension CaseStatusLabel on CaseStatus {
  String get label => switch (this) {
        CaseStatus.open => "مفتوحة",
        CaseStatus.inCourt => "متداولة",
        CaseStatus.appeal => "استئناف",
        CaseStatus.closed => "مقفولة",
      };
}

enum HearingStatus { scheduled, held, postponed, cancelled }

extension HearingStatusLabel on HearingStatus {
  String get label => switch (this) {
        HearingStatus.scheduled => "مجدولة",
        HearingStatus.held => "انعقدت",
        HearingStatus.postponed => "اتأجلت",
        HearingStatus.cancelled => "ملغية",
      };
}

/// درجة قرب الموعد النهائي أو الجلسة.
enum Urgency { overdue, today, soon, later }

extension UrgencyLabel on Urgency {
  String get label => switch (this) {
        Urgency.overdue => "فات معادها",
        Urgency.today => "النهاردة",
        Urgency.soon => "قريبة",
        Urgency.later => "لسه بدري",
      };
}

class Client {
  final String id;
  final String name;
  final String phone;
  const Client({required this.id, required this.name, this.phone = ""});

  Map<String, dynamic> toJson() => {"id": id, "name": name, "phone": phone};
  factory Client.fromJson(Map<String, dynamic> j) => Client(
        id: j["id"] as String,
        name: j["name"] as String,
        phone: (j["phone"] as String?) ?? "",
      );
}

class LegalCase {
  final String id;
  final String clientId;
  final String title;
  final String caseNumber;
  final String court;
  final String lawyer;
  final CaseStatus status;

  /// إجمالي الأتعاب المتفق عليها.
  final double fee;

  /// آخر معاد لسداد الأتعاب (بعده الباقي يبقى متأخرات).
  final DateTime feeDueDate;

  const LegalCase({
    required this.id,
    required this.clientId,
    required this.title,
    this.caseNumber = "",
    this.court = "",
    this.lawyer = "",
    this.status = CaseStatus.open,
    required this.fee,
    required this.feeDueDate,
  });

  bool get isActive => status != CaseStatus.closed;

  LegalCase copyWith({CaseStatus? status}) => LegalCase(
        id: id,
        clientId: clientId,
        title: title,
        caseNumber: caseNumber,
        court: court,
        lawyer: lawyer,
        status: status ?? this.status,
        fee: fee,
        feeDueDate: feeDueDate,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "clientId": clientId,
        "title": title,
        "caseNumber": caseNumber,
        "court": court,
        "lawyer": lawyer,
        "status": status.name,
        "fee": fee,
        "feeDueDate": feeDueDate.toIso8601String(),
      };
  factory LegalCase.fromJson(Map<String, dynamic> j) => LegalCase(
        id: j["id"] as String,
        clientId: j["clientId"] as String,
        title: j["title"] as String,
        caseNumber: (j["caseNumber"] as String?) ?? "",
        court: (j["court"] as String?) ?? "",
        lawyer: (j["lawyer"] as String?) ?? "",
        status: CaseStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => CaseStatus.open,
        ),
        fee: (j["fee"] as num).toDouble(),
        feeDueDate: DateTime.parse(j["feeDueDate"] as String),
      );
}

class Hearing {
  final String id;
  final String caseId;
  final DateTime date;

  /// بداية الجلسة بالدقائق من منتصف الليل.
  final int startMinutes;
  final int durationMinutes;
  final String location;
  final HearingStatus status;
  const Hearing({
    required this.id,
    required this.caseId,
    required this.date,
    required this.startMinutes,
    this.durationMinutes = 60,
    this.location = "",
    this.status = HearingStatus.scheduled,
  });

  int get endMinutes => startMinutes + durationMinutes;
  bool get isActive => status == HearingStatus.scheduled;

  Hearing copyWith({HearingStatus? status}) => Hearing(
        id: id,
        caseId: caseId,
        date: date,
        startMinutes: startMinutes,
        durationMinutes: durationMinutes,
        location: location,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "caseId": caseId,
        "date": date.toIso8601String(),
        "startMinutes": startMinutes,
        "durationMinutes": durationMinutes,
        "location": location,
        "status": status.name,
      };
  factory Hearing.fromJson(Map<String, dynamic> j) => Hearing(
        id: j["id"] as String,
        caseId: j["caseId"] as String,
        date: DateTime.parse(j["date"] as String),
        startMinutes: (j["startMinutes"] as num).toInt(),
        durationMinutes: (j["durationMinutes"] as num?)?.toInt() ?? 60,
        location: (j["location"] as String?) ?? "",
        status: HearingStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => HearingStatus.scheduled,
        ),
      );
}

class FeePayment {
  final String id;
  final String caseId;
  final double amount;
  final DateTime date;
  final String note;
  const FeePayment({
    required this.id,
    required this.caseId,
    required this.amount,
    required this.date,
    this.note = "",
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "caseId": caseId,
        "amount": amount,
        "date": date.toIso8601String(),
        "note": note,
      };
  factory FeePayment.fromJson(Map<String, dynamic> j) => FeePayment(
        id: j["id"] as String,
        caseId: j["caseId"] as String,
        amount: (j["amount"] as num).toDouble(),
        date: DateTime.parse(j["date"] as String),
        note: (j["note"] as String?) ?? "",
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// أيام متبقية لحد [date] من [today] (سالب لو فات).
int daysUntil(DateTime date, DateTime today) =>
    dayOnly(date).difference(dayOnly(today)).inDays;

/// تصنيف قرب موعد: فات / النهاردة / خلال [soonDays] أيام / بعد كده.
Urgency urgencyOf(DateTime date, DateTime today, {int soonDays = 3}) {
  final d = daysUntil(date, today);
  if (d < 0) return Urgency.overdue;
  if (d == 0) return Urgency.today;
  if (d <= soonDays) return Urgency.soon;
  return Urgency.later;
}

bool intervalsOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
    aStart < bEnd && bStart < aEnd;

/// جلسة متعارضة مع [candidate]: نفس المحامي (من قضيتها) في نفس اليوم
/// ووقت متداخل. الجلسات الملغية/المنعقدة ما بتتحسبش.
Hearing? findHearingConflict(
  List<Hearing> hearings,
  List<LegalCase> cases,
  Hearing candidate,
) {
  String lawyerOf(String caseId) =>
      cases.where((c) => c.id == caseId).firstOrNull?.lawyer ?? "";
  final lawyer = lawyerOf(candidate.caseId);
  if (lawyer.isEmpty || !candidate.isActive) return null;
  for (final h in hearings) {
    if (h.id == candidate.id || !h.isActive) continue;
    if (lawyerOf(h.caseId) != lawyer) continue;
    if (!sameDay(h.date, candidate.date)) continue;
    if (intervalsOverlap(h.startMinutes, h.endMinutes, candidate.startMinutes,
        candidate.endMinutes)) {
      return h;
    }
  }
  return null;
}

/// المدفوع من أتعاب قضية.
double casePaid(String caseId, List<FeePayment> payments) => payments
    .where((p) => p.caseId == caseId)
    .fold(0.0, (sum, p) => sum + p.amount);

/// الباقي من الأتعاب (مش بيقل عن صفر).
double caseBalance(LegalCase c, List<FeePayment> payments) {
  final rest = c.fee - casePaid(c.id, payments);
  return rest < 0 ? 0 : rest;
}

/// متأخرات قضية: الباقي لو معاد السداد فات، وصفر غير كده.
double caseOverdue(LegalCase c, List<FeePayment> payments, DateTime today) =>
    daysUntil(c.feeDueDate, today) < 0 ? caseBalance(c, payments) : 0;

double totalFees(List<LegalCase> cases) =>
    cases.fold(0.0, (sum, c) => sum + c.fee);

double totalCollected(List<FeePayment> payments) =>
    payments.fold(0.0, (sum, p) => sum + p.amount);

double totalOverdue(
        List<LegalCase> cases, List<FeePayment> payments, DateTime today) =>
    cases.fold(0.0, (sum, c) => sum + caseOverdue(c, payments, today));

/// جلسات مجدولة من النهاردة وطالع، مرتبة بالتاريخ والوقت.
List<Hearing> upcomingHearings(List<Hearing> hearings, DateTime today) {
  final list = hearings
      .where((h) => h.isActive && daysUntil(h.date, today) >= 0)
      .toList()
    ..sort((a, b) {
      final byDate = dayOnly(a.date).compareTo(dayOnly(b.date));
      return byDate != 0 ? byDate : a.startMinutes.compareTo(b.startMinutes);
    });
  return list;
}

/// جلسات قريبة محتاجة تنبيه: النهاردة أو خلال [withinDays] أيام.
List<Hearing> hearingsNeedingAttention(
  List<Hearing> hearings,
  DateTime today, {
  int withinDays = 3,
}) =>
    upcomingHearings(hearings, today)
        .where((h) => daysUntil(h.date, today) <= withinDays)
        .toList();

/// أقرب جلسة مجدولة لقضية، أو null.
Hearing? nextHearingOf(String caseId, List<Hearing> hearings, DateTime today) {
  final list = upcomingHearings(hearings, today)
      .where((h) => h.caseId == caseId)
      .toList();
  return list.isEmpty ? null : list.first;
}

List<LegalCase> searchCases(
  List<LegalCase> cases,
  List<Client> clients,
  String query,
) {
  final q = query.trim();
  if (q.isEmpty) return cases;
  String clientName(String id) =>
      clients.where((c) => c.id == id).firstOrNull?.name ?? "";
  return cases
      .where((c) =>
          c.title.contains(q) ||
          c.caseNumber.contains(q) ||
          clientName(c.clientId).contains(q))
      .toList();
}
