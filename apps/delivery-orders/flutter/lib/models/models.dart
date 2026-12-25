// نماذج طلبات التوصيل: حالات وانتقالات مسموحة وحسابات يومية.

enum OrderStatus { newOrder, preparing, onTheWay, delivered, cancelled }

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
        OrderStatus.newOrder => "جديد",
        OrderStatus.preparing => "بيتجهز",
        OrderStatus.onTheWay => "في الطريق",
        OrderStatus.delivered => "اتسلّم",
        OrderStatus.cancelled => "ملغي",
      };
}

/// الانتقالات المسموحة بين الحالات — الطلب ما ينفعش يرجع لورا،
/// والملغي/المتسلم حالات نهائية.
const Map<OrderStatus, List<OrderStatus>> allowedTransitions = {
  OrderStatus.newOrder: [
    OrderStatus.preparing,
    OrderStatus.onTheWay,
    OrderStatus.cancelled,
  ],
  OrderStatus.preparing: [OrderStatus.onTheWay, OrderStatus.cancelled],
  OrderStatus.onTheWay: [OrderStatus.delivered, OrderStatus.cancelled],
  OrderStatus.delivered: [],
  OrderStatus.cancelled: [],
};

bool canTransition(OrderStatus from, OrderStatus to) =>
    allowedTransitions[from]?.contains(to) ?? false;

/// الحالة اللي بعدها في المسار الطبيعي، أو null لو نهائية.
OrderStatus? nextStatus(OrderStatus status) => switch (status) {
      OrderStatus.newOrder => OrderStatus.preparing,
      OrderStatus.preparing => OrderStatus.onTheWay,
      OrderStatus.onTheWay => OrderStatus.delivered,
      OrderStatus.delivered => null,
      OrderStatus.cancelled => null,
    };

class DeliveryOrder {
  final String id;
  final String customerName;
  final String phone;
  final String address;
  final String zone;
  final String itemsSummary;

  /// قيمة الطلب نفسه (من غير رسوم التوصيل).
  final double orderValue;

  /// رسوم التوصيل.
  final double deliveryFee;
  final String courier;
  final OrderStatus status;
  final DateTime createdAt;

  const DeliveryOrder({
    required this.id,
    required this.customerName,
    this.phone = "",
    required this.address,
    required this.zone,
    this.itemsSummary = "",
    required this.orderValue,
    required this.deliveryFee,
    this.courier = "",
    this.status = OrderStatus.newOrder,
    required this.createdAt,
  });

  double get total => orderValue + deliveryFee;
  bool get isActive =>
      status != OrderStatus.delivered && status != OrderStatus.cancelled;

  DeliveryOrder copyWith({OrderStatus? status, String? courier}) {
    return DeliveryOrder(
      id: id,
      customerName: customerName,
      phone: phone,
      address: address,
      zone: zone,
      itemsSummary: itemsSummary,
      orderValue: orderValue,
      deliveryFee: deliveryFee,
      courier: courier ?? this.courier,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "customerName": customerName,
        "phone": phone,
        "address": address,
        "zone": zone,
        "itemsSummary": itemsSummary,
        "orderValue": orderValue,
        "deliveryFee": deliveryFee,
        "courier": courier,
        "status": status.name,
        "createdAt": createdAt.toIso8601String(),
      };

  factory DeliveryOrder.fromJson(Map<String, dynamic> j) => DeliveryOrder(
        id: j["id"] as String,
        customerName: j["customerName"] as String,
        phone: (j["phone"] as String?) ?? "",
        address: j["address"] as String,
        zone: j["zone"] as String,
        itemsSummary: (j["itemsSummary"] as String?) ?? "",
        orderValue: (j["orderValue"] as num).toDouble(),
        deliveryFee: (j["deliveryFee"] as num).toDouble(),
        courier: (j["courier"] as String?) ?? "",
        status: OrderStatus.values.firstWhere((s) => s.name == j["status"],
            orElse: () => OrderStatus.newOrder),
        createdAt: DateTime.parse(j["createdAt"] as String),
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

List<DeliveryOrder> ordersOn(List<DeliveryOrder> all, DateTime day) {
  final list = all.where((o) => sameDay(o.createdAt, day)).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
}

/// إيراد اليوم: قيمة الطلبات المتسلمة بس (من غير رسوم التوصيل).
double dayOrderRevenue(List<DeliveryOrder> all, DateTime day) => all
    .where(
        (o) => sameDay(o.createdAt, day) && o.status == OrderStatus.delivered)
    .fold(0.0, (sum, o) => sum + o.orderValue);

/// رسوم توصيل اليوم من الطلبات المتسلمة.
double dayDeliveryFees(List<DeliveryOrder> all, DateTime day) => all
    .where(
        (o) => sameDay(o.createdAt, day) && o.status == OrderStatus.delivered)
    .fold(0.0, (sum, o) => sum + o.deliveryFee);

double dayCollected(List<DeliveryOrder> all, DateTime day) =>
    dayOrderRevenue(all, day) + dayDeliveryFees(all, day);

int countByStatus(List<DeliveryOrder> all, DateTime day, OrderStatus s) =>
    all.where((o) => sameDay(o.createdAt, day) && o.status == s).length;

int activeOrdersCount(List<DeliveryOrder> all, DateTime day) =>
    all.where((o) => sameDay(o.createdAt, day) && o.isActive).length;

/// فلترة بالحالة والمنطقة وبحث بالعميل/الموبايل.
List<DeliveryOrder> filterOrders(
  List<DeliveryOrder> orders, {
  OrderStatus? status,
  String? zone,
  String query = "",
}) {
  final q = query.trim();
  return orders.where((o) {
    if (status != null && o.status != status) return false;
    if (zone != null && zone != "الكل" && o.zone != zone) return false;
    if (q.isNotEmpty &&
        !o.customerName.contains(q) &&
        !o.phone.contains(q) &&
        !o.courier.contains(q)) {
      return false;
    }
    return true;
  }).toList();
}

List<String> orderZones(List<DeliveryOrder> orders) {
  final set = <String>{for (final o in orders) o.zone};
  return ["الكل", ...set.toList()..sort()];
}

/// طلبات مندوب معين اللي لسه شغالة.
List<DeliveryOrder> courierActiveOrders(
        List<DeliveryOrder> all, String courier) =>
    all.where((o) => o.courier == courier && o.isActive).toList();
