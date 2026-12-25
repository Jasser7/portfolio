import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class SubscriptionsScreen extends StatefulWidget {
  final AppState state;
  const SubscriptionsScreen({super.key, required this.state});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final totals = computeTotals(widget.state.subscriptions, now);
    final visible = filterSubscriptions(widget.state.subscriptions, query);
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
                      label: 'إجمالي شهري مكافئ',
                      value: formatMoney(totals.monthly),
                      icon: Icons.calendar_month,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'إجمالي سنوي',
                      value: formatMoney(totals.yearly),
                      icon: Icons.event_repeat,
                    ),
                  ),
                ],
              ),
              if (totals.renewingSoon > 0) ...[
                const SizedBox(height: 12),
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: ListTile(
                    leading: const Icon(Icons.notifications_active),
                    title: Text(
                        '${totals.renewingSoon} اشتراك قرب يتجدد (خلال أسبوع)'),
                    subtitle: const Text('راجعهم قبل ما يتخصم منك على طول.'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'ابحث بالاسم أو الفئة…',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? const EmptyState(
                  icon: Icons.subscriptions_outlined,
                  message: 'مفيش اشتراكات مطابقة.\nضيف أول اشتراك من زر + تحت.')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: visible.length,
                  itemBuilder: (context, i) =>
                      _SubscriptionTile(state: widget.state, sub: visible[i]),
                ),
        ),
      ],
    );
  }
}

class _SubscriptionTile extends StatelessWidget {
  final AppState state;
  final Subscription sub;
  const _SubscriptionTile({required this.state, required this.sub});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = sub.daysUntilRenewal(now);
    final soon = sub.renewsSoon(now);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          child: Icon(Icons.subscriptions, color: scheme.onPrimaryContainer),
        ),
        title: Row(
          children: [
            Flexible(child: Text(sub.name)),
            if (sub.isSample) ...[
              const SizedBox(width: 8),
              const Chip(
                label: Text('بيانات مثال'),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${sub.category} • ${formatMoney(sub.price)} / ${sub.cycle.label}\n'
          'التجديد: ${formatDate(sub.renewalDate)} — ${renewalLabel(days)}',
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (soon)
              Icon(Icons.warning_amber, color: scheme.error)
            else
              const SizedBox(width: 24),
            IconButton(
              tooltip: 'اتجدد — رحّل الموعد',
              icon: const Icon(Icons.event_repeat),
              onPressed: () => state.markRenewed(sub.id),
            ),
            IconButton(
              tooltip: 'حذف',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDelete(context, sub.name)) {
                  state.deleteSubscription(sub.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAddSubscription(BuildContext context, AppState state) async {
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  var cycle = BillingCycle.monthly;
  var category = subscriptionCategories.first;
  var renewal = DateTime.now().add(const Duration(days: 30));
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اشتراك جديد',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'الاسم'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'اكتب الاسم' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priceCtrl,
                decoration: const InputDecoration(labelText: 'السعر (ج.م)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final p = double.tryParse(v ?? '');
                  return (p == null || p <= 0) ? 'اكتب سعر صحيح' : null;
                },
              ),
              const SizedBox(height: 12),
              SegmentedButton<BillingCycle>(
                segments: const [
                  ButtonSegment(
                      value: BillingCycle.monthly, label: Text('شهري')),
                  ButtonSegment(
                      value: BillingCycle.yearly, label: Text('سنوي')),
                ],
                selected: {cycle},
                onSelectionChanged: (s) => setSheetState(() => cycle = s.first),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'الفئة'),
                items: subscriptionCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setSheetState(() => category = v!),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text('تاريخ التجديد: ${formatDate(renewal)}'),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: renewal,
                    firstDate:
                        DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                  );
                  if (picked != null) {
                    setSheetState(() => renewal = picked);
                  }
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  state.addSubscription(Subscription(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    name: nameCtrl.text.trim(),
                    price: double.parse(priceCtrl.text),
                    cycle: cycle,
                    renewalDate: renewal,
                    category: category,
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
  );
}
