import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance/models/models.dart';

void main() {
  final now = DateTime(2026, 12, 25);

  MaintenanceTask task(String id, int interval, int doneDaysAgo,
          {Priority priority = Priority.medium, double cost = 0}) =>
      MaintenanceTask(
        id: id,
        title: 'مهمة $id',
        area: 'عام',
        intervalDays: interval,
        lastDone: now.subtract(Duration(days: doneDaysAgo)),
        priority: priority,
        estimatedCost: cost,
      );

  test('next due = last done + interval; overdue and due-soon detection', () {
    final overdue = task('1', 30, 38);
    expect(overdue.nextDue, now.subtract(const Duration(days: 8)));
    expect(overdue.isOverdue(now), isTrue);
    expect(overdue.daysUntilDue(now), -8);

    final soon = task('2', 90, 85);
    expect(soon.daysUntilDue(now), 5);
    expect(soon.isOverdue(now), isFalse);
    expect(soon.isDueSoon(now), isTrue);

    final later = task('3', 365, 100);
    expect(later.isDueSoon(now), isFalse);
  });

  test('completing a task reschedules it from today', () {
    final t = task('1', 30, 38);
    expect(t.isOverdue(now), isTrue);
    t.markDone(now);
    expect(t.lastDone, now);
    expect(t.nextDue, now.add(const Duration(days: 30)));
    expect(t.isOverdue(now), isFalse);
  });

  test('filter overdue/upcoming and urgent-first ordering', () {
    final tasks = [
      task('later', 365, 100),
      task('overdue-new', 30, 32),
      task('overdue-old', 30, 60),
      task('soon', 90, 85),
    ];
    expect(filterTasks(tasks, TaskFilter.overdue, now).map((t) => t.id),
        ['overdue-old', 'overdue-new']);
    expect(filterTasks(tasks, TaskFilter.upcoming, now).map((t) => t.id),
        ['soon', 'later']);
    expect(filterTasks(tasks, TaskFilter.all, now).first.id, 'overdue-old');
  });

  test('summary counts and yearly cost estimate', () {
    final summary = computeSummary([
      task('1', 30, 38, cost: 0), // overdue
      task('2', 90, 85, cost: 250), // due soon
      task('3', 365, 100, cost: 365), // yearly cost 365
    ], now);
    expect(summary.total, 3);
    expect(summary.overdue, 1);
    expect(summary.dueSoon, 1);
    // 250 * 365/90 + 365
    expect(summary.yearlyCost, closeTo(250 * 365 / 90 + 365, 0.001));
  });

  test('JSON round-trip keeps priority and sample flag', () {
    final original = task('9', 45, 10, priority: Priority.high, cost: 120)
      ..isSample = true;
    final restored = MaintenanceTask.fromJson(original.toJson());
    expect(restored.intervalDays, 45);
    expect(restored.priority, Priority.high);
    expect(restored.estimatedCost, 120);
    expect(restored.isSample, isTrue);
    expect(restored.lastDone, original.lastDone);
  });
}
