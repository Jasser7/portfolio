import 'package:flutter_test/flutter_test.dart';
import 'package:group_expenses/models/models.dart';

void main() {
  final members = [
    Member(id: 'a', name: 'أحمد'),
    Member(id: 'b', name: 'سارة'),
    Member(id: 'c', name: 'عمر'),
    Member(id: 'd', name: 'منى'),
  ];

  GroupExpense exp(
          String id, double amount, String payer, List<String> participants) =>
      GroupExpense(
        id: id,
        title: 'مصروف',
        amount: amount,
        payerId: payer,
        participantIds: participants,
        date: DateTime(2026, 12, 25),
      );

  test('balances: payer is owed, participants owe their share, sum is zero',
      () {
    final balances = computeBalances(members, [
      exp('1', 800, 'a', ['a', 'b', 'c', 'd']), // 200 each
    ]);
    expect(balances['a'], 600);
    expect(balances['b'], -200);
    expect(balances['c'], -200);
    expect(balances['d'], -200);
    expect(balances.values.fold(0.0, (s, v) => s + v), closeTo(0, 0.001));
  });

  test('balances combine multiple expenses with different participants', () {
    final balances = computeBalances(members, [
      exp('1', 800, 'a', ['a', 'b', 'c', 'd']), // a +600, others -200
      exp('2', 150, 'b', ['a', 'b', 'c']), // 50 each: b +100, a/c -50
    ]);
    expect(balances['a'], 550);
    expect(balances['b'], -100);
    expect(balances['c'], -250);
    expect(balances['d'], -200);
  });

  test('settlements clear everyone with at most members-1 transfers', () {
    final balances = {'a': 550.0, 'b': -100.0, 'c': -250.0, 'd': -200.0};
    final settlements = computeSettlements(balances);
    expect(settlements.length, lessThanOrEqualTo(3));
    // Applying the settlements must zero every balance.
    final after = Map<String, double>.from(balances);
    for (final s in settlements) {
      after[s.fromId] = after[s.fromId]! + s.amount;
      after[s.toId] = after[s.toId]! - s.amount;
    }
    for (final v in after.values) {
      expect(v, closeTo(0, 0.01));
    }
    // Total moved equals total debt.
    expect(settlements.fold(0.0, (sum, s) => sum + s.amount), 550);
  });

  test('no settlements when everyone is already settled', () {
    expect(computeSettlements({'a': 0.0, 'b': 0.0}), isEmpty);
    final balances = computeBalances(members, [
      exp('1', 400, 'a', ['a', 'b', 'c', 'd']),
      exp('2', 400, 'b', ['a', 'b', 'c', 'd']),
      exp('3', 400, 'c', ['a', 'b', 'c', 'd']),
      exp('4', 400, 'd', ['a', 'b', 'c', 'd']),
    ]);
    expect(computeSettlements(balances), isEmpty);
  });

  test('expense JSON round-trip', () {
    final original = exp('9', 123.5, 'b', ['a', 'b'])..isSample = true;
    final restored = GroupExpense.fromJson(original.toJson());
    expect(restored.amount, 123.5);
    expect(restored.payerId, 'b');
    expect(restored.participantIds, ['a', 'b']);
    expect(restored.isSample, isTrue);
  });
}
