// نماذج مركز صيانة الأجهزة — نموذج محلي للتنظيم والتجربة.

enum Priority { urgent, high, normal, low }

extension PriorityX on Priority {
  String get label => switch (this) {
        Priority.urgent => "عاجل",
        Priority.high => "عالية",
        Priority.normal => "عادية",
        Priority.low => "منخفضة",
      };

  /// مهلة SLA بالساعات من فتح البلاغ لحد ما يبقى جاهز.
  int get slaHours => switch (this) {
        Priority.urgent => 4,
        Priority.high => 24,
        Priority.normal => 72,
        Priority.low => 120,
      };

  int get rank => index;
}

enum TicketStatus {
  received,
  diagnosing,
  repairing,
  waitingParts,
  ready,
  delivered,
  cancelled
}

extension TicketStatusX on TicketStatus {
  String get label => switch (this) {
        TicketStatus.received => "مستلم",
        TicketStatus.diagnosing => "جارٍ الفحص",
        TicketStatus.repairing => "جارٍ الإصلاح",
        TicketStatus.waitingParts => "بانتظار قطعة",
        TicketStatus.ready => "جاهز للتسليم",
        TicketStatus.delivered => "تم التسليم",
        TicketStatus.cancelled => "ملغي",
      };

  bool get isOpen =>
      this != TicketStatus.delivered && this != TicketStatus.cancelled;
}

/// انتقالات الحالة المسموحة — مفيش قفز من «مستلم» لـ«تم التسليم» على طول.
const Map<TicketStatus, List<TicketStatus>> allowedTransitions = {
  TicketStatus.received: [
    TicketStatus.diagnosing,
    TicketStatus.cancelled,
  ],
  TicketStatus.diagnosing: [
    TicketStatus.repairing,
    TicketStatus.waitingParts,
    TicketStatus.cancelled,
  ],
  TicketStatus.repairing: [
    TicketStatus.waitingParts,
    TicketStatus.ready,
    TicketStatus.cancelled,
  ],
  TicketStatus.waitingParts: [
    TicketStatus.repairing,
    TicketStatus.cancelled,
  ],
  TicketStatus.ready: [
    TicketStatus.delivered,
    TicketStatus.repairing,
  ],
  TicketStatus.delivered: [],
  TicketStatus.cancelled: [],
};

bool canTransition(TicketStatus from, TicketStatus to) =>
    allowedTransitions[from]?.contains(to) ?? false;

class Technician {
  final String id;
  final String name;
  final String specialty;

  /// أقصى عدد بلاغات مفتوحة في نفس الوقت.
  final int capacity;
  const Technician({
    required this.id,
    required this.name,
    this.specialty = "",
    this.capacity = 5,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "specialty": specialty,
        "capacity": capacity,
      };
  factory Technician.fromJson(Map<String, dynamic> j) => Technician(
        id: j["id"] as String,
        name: j["name"] as String,
        specialty: (j["specialty"] as String?) ?? "",
        capacity: (j["capacity"] as num?)?.toInt() ?? 5,
      );
}

class SparePart {
  final String id;
  final String name;
  final int stock;
  final double price;
  const SparePart({
    required this.id,
    required this.name,
    required this.stock,
    required this.price,
  });

  SparePart copyWith({int? stock}) =>
      SparePart(id: id, name: name, stock: stock ?? this.stock, price: price);

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "stock": stock, "price": price};
  factory SparePart.fromJson(Map<String, dynamic> j) => SparePart(
        id: j["id"] as String,
        name: j["name"] as String,
        stock: (j["stock"] as num).toInt(),
        price: (j["price"] as num).toDouble(),
      );
}

class Ticket {
  final String id;
  final String customer;
  final String phone;
  final String device;
  final String issue;
  final String technicianId;
  final Priority priority;
  final TicketStatus status;
  final DateTime createdAt;

  /// موعد التسليم المتفق عليه مع العميل.
  final DateTime dueAt;
  final double partsCost;
  final double laborCost;
  final double paid;
  final int warrantyDays;
  final DateTime? deliveredAt;

  const Ticket({
    required this.id,
    required this.customer,
    this.phone = "",
    required this.device,
    required this.issue,
    required this.technicianId,
    this.priority = Priority.normal,
    this.status = TicketStatus.received,
    required this.createdAt,
    required this.dueAt,
    this.partsCost = 0,
    this.laborCost = 0,
    this.paid = 0,
    this.warrantyDays = 90,
    this.deliveredAt,
  });

  double get total => partsCost + laborCost;
  double get remaining => (total - paid).clamp(0, double.infinity);
  bool get isOpen => status.isOpen;

  /// نهاية مهلة SLA.
  DateTime get slaDeadline => createdAt.add(Duration(hours: priority.slaHours));

  /// متأخر عن SLA: لسه مش جاهز وعدّت المهلة.
  bool isSlaBreached(DateTime now) =>
      status.isOpen && status != TicketStatus.ready && now.isAfter(slaDeadline);

  /// متأخر عن موعد التسليم المتفق عليه.
  bool isOverdue(DateTime now) => status.isOpen && now.isAfter(dueAt);

  bool isWarrantyActive(DateTime now) {
    final d = deliveredAt;
    if (d == null || status != TicketStatus.delivered) return false;
    return now.isBefore(d.add(Duration(days: warrantyDays)));
  }

