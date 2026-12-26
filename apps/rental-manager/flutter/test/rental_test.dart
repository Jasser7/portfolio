import "package:flutter_test/flutter_test.dart";
import "package:rental_manager/models/models.dart";

Contract contract({
  String id = "k1",
  String unitId = "u1",
  DateTime? start,
  DateTime? end,
  double rent = 8000,
  ContractStatus status = ContractStatus.active,
}) =>
    Contract(
      id: id,
      unitId: unitId,
      tenantId: "t1",
      startDate: start ?? DateTime(2027, 1, 1),
      endDate: end ?? DateTime(2027, 12, 31),
      monthlyRent: rent,
      status: status,
    );

RentPayment pay(String contractId, double amount, DateTime date) => RentPayment(
    id: "$contractId-$amount-${date.month}",
    contractId: contractId,
    amount: amount,
    date: date);

void main() {
  group("شهور الاستحقاق والمتأخرات", () {
    test("الاستحقاق من شهر البداية لحد الشهر الحالي", () {
      final c = contract();
      expect(dueMonths(c, DateTime(2027, 4, 15)).length, 4);
      expect(contractExpected(c, DateTime(2027, 4, 15)), 32000);
    });

    test("عقد لسه ما بدأش مفيش عليه استحقاق", () {
      final c = contract(start: DateTime(2027, 6, 1));
      expect(dueMonths(c, DateTime(2027, 4, 15)), isEmpty);
      expect(contractBalance(c, [], DateTime(2027, 4, 15)), 0);
    });

    test("الاستحقاق بيقف عند نهاية العقد حتى لو النهاردة بعدها", () {
      final c = contract(end: DateTime(2027, 3, 31));
      expect(dueMonths(c, DateTime(2027, 9, 1)).length, 3);
    });

    test("الباقي بعد دفعات جزئية ومتأخرات الشهور بالأقدم", () {
      final c = contract();
      final payments = [
        pay("k1", 8000, DateTime(2027, 1, 3)),
        pay("k1", 5000, DateTime(2027, 2, 10)),
      ];
      final today = DateTime(2027, 4, 15);
      expect(contractPaid("k1", payments), 13000);
      expect(contractBalance(c, payments, today), 32000 - 13000);
      final unpaid = unpaidMonths(c, payments, today);
      expect(unpaid.map((m) => m.label), ["2/2027", "3/2027", "4/2027"]);
      expect(unpaid.first.remaining, 3000);
      expect(unpaid.last.remaining, 8000);
    });

    test("دفع زيادة ما بيخليش الباقي بالسالب", () {
      final c = contract();
      final payments = [pay("k1", 999999, DateTime(2027, 1, 3))];
      expect(contractBalance(c, payments, DateTime(2027, 4, 15)), 0);
      expect(unpaidMonths(c, payments, DateTime(2027, 4, 15)), isEmpty);
    });

    test("حساب الشهور عبر نهاية السنة", () {
      final c =
          contract(start: DateTime(2026, 11, 1), end: DateTime(2027, 10, 31));
      final months = dueMonths(c, DateTime(2027, 2, 10));
      expect(
          months.map(monthLabel), ["11/2026", "12/2026", "1/2027", "2/2027"]);
    });
  });

  group("تعارض العقود على نفس الوحدة", () {
    test("فترة متداخلة على نفس الوحدة تعارض", () {
      final existing = [contract()];
      final cand = contract(
          id: "k2", start: DateTime(2027, 6, 1), end: DateTime(2028, 5, 31));
      expect(findContractConflict(existing, cand)?.id, "k1");
    });

    test("عقد يبدأ بعد نهاية اللي قبله مش تعارض", () {
      final existing = [contract()];
      final cand = contract(
          id: "k2", start: DateTime(2028, 1, 1), end: DateTime(2028, 12, 31));
      expect(findContractConflict(existing, cand), isNull);
    });

    test("وحدة مختلفة في نفس الفترة مش تعارض", () {
      final existing = [contract()];
      expect(findContractConflict(existing, contract(id: "k2", unitId: "u2")),
          isNull);
    });
  });

  group("الإشغال والتحصيل الشهري", () {
    const units = [
      RentalUnit(id: "u1", name: "101", monthlyRent: 8000),
      RentalUnit(id: "u2", name: "102", monthlyRent: 6500),
      RentalUnit(id: "u3", name: "103", monthlyRent: 7000),
      RentalUnit(id: "u4", name: "104", monthlyRent: 7500),
    ];
    final contracts = [
      contract(id: "k1", unitId: "u1", rent: 8000),
      contract(id: "k2", unitId: "u2", rent: 6500),
      contract(
          id: "k3",
          unitId: "u3",
          status: ContractStatus.ended,
          end: DateTime(2027, 2, 28)),
    ];
    final today = DateTime(2027, 4, 15);

    test("نسبة الإشغال من العقود السارية بس", () {
      expect(occupancyRate(units, contracts, today), 50);
      expect(occupancyRate([], contracts, today), 0);
    });

    test("متوقع ومحصّل الشهر", () {
      final payments = [
        pay("k1", 8000, DateTime(2027, 4, 2)),
        pay("k2", 3000, DateTime(2027, 4, 5)),
        pay("k1", 8000, DateTime(2027, 3, 2)),
      ];
      expect(expectedInMonth(contracts, 2027, 4), 14500);
      expect(collectedInMonth(payments, 2027, 4), 11000);
    });

    test("عقود قربت تنتهي وإجمالي المتأخرات", () {
      final soon = contract(
          id: "k9",
          unitId: "u4",
          start: DateTime(2026, 5, 1),
          end: DateTime(2027, 4, 30));
      expect(
          expiringSoon([...contracts, soon], today).map((c) => c.id), ["k9"]);
      // k1 عليه 4 شهور × 8000، k2 عليه 4 × 6500، المنتهي بره الحساب
      expect(totalArrears(contracts, [], today), 32000 + 26000);
    });
  });

  group("بحث وحفظ", () {
    test("بحث الوحدات وJSON round-trip", () {
      const units = [
        RentalUnit(
            id: "u1", name: "شقة 101", address: "مدينة نصر", monthlyRent: 8000),
        RentalUnit(
            id: "u2", name: "محل", address: "التجمع", monthlyRent: 20000),
      ];
      expect(searchUnits(units, "نصر").single.id, "u1");
      expect(searchUnits(units, "").length, 2);
      final c = contract(status: ContractStatus.ended);
      final back = Contract.fromJson(c.toJson());
      expect(back.status, ContractStatus.ended);
      expect(back.monthlyRent, 8000);
      expect(back.covers(DateTime(2027, 6, 1)), isTrue);
      expect(back.covers(DateTime(2028, 1, 1)), isFalse);
    });
  });
}
