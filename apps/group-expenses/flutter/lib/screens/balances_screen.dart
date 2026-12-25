import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class BalancesScreen extends StatelessWidget {
  final AppState state;
  const BalancesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.members.isEmpty) {
      return const EmptyState(
          icon: Icons.group_outlined, message: 'ضيف أعضاء الأول.');
    }
    final balances = computeBalances(state.members, state.expenses);
    final settlements = computeSettlements(balances);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('الأرصدة', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ...state.members.map((m) {
          final balance = balances[m.id] ?? 0;
          final settled = balance.abs() < 0.01;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(child: Text(m.name.characters.first)),
              title: Text(m.name),
              subtitle: Text(settled
                  ? 'خالص — مفيش عليه ولا ليه'
                  : balance > 0
                      ? 'ليه ${formatMoney(balance)}'
                      : 'عليه ${formatMoney(-balance)}'),
              trailing: Icon(
                settled
                    ? Icons.check_circle
                    : balance > 0
                        ? Icons.arrow_circle_down
                        : Icons.arrow_circle_up,
                color: settled
                    ? scheme.primary
                    : balance > 0
                        ? Colors.green
                        : scheme.error,
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        Text('التسويات المقترحة (أقل عدد تحويلات)',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (settlements.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.celebration),
              title: Text('كله خالص! مفيش تحويلات مطلوبة.'),
            ),
          )
        else
          ...settlements.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.swap_horiz),
                title: Text(
                    '${state.memberName(s.fromId)} يدفع لـ ${state.memberName(s.toId)}'),
                trailing: Text(formatMoney(s.amount),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ),
      ],
    );
  }
}
