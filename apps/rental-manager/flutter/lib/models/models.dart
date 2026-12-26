// نماذج إدارة الإيجارات — وحدات ومستأجرون وعقود، إيجار مستحق
// ومتأخر محسوب شهر بشهر، صيانة، تحصيل شهري ونسبة إشغال.

enum UnitStatus { available, occupied, maintenance }

extension UnitStatusLabel on UnitStatus {
  String get label => switch (this) {
        UnitStatus.available => "متاحة",
        UnitStatus.occupied => "مؤجرة",
        UnitStatus.maintenance => "صيانة",
      };
}

enum ContractStatus { active, ended }

extension ContractStatusLabel on ContractStatus {
  String get label => switch (this) {
        ContractStatus.active => "ساري",
        ContractStatus.ended => "منتهي",
      };
}

enum MaintenanceStatus { open, inProgress, done }

extension MaintenanceStatusLabel on MaintenanceStatus {
  String get label => switch (this) {
        MaintenanceStatus.open => "مفتوح",
        MaintenanceStatus.inProgress => "قيد التنفيذ",
        MaintenanceStatus.done => "خلص",
      };
}

class RentalUnit {
  final String id;
  final String name;
  final String address;
  final double monthlyRent;
  final UnitStatus status;
  const RentalUnit({
    required this.id,
    required this.name,
    this.address = "",
    required this.monthlyRent,
    this.status = UnitStatus.available,
  });

  RentalUnit copyWith({UnitStatus? status}) => RentalUnit(
        id: id,
        name: name,
        address: address,
        monthlyRent: monthlyRent,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "address": address,
        "monthlyRent": monthlyRent,
        "status": status.name,
      };
  factory RentalUnit.fromJson(Map<String, dynamic> j) => RentalUnit(
        id: j["id"] as String,
        name: j["name"] as String,
        address: (j["address"] as String?) ?? "",
        monthlyRent: (j["monthlyRent"] as num).toDouble(),
        status: UnitStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => UnitStatus.available,
        ),
      );
}

class Tenant {
  final String id;
  final String name;
  final String phone;
  const Tenant({required this.id, required this.name, this.phone = ""});

  Map<String, dynamic> toJson() => {"id": id, "name": name, "phone": phone};
  factory Tenant.fromJson(Map<String, dynamic> j) => Tenant(
        id: j["id"] as String,
        name: j["name"] as String,
        phone: (j["phone"] as String?) ?? "",
      );
}

class Contract {
  final String id;
  final String unitId;
  final String tenantId;
  final DateTime startDate;
  final DateTime endDate;

  /// الإيجار الشهري المتفق عليه في العقد.
  final double monthlyRent;
  final double deposit;
  final ContractStatus status;
  const Contract({
    required this.id,
    required this.unitId,
    required this.tenantId,
    required this.startDate,
    required this.endDate,
    required this.monthlyRent,
    this.deposit = 0,
    this.status = ContractStatus.active,
  });

  bool covers(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(
            DateTime(startDate.year, startDate.month, startDate.day)) &&
        !d.isAfter(DateTime(endDate.year, endDate.month, endDate.day));
  }

  Contract copyWith({ContractStatus? status, DateTime? endDate}) => Contract(
        id: id,
        unitId: unitId,
        tenantId: tenantId,
        startDate: startDate,
        endDate: endDate ?? this.endDate,
        monthlyRent: monthlyRent,
        deposit: deposit,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "unitId": unitId,
        "tenantId": tenantId,
        "startDate": startDate.toIso8601String(),
        "endDate": endDate.toIso8601String(),
        "monthlyRent": monthlyRent,
        "deposit": deposit,
        "status": status.name,
      };
  factory Contract.fromJson(Map<String, dynamic> j) => Contract(
        id: j["id"] as String,
        unitId: j["unitId"] as String,
        tenantId: j["tenantId"] as String,
        startDate: DateTime.parse(j["startDate"] as String),
        endDate: DateTime.parse(j["endDate"] as String),
        monthlyRent: (j["monthlyRent"] as num).toDouble(),
        deposit: (j["deposit"] as num?)?.toDouble() ?? 0,
        status: ContractStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => ContractStatus.active,
        ),
      );
}

class RentPayment {
  final String id;
  final String contractId;
  final double amount;
  final DateTime date;
  const RentPayment({
    required this.id,
    required this.contractId,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "contractId": contractId,
        "amount": amount,
        "date": date.toIso8601String(),
      };
  factory RentPayment.fromJson(Map<String, dynamic> j) => RentPayment(
        id: j["id"] as String,
        contractId: j["contractId"] as String,
        amount: (j["amount"] as num).toDouble(),
        date: DateTime.parse(j["date"] as String),
      );
}

class MaintenanceRequest {
  final String id;
  final String unitId;
  final String title;
  final double cost;
  final DateTime date;
  final MaintenanceStatus status;
  const MaintenanceRequest({
    required this.id,
    required this.unitId,
    required this.title,
    this.cost = 0,
    required this.date,
    this.status = MaintenanceStatus.open,
  });

  bool get isOpen => status != MaintenanceStatus.done;

