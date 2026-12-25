/// Domain models for اشتراكاتي. Pure Dart so they can be unit-tested
/// without pumping the app.

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

enum BillingCycle { monthly, yearly }

extension BillingCycleLabel on BillingCycle {
  String get label => this == BillingCycle.monthly ? 'شهري' : 'سنوي';
}

const subscriptionCategories = [
  'ترفيه',
  'موسيقى',
  'برامج',
  'تخزين سحابي',
  'رياضة',
  'تعليم',
  'أخرى',
];

class Subscription {
  final String id;
  String name;
  double price; // in EGP, per cycle
  BillingCycle cycle;
  DateTime renewalDate; // next renewal
  String category;
  bool isSample; // seeded demo data, labelled in the UI

  Subscription({
    required this.id,
    required this.name,
    required this.price,
    required this.cycle,
    required this.renewalDate,
    required this.category,
    this.isSample = false,
  });

  /// What this subscription effectively costs per month.
  double get monthlyEquivalent =>
      cycle == BillingCycle.monthly ? price : price / 12;

  /// What this subscription effectively costs per year.
  double get yearlyEquivalent =>
      cycle == BillingCycle.yearly ? price : price * 12;

  /// Days until renewal (0 = today, negative = overdue).
  int daysUntilRenewal(DateTime now) =>
      dayOnly(renewalDate).difference(dayOnly(now)).inDays;

  /// Renewal is near when it is within [windowDays] (or already passed).
  bool renewsSoon(DateTime now, {int windowDays = 7}) =>
      daysUntilRenewal(now) <= windowDays;

  /// Move the renewal date one cycle forward (after it renews).
  void advanceRenewal() {
    renewalDate = cycle == BillingCycle.monthly
        ? DateTime(renewalDate.year, renewalDate.month + 1, renewalDate.day)
        : DateTime(renewalDate.year + 1, renewalDate.month, renewalDate.day);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'cycle': cycle.name,
        'renewalDate': renewalDate.toIso8601String(),
        'category': category,
        'isSample': isSample,
      };

  factory Subscription.fromJson(Map<String, dynamic> j) => Subscription(
        id: j['id'] as String,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        cycle: BillingCycle.values.firstWhere(
          (c) => c.name == j['cycle'],
          orElse: () => BillingCycle.monthly,
        ),
        renewalDate: DateTime.parse(j['renewalDate'] as String),
        category: j['category'] as String,
        isSample: (j['isSample'] as bool?) ?? false,
      );
}

class SubscriptionTotals {
  final double monthly;
  final double yearly;
  final int count;
  final int renewingSoon;
  const SubscriptionTotals(
      this.monthly, this.yearly, this.count, this.renewingSoon);
}

SubscriptionTotals computeTotals(List<Subscription> subs, DateTime now) {
  var monthly = 0.0;
  var yearly = 0.0;
  var soon = 0;
  for (final s in subs) {
    monthly += s.monthlyEquivalent;
    yearly += s.yearlyEquivalent;
    if (s.renewsSoon(now)) soon++;
  }
  return SubscriptionTotals(monthly, yearly, subs.length, soon);
}

/// Subscriptions matching [query] (name or category), soonest renewal first.
List<Subscription> filterSubscriptions(List<Subscription> subs, String query) {
  final q = query.trim();
  final result = subs
      .where((s) => q.isEmpty || s.name.contains(q) || s.category.contains(q))
      .toList()
    ..sort((a, b) => a.renewalDate.compareTo(b.renewalDate));
  return result;
}

String formatMoney(double v) =>
    '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)} ج.م';

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

String renewalLabel(int days) {
  if (days < 0) return 'فات التجديد من ${-days} يوم';
  if (days == 0) return 'بيتجدد النهاردة';
  if (days == 1) return 'بيتجدد بكرة';
  return 'بيتجدد بعد $days يوم';
}
