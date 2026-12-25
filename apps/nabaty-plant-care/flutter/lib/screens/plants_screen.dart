import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class PlantCard extends StatelessWidget {
  final AppState state;
  final Plant plant;
  final DateTime now;
  const PlantCard(
      {super.key, required this.state, required this.plant, required this.now});

  @override
  Widget build(BuildContext context) {
    final waterDays = plant.daysUntilWatering(now);
    final fertDays = plant.daysUntilFertilizing(now);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.local_florist)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plant.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text('${plant.species} · ${plant.location}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showPlantForm(context, state, plant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.water_drop, size: 18),
                  label: Text(
                      'الري الجاي: ${dueLabel(waterDays)} (${formatDate(plant.nextWatering)})'),
                ),
                Chip(
                  avatar: const Icon(Icons.compost, size: 18),
                  label: Text(
                      'التسميد الجاي: ${dueLabel(fertDays)} (${formatDate(plant.nextFertilizing)})'),
                ),
              ],
            ),
            if (plant.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(plant.notes, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      state.markWatered(plant);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('اتسجل ري ${plant.name}')),
                      );
                    },
                    icon: const Icon(Icons.water_drop),
                    label: const Text('سقيتها'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      state.markFertilized(plant);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('اتسجل تسميد ${plant.name}')),
                      );
                    },
                    icon: const Icon(Icons.compost),
                    label: const Text('سمّدتها'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PlantsScreen extends StatefulWidget {
  final AppState state;
  const PlantsScreen({super.key, required this.state});

  @override
  State<PlantsScreen> createState() => _PlantsScreenState();
}

class _PlantsScreenState extends State<PlantsScreen> {
  String query = '';
  String filter = 'الكل';

  List<Plant> get filtered {
    final now = DateTime.now();
    final list = widget.state.plants.where((p) {
      final matchesFilter = filter == 'الكل' ||
          (filter == 'محتاجة ري' && p.needsWater(now)) ||
          (filter == 'محتاجة تسميد' && p.needsFertilizer(now)) ||
          p.location.contains(filter);
      final q = query.trim();
      final matchesQuery = q.isEmpty ||
          p.name.contains(q) ||
          p.species.contains(q) ||
          p.location.contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
    list.sort(
        (a, b) => a.daysUntilWatering(now).compareTo(b.daysUntilWatering(now)));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final list = filtered;
    final now = DateTime.now();
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'دوّر بالاسم أو النوع أو المكان',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final f in ['الكل', 'محتاجة ري', 'محتاجة تسميد'])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      label: Text(f),
                      selected: filter == f,
                      onSelected: (_) => setState(() => filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.eco, message: 'مفيش نباتات مطابقة للبحث')
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (context, i) => PlantCard(
                        state: widget.state, plant: list[i], now: now),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showPlantForm(context, widget.state, null),
        icon: const Icon(Icons.add),
        label: const Text('نبات جديد'),
      ),
    );
  }
}

Future<void> showPlantForm(
    BuildContext context, AppState state, Plant? existing) async {
  final name = TextEditingController(text: existing?.name ?? '');
  final species = TextEditingController(text: existing?.species ?? '');
  final location = TextEditingController(text: existing?.location ?? '');
  final waterEvery = TextEditingController(
      text: existing?.waterIntervalDays.toString() ?? '7');
  final fertEvery = TextEditingController(
      text: existing?.fertilizeIntervalDays.toString() ?? '30');
  final notes = TextEditingController(text: existing?.notes ?? '');

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existing == null ? 'نبات جديد' : 'تعديل نبات',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'اسم النبات')),
              const SizedBox(height: 12),
              TextField(
                  controller: species,
                  decoration: const InputDecoration(labelText: 'النوع')),
              const SizedBox(height: 12),
              TextField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'المكان')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: waterEvery,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'الري كل كام يوم؟')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                        controller: fertEvery,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'التسميد كل كام يوم؟')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: notes,
                  decoration:
                      const InputDecoration(labelText: 'ملاحظات (اختياري)')),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (name.text.trim().isEmpty) return;
                  final now = DateTime.now();
                  final plant = Plant(
                    id: existing?.id ?? '',
                    name: name.text.trim(),
                    species: species.text.trim(),
                    location: location.text.trim(),
                    waterIntervalDays:
                        int.tryParse(waterEvery.text.trim()) ?? 7,
                    fertilizeIntervalDays:
                        int.tryParse(fertEvery.text.trim()) ?? 30,
                    lastWatered: existing?.lastWatered ?? now,
                    lastFertilized: existing?.lastFertilized ?? now,
                    notes: notes.text.trim(),
                  );
                  if (existing == null) {
                    state.addPlant(plant);
                  } else {
                    state.updatePlant(plant);
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('حفظ'),
              ),
              if (existing != null)
                TextButton.icon(
                  onPressed: () async {
                    if (await confirmDelete(ctx, existing.name)) {
                      state.deletePlant(existing.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('حذف النبات'),
                ),
            ],
          ),
        ),
      );
    },
  );
}
