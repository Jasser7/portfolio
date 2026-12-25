/// Domain models for صيانة بيتي. Pure Dart so scheduling logic can be
/// unit-tested without pumping the app.

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

enum Priority { low, medium, high }

extension PriorityLabel on Priority {
  String get label => switch (this) {
        Priority.low => 'منخفضة',
        Priority.medium => 'متوسطة',
        Priority.high => 'عالية',
      };
}

const maintenanceAreas = [
  'مطبخ',
  'حمام',
  'تكييف',
  'كهربا',
  'سباكة',
  'أجهزة',
  'عام',
];

class MaintenanceTask {
  final String id;
  String title;
  String area;
  int intervalDays; // repeat every N days
  DateTime lastDone;
  Priority priority;
  double estimatedCost; // EGP per time
  bool isSample;

  MaintenanceTask({
    required this.id,
    required this.title,
    required this.area,
    required this.intervalDays,
    required this.lastDone,
    this.priority = Priority.medium,
    this.estimatedCost = 0,
    this.isSample = false,
  });

  DateTime get nextDue => dayOnly(lastDone).add(Duration(days: intervalDays));

  /// Days until due (0 = today, negative = overdue).
  int daysUntilDue(DateTime now) => nextDue.difference(dayOnly(now)).inDays;

  bool isOverdue(DateTime now) => daysUntilDue(now) < 0;
  bool isDueSoon(DateTime now, {int windowDays = 7}) {
    final d = daysUntilDue(now);
    return d >= 0 && d <= windowDays;
  }

  /// Mark done today: the next due date is rescheduled from today.
  void markDone(DateTime now) => lastDone = dayOnly(now);

  /// Estimated yearly cost if done on schedule.
  double get yearlyCost =>
      intervalDays <= 0 ? 0 : estimatedCost * 365 / intervalDays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'area': area,
        'intervalDays': intervalDays,
        'lastDone': lastDone.toIso8601String(),
        'priority': priority.name,
        'estimatedCost': estimatedCost,
        'isSample': isSample,
      };

  factory MaintenanceTask.fromJson(Map<String, dynamic> j) => MaintenanceTask(
        id: j['id'] as String,
        title: j['title'] as String,
        area: j['area'] as String,
        intervalDays: (j['intervalDays'] as num).toInt(),
        lastDone: DateTime.parse(j['lastDone'] as String),
        priority: Priority.values.firstWhere(
          (p) => p.name == j['priority'],
          orElse: () => Priority.medium,
        ),
        estimatedCost: (j['estimatedCost'] as num?)?.toDouble() ?? 0,
        isSample: (j['isSample'] as bool?) ?? false,
      );
}

enum TaskFilter { all, overdue, upcoming }

/// Tasks matching [filter], most urgent first (earliest due, then priority).
List<MaintenanceTask> filterTasks(
    List<MaintenanceTask> tasks, TaskFilter filter, DateTime now) {
  final result = tasks.where((t) {
    return switch (filter) {
      TaskFilter.all => true,
      TaskFilter.overdue => t.isOverdue(now),
      TaskFilter.upcoming => !t.isOverdue(now),
    };
  }).toList()
    ..sort((a, b) {
      final byDue = a.nextDue.compareTo(b.nextDue);
      if (byDue != 0) return byDue;
      return b.priority.index.compareTo(a.priority.index);
    });
  return result;
}

class MaintenanceSummary {
  final int total;
  final int overdue;
  final int dueSoon;
  final double yearlyCost;
  const MaintenanceSummary(
      this.total, this.overdue, this.dueSoon, this.yearlyCost);
}

MaintenanceSummary computeSummary(List<MaintenanceTask> tasks, DateTime now) {
  var overdue = 0;
  var dueSoon = 0;
  var yearly = 0.0;
  for (final t in tasks) {
    if (t.isOverdue(now)) overdue++;
    if (t.isDueSoon(now)) dueSoon++;
    yearly += t.yearlyCost;
  }
  return MaintenanceSummary(tasks.length, overdue, dueSoon, yearly);
}

String formatMoney(double v) =>
    '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)} ج.م';

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

String dueLabel(int days) {
  if (days < 0) return 'متأخرة ${-days} يوم';
  if (days == 0) return 'مستحقة النهاردة';
  if (days == 1) return 'بكرة';
  return 'بعد $days يوم';
}

String intervalLabel(int days) {
  if (days == 7) return 'كل أسبوع';
  if (days == 30) return 'كل شهر';
  if (days == 90) return 'كل ٣ شهور';
  if (days == 180) return 'كل ٦ شهور';
  if (days == 365) return 'كل سنة';
  return 'كل $days يوم';
}
