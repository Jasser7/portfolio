import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class HistoryScreen extends StatelessWidget {
  final AppState state;
  const HistoryScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final log = state.sortedLog;
    if (log.isEmpty) {
      return const EmptyState(
          icon: Icons.history, message: 'لسه مفيش سجل عناية');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: log.length,
      itemBuilder: (context, i) {
        final entry = log[i];
        final isWater = entry.type == 'ري';
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(isWater ? Icons.water_drop : Icons.compost),
            ),
            title: Text('${entry.type} — ${entry.plantName}'),
            subtitle: Text(formatDate(entry.date)),
          ),
        );
      },
    );
  }
}
