// نماذج ورشة سيارات — نموذج محلي للتنظيم والتجربة.

enum OrderStatus {
  received,
  inspecting,
  repairing,
  waitingParts,
  ready,
  delivered,
  cancelled
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.received => "مستلمة",
        OrderStatus.inspecting => "جارٍ الفحص",
        OrderStatus.repairing => "جارٍ الإصلاح",
        OrderStatus.waitingParts => "بانتظار قطعة",
        OrderStatus.ready => "جاهزة للتسليم",
        OrderStatus.delivered => "تم التسليم",
        OrderStatus.cancelled => "ملغي",
      };

  bool get isOpen =>
      this != OrderStatus.delivered && this != OrderStatus.cancelled;
}

const Map<OrderStatus, List<OrderStatus>> allowedTransitions = {
  OrderStatus.received: [OrderStatus.inspecting, OrderStatus.cancelled],
  OrderStatus.inspecting: [
    OrderStatus.repairing,
    OrderStatus.waitingParts,
    OrderStatus.cancelled,
  ],
  OrderStatus.repairing: [
    OrderStatus.waitingParts,
    OrderStatus.ready,
    OrderStatus.cancelled,
  ],
  OrderStatus.waitingParts: [OrderStatus.repairing, OrderStatus.cancelled],
  OrderStatus.ready: [OrderStatus.delivered, OrderStatus.repairing],
  OrderStatus.delivered: [],
  OrderStatus.cancelled: [],
};

bool canTransition(OrderStatus from, OrderStatus to) =>
    allowedTransitions[from]?.contains(to) ?? false;

class Technician {
  final String id;
  final String name;
  final String specialty;
  final int capacity;
  const Technician({
    required this.id,
    required this.name,
    this.specialty = "",
    this.capacity = 4,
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
        capacity: (j["capacity"] as num?)?.toInt() ?? 4,
      );
}

class Part {
  final String id;
  final String name;
  final int stock;
  final double price;
  const Part({
    required this.id,
    required this.name,
    required this.stock,
    required this.price,
  });

  Part copyWith({int? stock}) =>
      Part(id: id, name: name, stock: stock ?? this.stock, price: price);

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "stock": stock, "price": price};
  factory Part.fromJson(Map<String, dynamic> j) => Part(
        id: j["id"] as String,
        name: j["name"] as String,
        stock: (j["stock"] as num).toInt(),
        price: (j["price"] as num).toDouble(),
      );
}

/// بند قطعة غيار داخل أمر شغل (السعر مثبت وقت الاستخدام).
class PartLine {
  final String partId;
  final String name;
  final int quantity;
  final double unitPrice;
  const PartLine({
    required this.partId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        "partId": partId,
        "name": name,
        "quantity": quantity,
        "unitPrice": unitPrice,
      };
  factory PartLine.fromJson(Map<String, dynamic> j) => PartLine(
        partId: j["partId"] as String,
        name: j["name"] as String,
        quantity: (j["quantity"] as num).toInt(),
        unitPrice: (j["unitPrice"] as num).toDouble(),
      );
}

class WorkOrder {
  final String id;
  final String customer;
  final String phone;
  final String car;
  final String plate;
  final String issue;
  final String technicianId;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime dueAt;
  final List<PartLine> partLines;
  final double laborHours;
  final double laborRate;

  /// نسبة خصم على الفاتورة (0–100).
  final double discountPercent;
  final double paid;

  const WorkOrder({
    required this.id,
    required this.customer,
    this.phone = "",
    required this.car,
    this.plate = "",
    required this.issue,
    required this.technicianId,
    this.status = OrderStatus.received,
    required this.createdAt,
    required this.dueAt,
    this.partLines = const [],
    this.laborHours = 0,
    this.laborRate = 250,
    this.discountPercent = 0,
    this.paid = 0,
  });

  double get partsTotal => partLines.fold(0.0, (s, l) => s + l.total);
  double get laborTotal => laborHours * laborRate;
  double get subtotal => partsTotal + laborTotal;
  double get discountAmount => subtotal * discountPercent / 100;
  double get invoiceTotal => subtotal - discountAmount;
  double get remaining => (invoiceTotal - paid).clamp(0, double.infinity);
  bool get isOpen => status.isOpen;

  bool isOverdue(DateTime now) => status.isOpen && now.isAfter(dueAt);

