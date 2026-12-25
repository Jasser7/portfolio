import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'plants_screen.dart';

class TodayScreen extends StatelessWidget {
  final AppState state;
  const TodayScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final due = state.dueToday;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('عناية النهاردة',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            StatCard(
                icon: Icons.eco,
                label: 'نباتات عندك',
                value: '${state.plants.length}'),
            StatCard(
                icon: Icons.water_drop,
                label: 'محتاجة ري دلوقتي',
                value: '${state.dueWaterCount}'),
            StatCard(
                icon: Icons.compost,
                label: 'محتاجة تسميد دلوقتي',
                value: '${state.dueFertilizeCount}'),
            StatCard(
                icon: Icons.favorite,
                label: 'مرات عناية آخر ٧ أيام',
                value: '${state.careThisWeek}'),
          ],
        ),
        const SizedBox(height: 20),
        Text('محتاجة عناية النهاردة',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (due.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle),
              title: Text('كله تمام — مفيش نبات محتاج عناية النهاردة'),
            ),
          )
        else
          for (final plant in due)
            PlantCard(state: state, plant: plant, now: now),
      ],
    );
  }
}
