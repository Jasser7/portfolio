import "package:flutter/material.dart";

import "../state/app_state.dart";
import "../utils/format.dart";
import "../widgets/common_widgets.dart";
import "trip_detail_screen.dart";

/// إحصائيات عامة عن كل الرحلات.
class StatsScreen extends StatelessWidget {
  final AppState state;

  const StatsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = state.nextTrip;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (next != null)
          Card(
            color: theme.colorScheme.primaryContainer,
            child: ListTile(
              leading: Icon(Icons.flight_takeoff,
                  size: 36, color: theme.colorScheme.onPrimaryContainer),
              title: Text(
                "رحلتك الجاية: ${next.destination}",
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                "${next.title} • ${formatDate(next.startDate)} • "
                "${countdownLabel(next.daysUntilStart())}",
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      TripDetailScreen(state: state, tripId: next.id),
                ),
              ),
            ),
          )
        else
          const Card(
            child: ListTile(
              leading: Icon(Icons.flight_outlined, size: 36),
              title: Text("مفيش رحلة جاية مخططة"),
              subtitle: Text("خطط لرحلة جديدة من تبويب رحلاتي."),
            ),
          ),
        const SectionTitle(title: "رحلاتك بالأرقام"),
        Row(
          children: [
            Expanded(
              child: _statCard(context, Icons.flight_takeoff, "رحلات قادمة",
                  "${state.upcomingTripsCount}"),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(context, Icons.history, "رحلات سابقة",
                  "${state.pastTripsCount}"),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                Icons.account_balance_wallet,
                "إجمالي الميزانيات",
                formatMoneyWithCurrency(state.totalBudgetAllTrips),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                Icons.payments,
                "إجمالي المصروف",
                formatMoneyWithCurrency(state.totalSpentAllTrips),
              ),
            ),
          ],
        ),
        const SectionTitle(title: "تكلفة كل رحلة"),
        if (state.trips.isEmpty)
          const EmptyState(
            icon: Icons.bar_chart,
            message: "لسه مفيش رحلات.",
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final trip in state.trips)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.place, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child:
                                    Text("${trip.destination} — ${trip.title}"),
                              ),
                              Text(
                                "${formatMoney(state.spentFor(trip.id))} / "
                                "${formatMoney(trip.budget)} ج.م",
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: trip.budget <= 0
                                ? 0
                                : (state.spentFor(trip.id) / trip.budget)
                                    .clamp(0.0, 1.0),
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
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _statCard(
      BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 10),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
