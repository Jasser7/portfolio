import "package:delivery_orders/models/models.dart";
import "package:flutter_test/flutter_test.dart";

DeliveryOrder order({
  String id = "o",
  OrderStatus status = OrderStatus.newOrder,
  double value = 300,
  double fee = 35,
  String zone = "وسط البلد",
  String courier = "",
  DateTime? at,
}) {
  return DeliveryOrder(
    id: id,
    customerName: "عميل $id",
    phone: "0100000000$id",
    address: "عنوان",
    zone: zone,
    orderValue: value,
    deliveryFee: fee,
    courier: courier,
    status: status,
    createdAt: at ?? DateTime(2027, 1, 10, 14),
  );
}

void main() {
  group("انتقالات الحالة", () {
    test("المسار الطبيعي مسموح خطوة خطوة", () {
      expect(
          canTransition(OrderStatus.newOrder, OrderStatus.preparing), isTrue);
      expect(
          canTransition(OrderStatus.preparing, OrderStatus.onTheWay), isTrue);
      expect(
          canTransition(OrderStatus.onTheWay, OrderStatus.delivered), isTrue);
    });

    test("الرجوع لورا ممنوع", () {
      expect(
          canTransition(OrderStatus.onTheWay, OrderStatus.preparing), isFalse);
      expect(
          canTransition(OrderStatus.delivered, OrderStatus.onTheWay), isFalse);
      expect(
          canTransition(OrderStatus.preparing, OrderStatus.newOrder), isFalse);
    });

    test("الملغي والمتسلم حالات نهائية", () {
      for (final s in OrderStatus.values) {
        expect(canTransition(OrderStatus.delivered, s), isFalse);
        expect(canTransition(OrderStatus.cancelled, s), isFalse);
      }
    });

    test("الإلغاء مسموح قبل التسليم بس", () {
      expect(
          canTransition(OrderStatus.newOrder, OrderStatus.cancelled), isTrue);
      expect(
          canTransition(OrderStatus.onTheWay, OrderStatus.cancelled), isTrue);
      expect(
          canTransition(OrderStatus.delivered, OrderStatus.cancelled), isFalse);
    });

    test("nextStatus بيمشي في المسار وبيقف عند النهائي", () {
      expect(nextStatus(OrderStatus.newOrder), OrderStatus.preparing);
      expect(nextStatus(OrderStatus.onTheWay), OrderStatus.delivered);
      expect(nextStatus(OrderStatus.delivered), isNull);
      expect(nextStatus(OrderStatus.cancelled), isNull);
    });
  });

  group("ملخص اليوم", () {
    final day = DateTime(2027, 1, 10);
    final all = [
      order(id: "1", status: OrderStatus.delivered, value: 420, fee: 35),
      order(id: "2", status: OrderStatus.delivered, value: 200, fee: 30),
      order(id: "3", status: OrderStatus.onTheWay, value: 650, fee: 50),
      order(id: "4", status: OrderStatus.cancelled, value: 999, fee: 99),
      order(
          id: "5",
          status: OrderStatus.delivered,
          value: 500,
          fee: 40,
          at: DateTime(2027, 1, 11, 10)),
    ];

    test("إيراد الطلبات من المتسلم بس ومن غير الرسوم", () {
      expect(dayOrderRevenue(all, day), 620);
    });

    test("رسوم التوصيل لوحدها والإجمالي المحصل", () {
      expect(dayDeliveryFees(all, day), 65);
      expect(dayCollected(all, day), 685);
    });

    test("عد الشغال والمتسلم", () {
      expect(activeOrdersCount(all, day), 1);
      expect(countByStatus(all, day, OrderStatus.delivered), 2);
    });

    test("إجمالي الطلب = قيمة + رسوم", () {
      expect(order(value: 300, fee: 35).total, 335);
    });
  });

  group("فلترة", () {
    final all = [
      order(id: "1", zone: "الدقي", courier: "كريم"),
      order(
          id: "2",
          zone: "التجمع",
          status: OrderStatus.onTheWay,
          courier: "كريم"),
      order(id: "3", zone: "الدقي", status: OrderStatus.delivered),
    ];

    test("بالحالة والمنطقة مع بعض", () {
      expect(filterOrders(all, zone: "الدقي").map((o) => o.id), ["1", "3"]);
      expect(
        filterOrders(all, zone: "الدقي", status: OrderStatus.delivered)
            .single
            .id,
        "3",
      );
    });

    test("بحث بالموبايل والمندوب", () {
      expect(filterOrders(all, query: "كريم").length, 2);
      expect(filterOrders(all, query: "01000000002").single.id, "2");
    });

    test("طلبات المندوب الشغالة بس", () {
      expect(courierActiveOrders(all, "كريم").map((o) => o.id), ["1", "2"]);
    });

    test("JSON round-trip", () {
      final o = order(status: OrderStatus.onTheWay);
      final back = DeliveryOrder.fromJson(o.toJson());
      expect(back.status, OrderStatus.onTheWay);
      expect(back.total, o.total);
    });
  });
}
