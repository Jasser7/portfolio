import '../models/models.dart';

/// Sample subscriptions, clearly labelled «بيانات مثال» in the UI.
/// Renewal dates are relative to today so the near-renewal alert shows.
List<Subscription> seedSubscriptions(DateTime now) {
  DateTime inDays(int d) => DateTime(now.year, now.month, now.day + d);
  return [
    Subscription(
      id: 'sample-1',
      name: 'نتفليكس (مثال)',
      price: 170,
      cycle: BillingCycle.monthly,
      renewalDate: inDays(3),
      category: 'ترفيه',
      isSample: true,
    ),
    Subscription(
      id: 'sample-2',
      name: 'سبوتيفاي (مثال)',
      price: 60,
      cycle: BillingCycle.monthly,
      renewalDate: inDays(12),
      category: 'موسيقى',
      isSample: true,
    ),
    Subscription(
      id: 'sample-3',
      name: 'تخزين سحابي (مثال)',
      price: 600,
      cycle: BillingCycle.yearly,
      renewalDate: inDays(40),
      category: 'تخزين سحابي',
      isSample: true,
    ),
    Subscription(
      id: 'sample-4',
      name: 'جيم (مثال)',
      price: 3000,
      cycle: BillingCycle.yearly,
      renewalDate: inDays(6),
      category: 'رياضة',
      isSample: true,
    ),
  ];
}