  MaintenanceRequest copyWith({MaintenanceStatus? status}) =>
      MaintenanceRequest(
        id: id,
        unitId: unitId,
        title: title,
        cost: cost,
        date: date,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "unitId": unitId,
        "title": title,
        "cost": cost,
        "date": date.toIso8601String(),
        "status": status.name,
      };
  factory MaintenanceRequest.fromJson(Map<String, dynamic> j) =>
      MaintenanceRequest(
        id: j["id"] as String,
        unitId: j["unitId"] as String,
        title: j["title"] as String,
        cost: (j["cost"] as num?)?.toDouble() ?? 0,
        date: DateTime.parse(j["date"] as String),
        status: MaintenanceStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => MaintenanceStatus.open,
        ),
      );
}

/// مؤشر شهر مطلق (سنة×12 + شهر) عشان الحساب عبر السنين يبقى سهل.
int monthIndex(int year, int month) => year * 12 + (month - 1);

String monthLabel(int index) => "${(index % 12) + 1}/${index ~/ 12}";

/// شهور الاستحقاق لعقد لحد النهاردة: من شهر البداية لحد الأقرب
/// بين شهر النهاية والشهر الحالي (الإيجار بيستحق أول الشهر).
List<int> dueMonths(Contract contract, DateTime today) {
  final start = monthIndex(contract.startDate.year, contract.startDate.month);
  final end = monthIndex(contract.endDate.year, contract.endDate.month);
  final current = monthIndex(today.year, today.month);
  final last = end < current ? end : current;
  if (last < start) return [];
  return [for (var m = start; m <= last; m++) m];
}

double contractPaid(String contractId, List<RentPayment> payments) => payments
    .where((p) => p.contractId == contractId)
    .fold(0.0, (sum, p) => sum + p.amount);

/// إجمالي الإيجار المستحق لحد النهاردة.
double contractExpected(Contract contract, DateTime today) =>
    dueMonths(contract, today).length * contract.monthlyRent;

/// المستحق غير المدفوع (متأخرات + الشهر الحالي)، مش بيقل عن صفر.
double contractBalance(
    Contract contract, List<RentPayment> payments, DateTime today) {
  final rest =
      contractExpected(contract, today) - contractPaid(contract.id, payments);
  return rest < 0 ? 0 : rest;
}

class MonthDue {
  final int index;
  final double amount;
  final double paidAmount;
  const MonthDue(this.index, this.amount, this.paidAmount);
  double get remaining => amount - paidAmount;
  String get label => monthLabel(index);
}

/// توزيع المدفوعات على الشهور المستحقة بالأقدم أولًا (FIFO) —
/// بيرجع الشهور اللي لسه عليها باقي بس.
List<MonthDue> unpaidMonths(
    Contract contract, List<RentPayment> payments, DateTime today) {
  var pool = contractPaid(contract.id, payments);
  final result = <MonthDue>[];
  for (final m in dueMonths(contract, today)) {
    final applied = pool >= contract.monthlyRent
        ? contract.monthlyRent
        : (pool > 0 ? pool : 0.0);
    pool -= applied;
    if (applied < contract.monthlyRent) {
      result.add(MonthDue(m, contract.monthlyRent, applied));
    }
  }
  return result;
}

/// عقد متعارض: نفس الوحدة وفترة متداخلة مع عقد تاني.
Contract? findContractConflict(List<Contract> contracts, Contract candidate) {
  for (final c in contracts) {
    if (c.id == candidate.id || c.unitId != candidate.unitId) continue;
    final overlaps = !candidate.startDate.isAfter(c.endDate) &&
        !c.startDate.isAfter(candidate.endDate);
    if (overlaps) return c;
  }
  return null;
}

/// نسبة الإشغال: وحدات عليها عقد ساري بيغطي النهاردة ÷ كل الوحدات (%).
double occupancyRate(
    List<RentalUnit> units, List<Contract> contracts, DateTime today) {
  if (units.isEmpty) return 0;
  final occupied = units
      .where((u) => contracts.any((c) =>
          c.unitId == u.id &&
          c.status == ContractStatus.active &&
          c.covers(today)))
      .length;
  return occupied / units.length * 100;
}

/// المتوقع تحصيله في شهر: مجموع إيجارات العقود السارية اللي بتغطيه.
double expectedInMonth(List<Contract> contracts, int year, int month) {
  final mid = DateTime(year, month, 15);
  return contracts
      .where((c) => c.status == ContractStatus.active && c.covers(mid))
      .fold(0.0, (sum, c) => sum + c.monthlyRent);
}

/// المحصّل فعليًا في شهر (حسب تاريخ الدفع).
double collectedInMonth(List<RentPayment> payments, int year, int month) =>
    payments
        .where((p) => p.date.year == year && p.date.month == month)
        .fold(0.0, (sum, p) => sum + p.amount);

/// عقود سارية هتنتهي خلال [withinDays] يوم.
List<Contract> expiringSoon(List<Contract> contracts, DateTime today,
    {int withinDays = 30}) {
  final list = contracts.where((c) {
    if (c.status != ContractStatus.active) return false;
    final days = DateTime(c.endDate.year, c.endDate.month, c.endDate.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    return days >= 0 && days <= withinDays;
  }).toList()
    ..sort((a, b) => a.endDate.compareTo(b.endDate));
  return list;
}

double totalArrears(
        List<Contract> contracts, List<RentPayment> payments, DateTime today) =>
    contracts
        .where((c) => c.status == ContractStatus.active)
        .fold(0.0, (sum, c) => sum + contractBalance(c, payments, today));

List<RentalUnit> searchUnits(List<RentalUnit> units, String query) {
  final q = query.trim();
  if (q.isEmpty) return units;
  return units
      .where((u) => u.name.contains(q) || u.address.contains(q))
      .toList();
}
