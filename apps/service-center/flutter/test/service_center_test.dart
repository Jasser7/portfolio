import "package:flutter_test/flutter_test.dart";
import "package:service_center/models/models.dart";

Ticket ticket({
  String id = "k1",
  String tech = "t1",
  Priority priority = Priority.normal,
  TicketStatus status = TicketStatus.received,
  DateTime? createdAt,
  DateTime? dueAt,
  double parts = 0,
  double labor = 300,
  double paid = 0,
  DateTime? deliveredAt,
}) {
  final created = createdAt ?? DateTime(2027, 1, 10, 9);
  return Ticket(
    id: id,
    customer: "عميل",
    device: "غسالة",
    issue: "عطل",
    technicianId: tech,
    priority: priority,
    status: status,
    createdAt: created,
    dueAt: dueAt ?? created.add(const Duration(days: 2)),
    partsCost: parts,
    laborCost: labor,
    paid: paid,
    deliveredAt: deliveredAt,
  );
}

void main() {
  group("انتقالات الحالة", () {
    test("المسار الطبيعي مسموح", () {
      expect(canTransition(TicketStatus.received, TicketStatus.diagnosing),
          isTrue);
      expect(canTransition(TicketStatus.diagnosing, TicketStatus.repairing),
          isTrue);
      expect(canTransition(TicketStatus.repairing, TicketStatus.ready), isTrue);
      expect(canTransition(TicketStatus.ready, TicketStatus.delivered), isTrue);
    });

    test("القفز ممنوع والمقفول ما بيتحركش", () {
      expect(canTransition(TicketStatus.received, TicketStatus.delivered),
          isFalse);
      expect(canTransition(TicketStatus.received, TicketStatus.ready), isFalse);
      expect(canTransition(TicketStatus.delivered, TicketStatus.repairing),
          isFalse);
      expect(canTransition(TicketStatus.cancelled, TicketStatus.diagnosing),
          isFalse);
    });

    test("انتظار قطعة بيرجع للإصلاح", () {
      expect(canTransition(TicketStatus.repairing, TicketStatus.waitingParts),
          isTrue);
      expect(canTransition(TicketStatus.waitingParts, TicketStatus.repairing),
          isTrue);
    });
  });

  group("SLA والأولويات", () {
    test("مهلة كل أولوية", () {
      expect(Priority.urgent.slaHours, 4);
      expect(Priority.high.slaHours, 24);
      expect(Priority.normal.slaHours, 72);
      expect(Priority.low.slaHours, 120);
    });

    test("بلاغ عاجل عدى 4 ساعات ولسه بيتصلح = متأخر SLA", () {
      final t = ticket(
        priority: Priority.urgent,
        status: TicketStatus.repairing,
        createdAt: DateTime(2027, 1, 10, 9),
      );
      expect(t.isSlaBreached(DateTime(2027, 1, 10, 12)), isFalse);
      expect(t.isSlaBreached(DateTime(2027, 1, 10, 14)), isTrue);
    });

    test("الجاهز والمسلّم مش متأخرين SLA", () {
      final ready = ticket(
        priority: Priority.urgent,
        status: TicketStatus.ready,
        createdAt: DateTime(2027, 1, 1),
      );
      expect(ready.isSlaBreached(DateTime(2027, 1, 10)), isFalse);
    });
  });

  group("سعة الفني والتحقق", () {
    const tech = Technician(id: "t1", name: "فني", capacity: 2);

    test("الإسناد فوق السعة يترفض", () {
      final existing = [ticket(id: "1"), ticket(id: "2")];
      expect(validateNewTicket(existing, tech, ticket(id: "3")), isNotNull);
    });

    test("البلاغات المقفولة ما بتحسبش في السعة", () {
      final existing = [
        ticket(id: "1", status: TicketStatus.delivered),
        ticket(id: "2", status: TicketStatus.cancelled),
      ];
      expect(validateNewTicket(existing, tech, ticket(id: "3")), isNull);
      expect(openLoad(existing, "t1"), 0);
    });

    test("موعد تسليم قبل الفتح يترفض", () {
      final bad = ticket(
        createdAt: DateTime(2027, 1, 10),
        dueAt: DateTime(2027, 1, 9),
      );
      expect(validateNewTicket([], tech, bad), isNotNull);
    });

    test("مدفوع أكبر من الإجمالي يترفض", () {
      final bad = ticket(parts: 100, labor: 100, paid: 500);
      expect(validateNewTicket([], tech, bad), isNotNull);
    });
  });

  group("فلوس وضمان", () {
    test("الإجمالي والمتبقي", () {
      final t = ticket(parts: 350, labor: 400, paid: 300);
      expect(t.total, 750);
      expect(t.remaining, 450);
    });

    test("دفع صالح ودفع مرفوض", () {
      final t = ticket(parts: 350, labor: 400, paid: 300);
      expect(applyPayment(t, 450)?.remaining, 0);
      expect(applyPayment(t, 451), isNull);
      expect(applyPayment(t, 0), isNull);
      expect(applyPayment(t, -10), isNull);
    });

    test("الضمان ساري بعد التسليم وبينتهي بعد مدته", () {
      final t = ticket(
        status: TicketStatus.delivered,
        deliveredAt: DateTime(2027, 1, 1),
      );
      expect(t.isWarrantyActive(DateTime(2027, 2, 1)), isTrue);
      expect(t.isWarrantyActive(DateTime(2027, 6, 1)), isFalse);
    });

    test("إيراد ومتأخرات", () {
      final all = [
        ticket(
            id: "1",
            status: TicketStatus.ready,
            parts: 100,
            labor: 100,
            paid: 50),
        ticket(
            id: "2",
            status: TicketStatus.delivered,
            parts: 0,
            labor: 200,
            paid: 200),
        ticket(
            id: "3",
            status: TicketStatus.cancelled,
            parts: 0,
            labor: 999,
            paid: 999),
      ];
      expect(collectedRevenue(all), 250);
      expect(outstanding(all), 150);
    });
  });

  group("ترتيب وبحث وحفظ", () {
    test("المفتوح والعاجل الأول", () {
      final all = [
        ticket(id: "low", priority: Priority.low),
        ticket(id: "done", status: TicketStatus.delivered),
        ticket(id: "urgent", priority: Priority.urgent),
      ];
      expect(sortedTickets(all).map((t) => t.id), ["urgent", "low", "done"]);
    });

    test("بحث وJSON round-trip", () {
      final t = ticket(status: TicketStatus.repairing, priority: Priority.high);
      expect(searchTickets([t], "غسالة").length, 1);
      expect(searchTickets([t], "ثلاجة"), isEmpty);
      final back = Ticket.fromJson(t.toJson());
      expect(back.status, TicketStatus.repairing);
      expect(back.priority, Priority.high);
      expect(back.total, t.total);
    });
  });
}