  DateTime? get warrantyEndsAt =>
      deliveredAt?.add(Duration(days: warrantyDays));

  Ticket copyWith({
    TicketStatus? status,
    double? partsCost,
    double? paid,
    DateTime? deliveredAt,
  }) {
    return Ticket(
      id: id,
      customer: customer,
      phone: phone,
      device: device,
      issue: issue,
      technicianId: technicianId,
      priority: priority,
      status: status ?? this.status,
      createdAt: createdAt,
      dueAt: dueAt,
      partsCost: partsCost ?? this.partsCost,
      laborCost: laborCost,
      paid: paid ?? this.paid,
      warrantyDays: warrantyDays,
      deliveredAt: deliveredAt ?? this.deliveredAt,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "customer": customer,
        "phone": phone,
        "device": device,
        "issue": issue,
        "technicianId": technicianId,
        "priority": priority.name,
        "status": status.name,
        "createdAt": createdAt.toIso8601String(),
        "dueAt": dueAt.toIso8601String(),
        "partsCost": partsCost,
        "laborCost": laborCost,
        "paid": paid,
        "warrantyDays": warrantyDays,
        "deliveredAt": deliveredAt?.toIso8601String(),
      };

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: j["id"] as String,
        customer: j["customer"] as String,
        phone: (j["phone"] as String?) ?? "",
        device: j["device"] as String,
        issue: j["issue"] as String,
        technicianId: j["technicianId"] as String,
        priority: Priority.values.firstWhere(
          (p) => p.name == j["priority"],
          orElse: () => Priority.normal,
        ),
        status: TicketStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => TicketStatus.received,
        ),
        createdAt: DateTime.parse(j["createdAt"] as String),
        dueAt: DateTime.parse(j["dueAt"] as String),
        partsCost: (j["partsCost"] as num?)?.toDouble() ?? 0,
        laborCost: (j["laborCost"] as num?)?.toDouble() ?? 0,
        paid: (j["paid"] as num?)?.toDouble() ?? 0,
        warrantyDays: (j["warrantyDays"] as num?)?.toInt() ?? 90,
        deliveredAt: j["deliveredAt"] == null
            ? null
            : DateTime.parse(j["deliveredAt"] as String),
      );
}

/// عدد البلاغات المفتوحة عند فني.
int openLoad(List<Ticket> tickets, String technicianId) =>
    tickets.where((t) => t.technicianId == technicianId && t.isOpen).length;

/// التحقق قبل فتح بلاغ: بيرجع رسالة الخطأ أو null لو تمام.
String? validateNewTicket(
  List<Ticket> tickets,
  Technician technician,
  Ticket candidate,
) {
  if (candidate.customer.trim().isEmpty) return "اسم العميل مطلوب";
  if (candidate.device.trim().isEmpty) return "اسم الجهاز مطلوب";
  if (candidate.dueAt.isBefore(candidate.createdAt)) {
    return "موعد التسليم قبل تاريخ فتح البلاغ";
  }
  if (candidate.paid > candidate.total) {
    return "المدفوع أكبر من إجمالي التكلفة";
  }
  if (openLoad(tickets, technician.id) >= technician.capacity) {
    return "الفني ${technician.name} وصل للسعة القصوى "
        "(${technician.capacity} بلاغات مفتوحة)";
  }
  return null;
}

/// دفع مبلغ على بلاغ — بيرجع البلاغ المعدّل أو null لو المبلغ غلط
/// (صفر/سالب/أكبر من المتبقي/بلاغ ملغي).
Ticket? applyPayment(Ticket ticket, double amount) {
  if (amount <= 0) return null;
  if (ticket.status == TicketStatus.cancelled) return null;
  if (amount > ticket.remaining) return null;
  return ticket.copyWith(paid: ticket.paid + amount);
}

/// ترتيب البلاغات: المفتوح الأول، ثم الأولوية، ثم الأقرب تسليمًا.
List<Ticket> sortedTickets(List<Ticket> tickets) {
  final list = [...tickets];
  list.sort((a, b) {
    if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
    final p = a.priority.rank.compareTo(b.priority.rank);
    if (p != 0) return p;
    return a.dueAt.compareTo(b.dueAt);
  });
  return list;
}

List<Ticket> searchTickets(List<Ticket> tickets, String query) {
  final q = query.trim();
  if (q.isEmpty) return tickets;
  return tickets
      .where((t) =>
          t.customer.contains(q) ||
          t.device.contains(q) ||
          t.issue.contains(q) ||
          t.phone.contains(q))
      .toList();
}

/// الإيراد المحصّل فعلًا (المدفوع) من البلاغات غير الملغية.
double collectedRevenue(List<Ticket> tickets) => tickets
    .where((t) => t.status != TicketStatus.cancelled)
    .fold(0.0, (s, t) => s + t.paid);

/// المتأخرات: متبقي على بلاغات جاهزة أو مسلّمة ولسه ما اتدفعش كامل.
double outstanding(List<Ticket> tickets) => tickets
    .where((t) =>
        t.status == TicketStatus.ready || t.status == TicketStatus.delivered)
    .fold(0.0, (s, t) => s + t.remaining);

int slaBreachedCount(List<Ticket> tickets, DateTime now) =>
    tickets.where((t) => t.isSlaBreached(now)).length;

int openCount(List<Ticket> tickets) => tickets.where((t) => t.isOpen).length;
