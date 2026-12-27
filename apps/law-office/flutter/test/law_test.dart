import "package:flutter_test/flutter_test.dart";
import "package:law_office/models/models.dart";

final today = DateTime(2027, 4, 10);

LegalCase legalCase({
  String id = "k1",
  String lawyer = "أ. كريم",
  double fee = 30000,
  DateTime? due,
  CaseStatus status = CaseStatus.inCourt,
}) =>
    LegalCase(
      id: id,
      clientId: "c1",
      title: "قضية $id",
      caseNumber: "100/2027",
      lawyer: lawyer,
      status: status,
      fee: fee,
      feeDueDate: due ?? DateTime(2027, 4, 20),
    );

Hearing hearing({
  String id = "h",
  String caseId = "k1",
  int start = 600,
  int duration = 60,
  DateTime? date,
  HearingStatus status = HearingStatus.scheduled,
}) =>
    Hearing(
      id: id,
      caseId: caseId,
      date: date ?? today,
      startMinutes: start,
      durationMinutes: duration,
      status: status,
    );

void main() {
  group("منع تعارض جلسات نفس المحامي", () {
    final cases = [
      legalCase(id: "k1", lawyer: "أ. كريم"),
      legalCase(id: "k2", lawyer: "أ. كريم"),
      legalCase(id: "k3", lawyer: "أ. سارة"),
    ];

    test("تداخل لنفس المحامي في نفس اليوم تعارض", () {
      final existing = [hearing(id: "1", caseId: "k1", start: 600)];
      expect(
        findHearingConflict(
                existing, cases, hearing(id: "2", caseId: "k2", start: 630))
            ?.id,
        "1",
      );
    });

    test("جلسة تبدأ لحظة انتهاء اللي قبلها مش تعارض", () {
      final existing = [hearing(id: "1", caseId: "k1", start: 600)];
      expect(
        findHearingConflict(
            existing, cases, hearing(id: "2", caseId: "k2", start: 660)),
        isNull,
      );
    });

    test("محامي مختلف أو يوم مختلف مش تعارض", () {
      final existing = [hearing(id: "1", caseId: "k1", start: 600)];
      expect(
        findHearingConflict(
            existing, cases, hearing(id: "2", caseId: "k3", start: 600)),
        isNull,
      );
      expect(
        findHearingConflict(existing, cases,
            hearing(id: "2", caseId: "k2", date: DateTime(2027, 4, 11))),
        isNull,
      );
    });

    test("الجلسة الملغية أو المنعقدة ما بتمنعش جلسة جديدة", () {
      for (final s in [HearingStatus.cancelled, HearingStatus.held]) {
        final existing = [hearing(id: "1", caseId: "k1", status: s)];
        expect(
          findHearingConflict(existing, cases, hearing(id: "2", caseId: "k2")),
          isNull,
        );
      }
    });
  });

  group("الأتعاب والمتأخرات", () {
    final payments = [
      FeePayment(id: "p1", caseId: "k1", amount: 10000, date: today),
      FeePayment(id: "p2", caseId: "k1", amount: 5000, date: today),
      FeePayment(id: "p3", caseId: "k2", amount: 20000, date: today),
    ];

    test("المدفوع والباقي لكل قضية", () {
      expect(casePaid("k1", payments), 15000);
      expect(caseBalance(legalCase(), payments), 15000);
      expect(caseBalance(legalCase(id: "k9", fee: 1000), payments), 1000);
    });

    test("الباقي مش بيقل عن صفر لو اتدفع زيادة", () {
      final over = [
        FeePayment(id: "p", caseId: "k1", amount: 45000, date: today)
      ];
      expect(caseBalance(legalCase(), over), 0);
    });

    test("المتأخرات بس لو معاد السداد فات وفيه باقي", () {
      final late = legalCase(due: DateTime(2027, 4, 1));
      final notYet = legalCase(due: DateTime(2027, 4, 20));
      expect(caseOverdue(late, payments, today), 15000);
      expect(caseOverdue(notYet, payments, today), 0);
      expect(totalOverdue([late, notYet], payments, today), 15000);
    });

    test("إجماليات الأتعاب والتحصيل", () {
      final cases = [legalCase(fee: 30000), legalCase(id: "k2", fee: 50000)];
      expect(totalFees(cases), 80000);
      expect(totalCollected(payments), 35000);
    });
  });

  group("المواعيد النهائية والتنبيه", () {
    test("تصنيف قرب الموعد", () {
      expect(urgencyOf(DateTime(2027, 4, 9), today), Urgency.overdue);
      expect(urgencyOf(today, today), Urgency.today);
      expect(urgencyOf(DateTime(2027, 4, 12), today), Urgency.soon);
      expect(urgencyOf(DateTime(2027, 4, 13), today), Urgency.soon);
      expect(urgencyOf(DateTime(2027, 4, 14), today), Urgency.later);
      expect(daysUntil(DateTime(2027, 4, 5), today), -5);
    });

    test("الجلسات القادمة مرتبة وبتستثني اللي فاتت والملغية", () {
      final all = [
        hearing(id: "بعيدة", date: DateTime(2027, 4, 20), start: 540),
        hearing(id: "بكرة", date: DateTime(2027, 4, 11), start: 660),
        hearing(id: "النهاردة", date: today, start: 600),
        hearing(id: "فاتت", date: DateTime(2027, 4, 9)),
        hearing(
            id: "ملغية",
            date: DateTime(2027, 4, 11),
            status: HearingStatus.cancelled),
      ];
      expect(upcomingHearings(all, today).map((h) => h.id),
          ["النهاردة", "بكرة", "بعيدة"]);
      expect(hearingsNeedingAttention(all, today).map((h) => h.id),
          ["النهاردة", "بكرة"]);
      expect(nextHearingOf("k1", all, today)?.id, "النهاردة");
      expect(nextHearingOf("مش-موجودة", all, today), isNull);
    });
  });

  group("بحث وحفظ", () {
    test("بحث برقم القضية واسم العميل والعنوان", () {
      const clients = [Client(id: "c1", name: "أحمد الشاذلي")];
      final cases = [legalCase()];
      expect(searchCases(cases, clients, "الشاذلي").single.id, "k1");
      expect(searchCases(cases, clients, "100/2027").single.id, "k1");
      expect(searchCases(cases, clients, "").length, 1);
      expect(searchCases(cases, clients, "مش موجود"), isEmpty);
    });

    test("JSON round-trip للقضية والجلسة", () {
      final c = legalCase(status: CaseStatus.appeal);
      final back = LegalCase.fromJson(c.toJson());
      expect(back.status, CaseStatus.appeal);
      expect(back.fee, 30000);
      final h = hearing(start: 570, duration: 45);
      expect(Hearing.fromJson(h.toJson()).endMinutes, 615);
    });
  });
}
