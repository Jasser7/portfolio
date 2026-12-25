import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ExpensesScreen extends StatelessWidget {
  final AppState state;
  const ExpensesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'إجمالي المصروفات',
                  value: formatMoney(totalSpent(state.expenses)),
                  icon: Icons.receipt_long,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'عدد الأعضاء',
                  value: '${state.members.length}',
                  icon: Icons.group,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: state.expenses.isEmpty
              ? const EmptyState(
                  icon: Icons.group_outlined,
                  message: 'مفيش مصروفات لسه.\nضيف أول مصروف من زر + تحت.')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.expenses.length,
                  itemBuilder: (context, i) {
                    final e = state.expenses[i];
                    final names =
                        e.participantIds.map(state.memberName).join('، ');
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.primaryContainer,
                          child: const Icon(Icons.payments),
                        ),
                        title: Row(
                          children: [
                            Flexible(child: Text(e.title)),
                            if (e.isSample) ...[
                              const SizedBox(width: 8),
                              const Chip(
                                label: Text('بيانات مثال'),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${formatMoney(e.amount)} — دفعها ${state.memberName(e.payerId)}\n'
                          'على: $names (نصيب الفرد ${formatMoney(e.share)})\n'
                          '${formatDate(e.date)}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: 'حذف',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await confirmDelete(context, e.title)) {
                              state.deleteExpense(e.id);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

Future<void> showAddExpense(BuildContext context, AppState state) async {
  if (state.members.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ضيف أعضاء الأول من تبويب الأعضاء.')),
    );
    return;
  }
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  var payerId = state.members.first.id;
  final participants = state.members.map((m) => m.id).toSet();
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
                Text('مصروف جديد',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'العنوان'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'اكتب العنوان' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  decoration: const InputDecoration(labelText: 'المبلغ (ج.م)'),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final p = double.tryParse(v ?? '');
                    return (p == null || p <= 0) ? 'اكتب مبلغ صحيح' : null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: payerId,
                  decoration: const InputDecoration(labelText: 'مين دفع؟'),
                  items: state.members
                      .map((m) =>
                          DropdownMenuItem(value: m.id, child: Text(m.name)))
                      .toList(),
                  onChanged: (v) => setSheetState(() => payerId = v!),
                ),
                const SizedBox(height: 8),
                const Text('المصروف على مين؟ (تقسيم بالتساوي)'),
                ...state.members.map(
                  (m) => CheckboxListTile(
                    title: Text(m.name),
                    value: participants.contains(m.id),
                    onChanged: (checked) => setSheetState(() {
                      if (checked ?? false) {
                        participants.add(m.id);
                      } else {
                        participants.remove(m.id);
                      }
                    }),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    if (participants.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('اختار مشارك واحد على الأقل.')),
                      );
                      return;
                    }
                    state.addExpense(GroupExpense(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: titleCtrl.text.trim(),
                      amount: double.parse(amountCtrl.text),
                      payerId: payerId,
                      participantIds: participants.toList(),
                      date: DateTime.now(),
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