  WorkOrder copyWith({
    OrderStatus? status,
    List<PartLine>? partLines,
    double? laborHours,
    double? discountPercent,
    double? paid,
  }) {
    return WorkOrder(
      id: id,
      customer: customer,
      phone: phone,
      car: car,
      plate: plate,
      issue: issue,
      technicianId: technicianId,
      status: status ?? this.status,
      createdAt: createdAt,
      dueAt: dueAt,
      partLines: partLines ?? this.partLines,
      laborHours: laborHours ?? this.laborHours,
      laborRate: laborRate,
      discountPercent: discountPercent ?? this.discountPercent,
      paid: paid ?? this.paid,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "customer": customer,
        "phone": phone,
        "car": car,
        "plate": plate,
        "issue": issue,
        "technicianId": technicianId,
        "status": status.name,
        "createdAt": createdAt.toIso8601String(),
        "dueAt": dueAt.toIso8601String(),
        "partLines": partLines.map((e) => e.toJson()).toList(),
        "laborHours": laborHours,
        "laborRate": laborRate,
        "discountPercent": discountPercent,
        "paid": paid,
      };

  factory WorkOrder.fromJson(Map<String, dynamic> j) => WorkOrder(
        id: j["id"] as String,
        customer: j["customer"] as String,
        phone: (j["phone"] as String?) ?? "",
        car: j["car"] as String,
        plate: (j["plate"] as String?) ?? "",
        issue: j["issue"] as String,
        technicianId: j["technicianId"] as String,
        status: OrderStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => OrderStatus.received,
        ),
        createdAt: DateTime.parse(j["createdAt"] as String),
        dueAt: DateTime.parse(j["dueAt"] as String),
        partLines: ((j["partLines"] as List<dynamic>?) ?? [])
            .map((e) => PartLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        laborHours: (j["laborHours"] as num?)?.toDouble() ?? 0,
        laborRate: (j["laborRate"] as num?)?.toDouble() ?? 250,
        discountPercent: (j["discountPercent"] as num?)?.toDouble() ?? 0,
        paid: (j["paid"] as num?)?.toDouble() ?? 0,
      );
}

int openLoad(List<WorkOrder> orders, String technicianId) =>
    orders.where((o) => o.technicianId == technicianId && o.isOpen).length;

/// فني بيشتغل فعليًا على سيارة واحدة بس في نفس الوقت.
bool technicianBusyRepairing(
  List<WorkOrder> orders,
  String technicianId, {
  String? excludeOrderId,
}) =>
    orders.any((o) =>
        o.technicianId == technicianId &&
        o.id != excludeOrderId &&
        o.status == OrderStatus.repairing);

/// التحقق من انتقال حالة: قواعد الانتقال + فني مشغول بإصلاح تاني.
String? validateTransition(
  List<WorkOrder> orders,
  WorkOrder order,
  OrderStatus to,
) {
  if (!canTransition(order.status, to)) {
    return "انتقال غير مسموح من «${order.status.label}» إلى «${to.label}»";
  }
  if (to == OrderStatus.repairing &&
      technicianBusyRepairing(orders, order.technicianId,
          excludeOrderId: order.id)) {
    return "الفني بيصلّح سيارة تانية دلوقتي";
  }
  return null;
}

String? validateNewOrder(
  List<WorkOrder> orders,
  Technician technician,
  WorkOrder candidate,
) {
  if (candidate.customer.trim().isEmpty) return "اسم العميل مطلوب";
  if (candidate.car.trim().isEmpty) return "بيانات السيارة مطلوبة";
  if (candidate.dueAt.isBefore(candidate.createdAt)) {
    return "موعد التسليم قبل تاريخ فتح الأمر";
  }
  if (candidate.discountPercent < 0 || candidate.discountPercent > 100) {
    return "نسبة الخصم لازم تكون بين 0 و100";
  }
  if (openLoad(orders, technician.id) >= technician.capacity) {
    return "الفني ${technician.name} وصل للسعة القصوى "
        "(${technician.capacity} أوامر مفتوحة)";
  }
  return null;
}

WorkOrder? applyPayment(WorkOrder order, double amount) {
  if (amount <= 0) return null;
  if (order.status == OrderStatus.cancelled) return null;
  if (amount > order.remaining) return null;
  return order.copyWith(paid: order.paid + amount);
}

List<WorkOrder> sortedOrders(List<WorkOrder> orders) {
  final list = [...orders];
  list.sort((a, b) {
    if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
    return a.dueAt.compareTo(b.dueAt);
  });
  return list;
}

List<WorkOrder> searchOrders(List<WorkOrder> orders, String query) {
  final q = query.trim();
  if (q.isEmpty) return orders;
  return orders
      .where((o) =>
          o.customer.contains(q) ||
          o.car.contains(q) ||
          o.plate.contains(q) ||
          o.phone.contains(q))
      .toList();
}

double collectedRevenue(List<WorkOrder> orders) => orders
    .where((o) => o.status != OrderStatus.cancelled)
    .fold(0.0, (s, o) => s + o.paid);

double outstanding(List<WorkOrder> orders) => orders
    .where((o) =>
        o.status == OrderStatus.ready || o.status == OrderStatus.delivered)
    .fold(0.0, (s, o) => s + o.remaining);

/// متوسط قيمة الفاتورة للأوامر الجاهزة/المسلّمة.
double averageInvoice(List<WorkOrder> orders) {
  final done = orders
      .where((o) =>
          o.status == OrderStatus.ready || o.status == OrderStatus.delivered)
      .toList();
  if (done.isEmpty) return 0;
  return done.fold(0.0, (s, o) => s + o.invoiceTotal) / done.length;
}

int openCount(List<WorkOrder> orders) => orders.where((o) => o.isOpen).length;
int overdueCount(List<WorkOrder> orders, DateTime now) =>
    orders.where((o) => o.isOverdue(now)).length;
