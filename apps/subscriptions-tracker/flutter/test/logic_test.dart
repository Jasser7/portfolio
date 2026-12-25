import 'package:flutter_test/flutter_test.dart';
import 'package:subscriptions_tracker/models/models.dart';

void main() {
  final now = DateTime(2026, 12, 25);

  Subscription sub(String id, double price, BillingCycle cycle, int inDays,
          {String name = 'خدمة', String category = 'ترفيه'}) =>
      Subscription(
        id: id,
        name: name,
        price: price,
        cycle: cycle,
        renewalDate: now.add(Duration(days: inDays)),
        category: category,
      );

  test('monthly/yearly equivalents convert between cycles', () {
    final yearly = sub('1', 1200, BillingCycle.yearly, 30);
    expect(yearly.monthlyEquivalent, 100);
    expect(yearly.yearlyEquivalent, 1200);
    final monthly = sub('2', 150, BillingCycle.monthly, 30);
    expect(monthly.monthlyEquivalent, 150);
    expect(monthly.yearlyEquivalent, 1800);
  });

  test('totals sum equivalents and count near renewals', () {
    final totals = computeTotals([
      sub('1', 170, BillingCycle.monthly, 3), // soon
      sub('2', 600, BillingCycle.yearly, 40),
      sub('3', 60, BillingCycle.monthly, -2), // overdue = soon
    ], now);
    expect(totals.count, 3);
    expect(totals.monthly, 170 + 50 + 60);
    expect(totals.yearly, 170 * 12 + 600 + 60 * 12);
    expect(totals.renewingSoon, 2);
  });

  test('advanceRenewal moves one cycle forward', () {
    final monthly = Subscription(
      id: '1',
      name: 'أ',
      price: 10,
      cycle: BillingCycle.monthly,
      renewalDate: DateTime(2026, 12, 15),
      category: 'أخرى',
    );
    monthly.advanceRenewal();
    expect(monthly.renewalDate, DateTime(2027, 1, 15));

    final yearly = Subscription(
      id: '2',
      name: 'ب',
      price: 10,
      cycle: BillingCycle.yearly,
      renewalDate: DateTime(2026, 12, 15),
      category: 'أخرى',
    );
    yearly.advanceRenewal();
    expect(yearly.renewalDate, DateTime(2027, 12, 15));
  });

  test('filter searches name/category and sorts by renewal date', () {
    final subs = [
      sub('1', 10, BillingCycle.monthly, 20, name: 'نتفليكس'),
      sub('2', 10, BillingCycle.monthly, 5,
          name: 'سبوتيفاي', category: 'موسيقى'),
      sub('3', 10, BillingCycle.monthly, 1, name: 'شاهد'),
    ];
    expect(filterSubscriptions(subs, '').map((s) => s.id), ['3', '2', '1']);
    expect(filterSubscriptions(subs, 'موسيقى').single.id, '2');
    expect(filterSubscriptions(subs, 'نتف').single.id, '1');
    expect(filterSubscriptions(subs, 'مش موجود'), isEmpty);
  });

  test('JSON round-trip keeps fields including sample flag', () {
    final original = sub('9', 99.5, BillingCycle.yearly, 10)..isSample = true;
    final restored = Subscription.fromJson(original.toJson());
    expect(restored.name, original.name);
    expect(restored.price, 99.5);
    expect(restored.cycle, BillingCycle.yearly);
    expect(restored.isSample, isTrue);
    expect(restored.renewalDate, original.renewalDate);
  });
}
