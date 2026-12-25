import "package:flutter/material.dart";

import "../data/seed_data.dart";
import "../models/itinerary_item.dart";
import "../models/packing_item.dart";
import "../models/trip.dart";
import "../models/trip_expense.dart";
import "../state/app_state.dart";
import "../theme/app_theme.dart";
import "../utils/format.dart";
import "../widgets/common_widgets.dart";
import "forms.dart";

/// تفاصيل رحلة واحدة: برنامج يوم بيوم، ميزانية ومصروفات، قائمة شنطة.
class TripDetailScreen extends StatelessWidget {
  final AppState state;
  final String tripId;

  const TripDetailScreen({
    super.key,
    required this.state,
    required this.tripId,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final trip = state.tripById(tripId);
        if (trip == null) {
          return Scaffold(
            appBar: AppBar(title: const Text("رحلة")),
            body: const EmptyState(
              icon: Icons.flight_outlined,
              message: "الرحلة دي مش موجودة (يمكن اتحذفت).",
            ),
          );
        }
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(trip.destination),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: "تعديل الرحلة",
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          TripFormScreen(state: state, existing: trip),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: "حذف الرحلة",
                  onPressed: () async {
                    final confirmed = await confirmDelete(
                      context,
                      "متأكد إنك عايز تحذف رحلة «${trip.title}» "
                      "بكل برنامجها ومصروفاتها وقائمة شنطتها؟",
                    );
                    if (confirmed && context.mounted) {
                      state.deleteTrip(trip.id);
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(icon: Icon(Icons.map_outlined), text: "البرنامج"),
                  Tab(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      text: "الميزانية"),
                  Tab(icon: Icon(Icons.luggage_outlined), text: "الشنطة"),
                ],
              ),
            ),
            body: Column(
              children: [
                _TripHeader(state: state, trip: trip),
                Expanded(
                  child: TabBarView(
                    children: [
                      _ItineraryTab(state: state, trip: trip),
                      _BudgetTab(state: state, trip: trip),
                      _PackingTab(state: state, trip: trip),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TripHeader extends StatelessWidget {
  final AppState state;
  final Trip trip;

  const _TripHeader({required this.state, required this.trip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = trip.status();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: coverGradient(trip.colorIndex),
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trip.title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "${formatDateWithWeekday(trip.startDate)} — "
            "${formatDateWithWeekday(trip.endDate)} • "
            "${trip.daysCount} أيام / ${trip.nightsCount} ليالي",
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 10),
          Chip(
            avatar:
                const Icon(Icons.timer_outlined, size: 18, color: Colors.white),
            label: Text(
              status == TripStatus.ongoing
                  ? "الرحلة جارية دلوقتي — استمتع!"
                  : countdownLabel(trip.daysUntilStart()),
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.black26,
            side: BorderSide.none,
          ),
          if (trip.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(trip.notes, style: const TextStyle(color: Colors.white)),
          ],
        ],
      ),
    );
  }
}

/// تبويب البرنامج: أنشطة مجمعة حسب اليوم.
class _ItineraryTab extends StatelessWidget {
  final AppState state;
  final Trip trip;

  const _ItineraryTab({required this.state, required this.trip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grouped = groupItineraryByDay(state.itineraryFor(trip.id));

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (grouped.isEmpty)
            const EmptyState(
              icon: Icons.map_outlined,
              message:
                  "لسه مفيش برنامج للرحلة دي.\nضيف أنشطة لكل يوم من زرار الإضافة.",
            )
          else
            for (var day = 0; day < trip.daysCount; day++) ...[
              SectionTitle(
                title:
                    "اليوم ${day + 1} — ${formatDateWithWeekday(trip.dateOfDay(day))}",
              ),
              if ((grouped[day] ?? const []).isEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.free_breakfast_outlined),
                    title: const Text("يوم فاضي — وقت حر"),
                    trailing: TextButton(
                      onPressed: () => _addItem(context, day),
                      child: const Text("ضيف نشاط"),
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < grouped[day]!.length; i++) ...[
                        _itineraryTile(context, grouped[day]![i], theme),
                        if (i < grouped[day]!.length - 1)
                          const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
            ],
          const SizedBox(height: 80),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addItem(context, 0),
        icon: const Icon(Icons.add),
        label: const Text("نشاط"),
      ),
    );
  }

  void _addItem(BuildContext context, int day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItineraryFormScreen(
          state: state,
          trip: trip,
          initialDay: day,
        ),
      ),
    );
  }

  Widget _itineraryTile(
      BuildContext context, ItineraryItem item, ThemeData theme) {
    return ListTile(
      leading: Checkbox(
        value: item.done,
        onChanged: (_) => state.toggleItineraryDone(item.id),
      ),
      title: Text(
        item.title,
        style: TextStyle(
          decoration: item.done ? TextDecoration.lineThrough : null,
          color: item.done ? theme.colorScheme.outline : null,
        ),
      ),
      subtitle: Text(
        [
          if (item.time.isNotEmpty) item.time,
          if (item.place.isNotEmpty) item.place,
          if (item.notes.isNotEmpty) item.notes,
        ].join(" • "),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        tooltip: "حذف",
        onPressed: () async {
          final confirmed = await confirmDelete(
            context,
            "متأكد إنك عايز تحذف نشاط «${item.title}»؟",
          );
          if (confirmed) state.deleteItineraryItem(item.id);
        },
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ItineraryFormScreen(
            state: state,
            trip: trip,
            existing: item,
          ),
        ),
      ),
    );
  }
}

/// تبويب الميزانية: مصروفات الرحلة مقابل الميزانية.
class _BudgetTab extends StatelessWidget {
  final AppState state;
  final Trip trip;

  const _BudgetTab({required this.state, required this.trip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expenses = state.expensesFor(trip.id);
    final spent = totalTripExpenses(expenses);
    final remaining = budgetRemaining(trip.budget, spent);
    final usage = budgetUsageRatio(trip.budget, spent);
    final breakdown = tripExpensesByCategory(expenses);
    final maxCategory = breakdown.values.fold(0.0, (m, v) => v > m ? v : m);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    remaining >= 0 ? "فاضل من الميزانية" : "عديت الميزانية بـ",
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    formatMoneyWithCurrency(remaining.abs()),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: remaining < 0 ? theme.colorScheme.error : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: usage.clamp(0.0, 1.0),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(6),
                    color: usage > 1 ? theme.colorScheme.error : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "اتصرف ${formatMoneyWithCurrency(spent)} من "
                    "${formatMoneyWithCurrency(trip.budget)} "
                    "(${(usage * 100).round()}%)",
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          if (breakdown.isNotEmpty) ...[
            const SectionTitle(title: "المصروفات حسب التصنيف"),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final entry in breakdown.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(iconForExpenseCategory(entry.key),
                                    size: 18),
                                const SizedBox(width: 8),
                                Expanded(child: Text(entry.key)),
                                Text(
                                  formatMoneyWithCurrency(entry.value),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: maxCategory <= 0
                                  ? 0
                                  : entry.value / maxCategory,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SectionTitle(title: "مصروفات الرحلة"),
          if (expenses.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              message: "لسه مفيش مصروفات للرحلة دي.",
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < expenses.length; i++) ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        child: Icon(
                          iconForExpenseCategory(expenses[i].category),
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      title: Text(expenses[i].title),
                      subtitle: Text(
                        "${expenses[i].category} • ${formatDate(expenses[i].date)}",
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatMoneyWithCurrency(expenses[i].amount),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: "حذف",
                            onPressed: () async {
                              final confirmed = await confirmDelete(
                                context,
                                "متأكد إنك عايز تحذف «${expenses[i].title}»؟",
                              );
                              if (confirmed) {
                                state.deleteExpense(expenses[i].id);
                              }
                            },
                          ),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TripExpenseFormScreen(
                            state: state,
                            trip: trip,
                            existing: expenses[i],
                          ),
                        ),
                      ),
                    ),
                    if (i < expenses.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TripExpenseFormScreen(state: state, trip: trip),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text("مصروف"),
      ),
    );
  }
}

/// تبويب الشنطة: قائمة تجهيز مع تقدم.
class _PackingTab extends StatelessWidget {
  final AppState state;
  final Trip trip;

  const _PackingTab({required this.state, required this.trip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = state.packingFor(trip.id);
    final progress = packingProgress(items);
    final packedCount = items.where((i) => i.packed).length;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.luggage),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          items.isEmpty
                              ? "الشنطة لسه فاضية"
                              : "جهزت $packedCount من ${items.length} حاجة",
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        "${(progress * 100).round()}%",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  if (items.isNotEmpty && progress == 1) ...[
                    const SizedBox(height: 10),
                    const Text("الشنطة جاهزة بالكامل — رحلة سعيدة!"),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.luggage_outlined,
              message:
                  "ضيف الحاجات اللي محتاجها في الشنطة وعلّم عليها وانت بتجهز.",
            )
          else
            for (final category in packingCategories)
              if (items.any((i) => i.category == category)) ...[
                SectionTitle(title: category),
                Card(
                  child: Column(
                    children: [
                      for (final item
                          in items.where((i) => i.category == category))
                        ListTile(
                          leading: Checkbox(
                            value: item.packed,
                            onChanged: (_) => state.togglePackingItem(item.id),
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              decoration: item.packed
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: item.packed
                                  ? theme.colorScheme.outline
                                  : null,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: "حذف",
                            onPressed: () async {
                              final confirmed = await confirmDelete(
                                context,
                                "متأكد إنك عايز تحذف «${item.title}» من الشنطة؟",
                              );
                              if (confirmed) {
                                state.deletePackingItem(item.id);
                              }
                            },
                          ),
                          onTap: () => state.togglePackingItem(item.id),
                        ),
                    ],
                  ),
                ),
              ],
          const SizedBox(height: 80),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPackingDialog(context),
        icon: const Icon(Icons.add),
        label: const Text("حاجة للشنطة"),
      ),
    );
  }

  Future<void> _showAddPackingDialog(BuildContext context) async {
    final titleController = TextEditingController();
    var category = packingCategories.first;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("حاجة جديدة للشنطة"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: "الحاجة",
                  hintText: "مثال: كريم واقي شمس",
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in packingCategories)
                    ChoiceChip(
                      label: Text(c),
                      selected: category == c,
                      onSelected: (_) => setDialogState(() => category = c),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text("إلغاء"),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text("إضافة"),
            ),
          ],
        ),
      ),
    );
    if (saved == true && titleController.text.trim().isNotEmpty) {
      state.addPackingItem(PackingItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        tripId: trip.id,
        title: titleController.text.trim(),
        category: category,
      ));
    }
  }
}
