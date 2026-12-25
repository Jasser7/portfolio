import "package:flutter/material.dart";

import "../models/trip.dart";
import "../state/app_state.dart";
import "../theme/app_theme.dart";
import "../utils/format.dart";
import "../widgets/common_widgets.dart";
import "trip_detail_screen.dart";

/// قائمة الرحلات مع بحث وفلترة (قادمة / سابقة) وعد تنازلي.
class TripsScreen extends StatefulWidget {
  final AppState state;

  const TripsScreen({super.key, required this.state});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  String _query = "";
  TripStatus? _filter; // null = الكل

  @override
  Widget build(BuildContext context) {
    final trips = widget.state.trips.where((trip) {
      if (_filter != null && trip.status() != _filter) return false;
      if (_query.isNotEmpty &&
          !trip.title.contains(_query) &&
          !trip.destination.contains(_query)) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            hintText: "دوّر باسم الرحلة أو الوجهة...",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text("كل الرحلات"),
              selected: _filter == null,
              onSelected: (_) => setState(() => _filter = null),
            ),
            ChoiceChip(
              label: const Text("القادمة"),
              selected: _filter == TripStatus.upcoming,
              onSelected: (_) => setState(() => _filter = TripStatus.upcoming),
            ),
            ChoiceChip(
              label: const Text("جارية دلوقتي"),
              selected: _filter == TripStatus.ongoing,
              onSelected: (_) => setState(() => _filter = TripStatus.ongoing),
            ),
            ChoiceChip(
              label: const Text("السابقة"),
              selected: _filter == TripStatus.past,
              onSelected: (_) => setState(() => _filter = TripStatus.past),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (trips.isEmpty)
          const EmptyState(
            icon: Icons.flight_outlined,
            message: "مفيش رحلات مطابقة.\nخطط لأول رحلة من زرار الإضافة تحت.",
          )
        else
          for (final trip in trips) ...[
            _TripCard(state: widget.state, trip: trip),
            const SizedBox(height: 14),
          ],
        const SizedBox(height: 80),
      ],
    );
  }
}

class _TripCard extends StatelessWidget {
  final AppState state;
  final Trip trip;

  const _TripCard({required this.state, required this.trip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spent = state.spentFor(trip.id);
    final usage = budgetUsageRatio(trip.budget, spent);
    final status = trip.status();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TripDetailScreen(state: state, tripId: trip.id),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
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
                  Row(
                    children: [
                      const Icon(Icons.place, color: Colors.white, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        trip.destination,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const Spacer(),
                      Chip(
                        label: Text(
                          status == TripStatus.ongoing
                              ? "جارية دلوقتي"
                              : countdownLabel(trip.daysUntilStart()),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: Colors.black26,
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trip.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: const Icon(Icons.bookmark,
                        color: Colors.white, size: 16),
                    label: Text(
                      trip.bookingStatus.label,
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: Colors.black26,
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        "${formatDate(trip.startDate)} — ${formatDate(trip.endDate)}",
                      ),
                      const Spacer(),
                      Text(
                          "${trip.daysCount} أيام / ${trip.nightsCount} ليالي"),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "اتصرف ${formatMoneyWithCurrency(spent)} من "
                          "${formatMoneyWithCurrency(trip.budget)}",
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        "${(usage * 100).round()}%",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: usage > 1
                              ? theme.colorScheme.error
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: usage.clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(5),
                    color: usage > 1 ? theme.colorScheme.error : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
