import "package:auto_workshop/models/models.dart";
import "package:flutter_test/flutter_test.dart";

WorkOrder order({
  String id = "o1",
  String tech = "t1",
  OrderStatus status = OrderStatus.received,
  List<PartLine> lines = const [],
  double hours = 2,
  double rate = 250,
  double discount = 0,
  double paid = 0,
  DateTime? createdAt,
  DateTime? dueAt,
}) {
  final created = createdAt ?? DateTime(2027, 1, 10, 9);
  return WorkOrder(
    id: id,
    customer: "عميل",
    car: "إلنترا",
    plate: "أ ب ج 1234",
    issue: "فرامل",
    technicianId: tech,
    status: status,
    createdAt: created,
    dueAt: dueAt ?? created.add(const Duration(days: 2)),
    partLines: lines,
    laborHours: hours,
    laborRate: rate,
    discountPercent: discount,
    paid: paid,
  );
}

void main() {
  group("الفاتورة", () {
    test("قطع + مصنعية − خصم", () {
      final o = order(
        lines: const [
          PartLine(partId: "p1", name: "تيل", quantity: 2, unitPrice: 850),
          PartLine(partId: "p2", name: "فلتر", quantity: 1, unitPrice: 180),
        ],
        hours: 2,
        rate: 250,
        discount: 10,
        paid: 1000,
      );
      expect(o.partsTotal, 1880);
      expect(o.laborTotal, 500);
      expect(o.subtotal, 2380);
      expect(o.discountAmount, 238);
      expect(o.invoiceTotal, 2142);
      expect(o.remaining, 1142);
    });

    test("من غير خصم الفاتورة هي المجموع", () {
      final o = order(hours: 1);
      expect(o.invoiceTotal, 250);
    });

    test("دفع صالح ومرفوض", () {
      final o = order(hours: 2, paid: 100);
      expect(applyPayment(o, 400)?.remaining, 0);
      expect(applyPayment(o, 401), isNull);
      expect(applyPayment(o, 0), isNull);
      expect(applyPayment(order(status: OrderStatus.cancelled), 10), isNull);
    });
  });

  group("الحالات وقواعد الفني", () {
    test("انتقالات مسموحة وممنوعة", () {
      expect(
          canTransition(OrderStatus.received, OrderStatus.inspecting), isTrue);
      expect(
          canTransition(OrderStatus.received, OrderStatus.delivered), isFalse);
      expect(
          canTransition(OrderStatus.delivered, OrderStatus.repairing), isFalse);
    });

    test("فني بيصلّح سيارة ما يبدأش تانية", () {
      final orders = [
        order(id: "1", status: OrderStatus.repairing),
        order(id: "2", status: OrderStatus.inspecting),
      ];
      expect(
        validateTransition(orders, orders[1], OrderStatus.repairing),
        isNotNull,
      );
      // فني تاني يقدر
      final other = order(id: "3", tech: "t2", status: OrderStatus.inspecting);
      expect(
        validateTransition([...orders, other], other, OrderStatus.repairing),
        isNull,
      );
    });

    test("سعة الفني وخصم غلط وموعد غلط يترفضوا", () {
      const tech = Technician(id: "t1", name: "فني", capacity: 1);
      expect(
          validateNewOrder([order(id: "1")], tech, order(id: "2")), isNotNull);
      expect(validateNewOrder([], tech, order(discount: 150)), isNotNull);
      expect(
        validateNewOrder(
          [],
          tech,
          order(createdAt: DateTime(2027, 1, 10), dueAt: DateTime(2027, 1, 9)),
        ),
        isNotNull,
      );
      expect(validateNewOrder([], tech, order()), isNull);
    });
  });

  group("إحصائيات وبحث", () {
    test("إيراد ومتأخرات ومتوسط فاتورة", () {
      final orders = [
        order(id: "1", status: OrderStatus.ready, hours: 2, paid: 200),
        order(id: "2", status: OrderStatus.delivered, hours: 4, paid: 1000),
        order(id: "3", status: OrderStatus.cancelled, hours: 99, paid: 999),
      ];
      expect(collectedRevenue(orders), 1200);
      expect(outstanding(orders), 300);
      expect(averageInvoice(orders), 750);
      expect(openCount(orders), 1);
    });

    test("تأخير تسليم وترتيب وبحث", () {
      final late = order(
        id: "late",
        status: OrderStatus.repairing,
        dueAt: DateTime(2027, 1, 9),
      );
      expect(late.isOverdue(DateTime(2027, 1, 10)), isTrue);
      expect(overdueCount([late], DateTime(2027, 1, 10)), 1);
      expect(searchOrders([late], "1234").length, 1);
      expect(searchOrders([late], "كورولا"), isEmpty);
      final back = WorkOrder.fromJson(late.toJson());
      expect(back.status, OrderStatus.repairing);
      expect(back.plate, late.plate);
    });
  });
}
