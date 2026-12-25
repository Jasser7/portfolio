import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class TasksScreen extends StatefulWidget {
  final AppState state;
  const TasksScreen({super.key, required this.state});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskFilter filter = TaskFilter.all;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final summary = computeSummary(widget.state.tasks, now);
    final visible = filterTasks(widget.state.tasks, filter, now);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: 'مهام متأخرة',
                      value: '${summary.overdue}',
                      icon: Icons.warning_amber,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'قربت تستحق (أسبوع)',
                      value: '${summary.dueSoon}',
                      icon: Icons.schedule,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'تكلفة سنوية تقديرية',
                      value: formatMoney(summary.yearlyCost),
                      icon: Icons.payments,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<TaskFilter>(
                segments: const [
                  ButtonSegment(value: TaskFilter.all, label: Text('الكل')),
                  ButtonSegment(
                      value: TaskFilter.overdue, label: Text('متأخر')),
                  ButtonSegment(
                      value: TaskFilter.upcoming, label: Text('قادم')),
                ],
                selected: {filter},
                onSelectionChanged: (s) => setState(() => filter = s.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? EmptyState(
                  icon: Icons.home_repair_service_outlined,
                  message: filter == TaskFilter.overdue
                      ? 'مفيش مهام متأخرة. البيت تمام 👌'
                      : 'مفيش مهام هنا.\nضيف مهمة صيانة من زر + تحت.')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: visible.length,
                  itemBuilder: (context, i) =>
                      _TaskTile(state: widget.state, task: visible[i]),
                ),
        ),
      ],
    );
  }
}

class _TaskTile extends StatelessWidget {
  final AppState state;
  final MaintenanceTask task;
  const _TaskTile({required this.state, required this.task});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = task.daysUntilDue(now);
    final overdue = task.isOverdue(now);
    final scheme = Theme.of(context).colorScheme;
    final priorityColor = switch (task.priority) {
      Priority.high => scheme.error,
      Priority.medium => Colors.orange,
      Priority.low => scheme.primary,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              overdue ? scheme.errorContainer : scheme.primaryContainer,
          child: Icon(
            overdue ? Icons.warning_amber : Icons.build,
            color:
                overdue ? scheme.onErrorContainer : scheme.onPrimaryContainer,
          ),
        ),
        title: Row(
          children: [
            Flexible(child: Text(task.title)),
            if (task.isSample) ...[
              const SizedBox(width: 8),
              const Chip(
                label: Text('بيانات مثال'),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${task.area} • ${intervalLabel(task.intervalDays)} • أولوية ${task.priority.label}\n'
          'آخر مرة: ${formatDate(task.lastDone)} — اللي جاية: ${formatDate(task.nextDue)} (${dueLabel(days)})'
          '${task.estimatedCost > 0 ? '\nتكلفة تقديرية: ${formatMoney(task.estimatedCost)}' : ''}',
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.flag, color: priorityColor, size: 18),
            IconButton(
              tooltip: 'اتعملت — إعادة جدولة',
              icon: const Icon(Icons.check_circle_outline),
              onPressed: () => state.completeTask(task.id),
            ),
            IconButton(
              tooltip: 'حذف',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDelete(context, task.title)) {
                  state.deleteTask(task.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAddTask(BuildContext context, AppState state) async {
  final titleCtrl = TextEditingController();
  final intervalCtrl = TextEditingController(text: '30');
  final costCtrl = TextEditingController(text: '0');
  var area = maintenanceAreas.first;
  var priority = Priority.medium;
  var lastDone = DateTime.now();
  final formKey = GlobalKey<FormState>();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('مهمة صيانة جديدة',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'المهمة'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'اكتب المهمة' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: area,
                        decoration: const InputDecoration(labelText: 'المكان'),
                        items: maintenanceAreas
                            .map((a) =>
                                DropdownMenuItem(value: a, child: Text(a)))
                            .toList(),
                        onChanged: (v) => setSheetState(() => area = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<Priority>(
                        initialValue: priority,
                        decoration:
                            const InputDecoration(labelText: 'الأولوية'),
                        items: Priority.values
                            .map((p) => DropdownMenuItem(
                                value: p, child: Text(p.label)))
                            .toList(),
                        onChanged: (v) => setSheetState(() => priority = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: intervalCtrl,
                        decoration:
                            const InputDecoration(labelText: 'بتتكرر كل (يوم)'),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return (n == null || n <= 0)
                              ? 'اكتب عدد أيام صحيح'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: costCtrl,
                        decoration: const InputDecoration(
                            labelText: 'تكلفة تقديرية (ج.م)'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: (v) {
                          final n = double.tryParse(v ?? '');
                          return (n == null || n < 0)
                              ? 'اكتب تكلفة صحيحة'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today),
                  label: Text('آخر مرة اتعملت: ${formatDate(lastDone)}'),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: lastDone,
                      firstDate: DateTime.now()
                          .subtract(const Duration(days: 365 * 2)),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setSheetState(() => lastDone = picked);
                    }
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    state.addTask(MaintenanceTask(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: titleCtrl.text.trim(),
                      area: area,
                      intervalDays: int.parse(intervalCtrl.text),
                      lastDone: lastDone,
                      priority: priority,
                      estimatedCost: double.parse(costCtrl.text),
                    ));
                    Navigator.pop(context);
                  },
                  child: const Text('إضافة'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
