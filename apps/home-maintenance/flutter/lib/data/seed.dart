import '../models/models.dart';

/// Sample tasks, clearly labelled «بيانات مثال» in the UI. Last-done dates
/// are relative to today so overdue/upcoming states both show.
List<MaintenanceTask> seedTasks(DateTime now) {
  DateTime daysAgo(int d) => DateTime(now.year, now.month, now.day - d);
  return [
    MaintenanceTask(
      id: 'sample-1',
      title: 'تنضيف فلتر التكييف (مثال)',
      area: 'تكييف',
      intervalDays: 30,
      lastDone: daysAgo(38), // overdue
      priority: Priority.high,
      estimatedCost: 0,
      isSample: true,
    ),
    MaintenanceTask(
      id: 'sample-2',
      title: 'تغيير فلتر المياه (مثال)',
      area: 'مطبخ',
      intervalDays: 90,
      lastDone: daysAgo(85), // due in 5 days
      priority: Priority.medium,
      estimatedCost: 250,
      isSample: true,
    ),
    MaintenanceTask(
      id: 'sample-3',
      title: 'مراجعة سخان المياه (مثال)',
      area: 'حمام',
      intervalDays: 180,
      lastDone: daysAgo(60),
      priority: Priority.high,
      estimatedCost: 400,
      isSample: true,
    ),
    MaintenanceTask(
      id: 'sample-4',
      title: 'تشحيم مفصلات الأبواب (مثال)',
      area: 'عام',
      intervalDays: 365,
      lastDone: daysAgo(100),
      priority: Priority.low,
      estimatedCost: 50,
      isSample: true,
    ),
  ];
}
