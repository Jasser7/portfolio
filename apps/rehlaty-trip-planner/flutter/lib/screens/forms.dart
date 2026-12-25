import "package:flutter/material.dart";

import "../data/seed_data.dart";
import "../models/itinerary_item.dart";
import "../models/trip.dart";
import "../models/trip_expense.dart";
import "../state/app_state.dart";
import "../theme/app_theme.dart";
import "../utils/format.dart";
import "../widgets/common_widgets.dart";

String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

/// إضافة / تعديل رحلة.
class TripFormScreen extends StatefulWidget {
  final AppState state;
  final Trip? existing;

  const TripFormScreen({super.key, required this.state, this.existing});

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _destination;
  late final TextEditingController _budget;
  late final TextEditingController _notes;
  late DateTime _startDate;
  late DateTime _endDate;
  late int _colorIndex;
  late BookingStatus _bookingStatus;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? "");
    _destination = TextEditingController(text: e?.destination ?? "");
    _budget = TextEditingController(
        text: e == null ? "" : e.budget.toStringAsFixed(0));
    _notes = TextEditingController(text: e?.notes ?? "");
    _startDate = e?.startDate ?? DateTime.now().add(const Duration(days: 14));
    _endDate = e?.endDate ?? _startDate.add(const Duration(days: 3));
    _colorIndex = e?.colorIndex ?? 0;
    _bookingStatus = e?.bookingStatus ?? BookingStatus.planning;
  }

  @override
  void dispose() {
    _title.dispose();
    _destination.dispose();
    _budget.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تاريخ العودة لازم يكون بعد تاريخ السفر")),
      );
      return;
    }
    final existing = widget.existing;
    final trip = Trip(
      id: existing?.id ?? _newId(),
      title: _title.text.trim(),
      destination: _destination.text.trim(),
      startDate: _startDate,
      endDate: _endDate,
      budget: double.parse(_budget.text.trim()),
      notes: _notes.text.trim(),
      bookingStatus: _bookingStatus,
      colorIndex: _colorIndex,
    );
    if (existing == null) {
      widget.state.addTrip(trip);
    } else {
      widget.state.updateTrip(trip);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? "رحلة جديدة" : "تعديل الرحلة"),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: "اسم الرحلة",
                hintText: "مثال: إجازة على البحر",
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "اكتب اسم الرحلة" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _destination,
              decoration: const InputDecoration(
                labelText: "الوجهة",
                hintText: "مثال: الغردقة",
                prefixIcon: Icon(Icons.place),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "اكتب الوجهة" : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<BookingStatus>(
              initialValue: _bookingStatus,
              decoration: const InputDecoration(
                labelText: "حالة الحجز",
                prefixIcon: Icon(Icons.bookmark_outline),
              ),
              items: [
                for (final s in BookingStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) =>
                  setState(() => _bookingStatus = v ?? _bookingStatus),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.flight_takeoff),
              title: const Text("تاريخ السفر"),
              subtitle: Text(formatDateWithWeekday(_startDate)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: () async {
                final picked = await pickDate(context, _startDate);
                if (picked != null) {
                  setState(() {
                    _startDate = picked;
                    if (_endDate.isBefore(_startDate)) {
                      _endDate = _startDate.add(const Duration(days: 3));
                    }
                  });
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.flight_land),
              title: const Text("تاريخ العودة"),
              subtitle: Text(formatDateWithWeekday(_endDate)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: () async {
                final picked = await pickDate(context, _endDate);
                if (picked != null) setState(() => _endDate = picked);
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _budget,
              decoration: const InputDecoration(
                labelText: "ميزانية الرحلة (جنيه)",
                prefixIcon: Icon(Icons.account_balance_wallet),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final parsed = double.tryParse((v ?? "").trim());
                if (parsed == null || parsed <= 0) {
                  return "اكتب ميزانية صحيحة";
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text("لون غلاف الرحلة",
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < tripCoverGradients.length; i++) ...[
                  GestureDetector(
                    onTap: () => setState(() => _colorIndex = i),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: tripCoverGradients[i]),
                        shape: BoxShape.circle,
                        border: _colorIndex == i
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 3,
                              )
                            : null,
                      ),
                      child: _colorIndex == i
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(
                labelText: "ملاحظات (اختياري)",
                hintText: "حجز فندق، تذاكر، أي تفاصيل...",
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text("حفظ الرحلة"),
            ),
          ],
        ),
      ),
    );
  }
}

/// إضافة / تعديل نشاط في برنامج الرحلة.
class ItineraryFormScreen extends StatefulWidget {
  final AppState state;
  final Trip trip;
  final ItineraryItem? existing;
  final int initialDay;

  const ItineraryFormScreen({
    super.key,
    required this.state,
    required this.trip,
    this.existing,
    this.initialDay = 0,
  });

  @override
  State<ItineraryFormScreen> createState() => _ItineraryFormScreenState();
}

class _ItineraryFormScreenState extends State<ItineraryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _place;
  late final TextEditingController _notes;
  late int _dayOffset;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? "");
    _place = TextEditingController(text: e?.place ?? "");
    _notes = TextEditingController(text: e?.notes ?? "");
    _dayOffset = e?.dayOffset ?? widget.initialDay;
    _time = _parseTime(e?.time) ?? const TimeOfDay(hour: 9, minute: 0);
  }

  TimeOfDay? _parseTime(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(":");
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String get _timeText =>
      "${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}";

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.existing;
    final item = ItineraryItem(
      id: existing?.id ?? _newId(),
      tripId: widget.trip.id,
      dayOffset: _dayOffset,
      title: _title.text.trim(),
      time: _timeText,
      place: _place.text.trim(),
      notes: _notes.text.trim(),
      done: existing?.done ?? false,
    );
    if (existing == null) {
      widget.state.addItineraryItem(item);
    } else {
      widget.state.updateItineraryItem(item);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? "نشاط جديد" : "تعديل النشاط"),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: "النشاط",
                hintText: "مثال: رحلة بحرية لجزيرة الجفتون",
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "اكتب النشاط" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _place,
              decoration: const InputDecoration(
                labelText: "المكان (اختياري)",
                prefixIcon: Icon(Icons.place),
              ),
            ),
            const SizedBox(height: 20),
            Text("اليوم", style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var day = 0; day < trip.daysCount; day++)
                  ChoiceChip(
                    label: Text(
                        "اليوم ${day + 1} • ${formatDateWithWeekday(trip.dateOfDay(day))}"),
                    selected: _dayOffset == day,
                    onSelected: (_) => setState(() => _dayOffset = day),
                  ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: const Text("الوقت"),
              subtitle: Text(_timeText),
              trailing: const Icon(Icons.edit),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _time,
                );
                if (picked != null) setState(() => _time = picked);
              },
            ),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(labelText: "ملاحظة (اختياري)"),
              maxLines: 2,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text("حفظ النشاط"),
            ),
          ],
        ),
      ),
    );
  }
}

/// إضافة / تعديل مصروف رحلة.
class TripExpenseFormScreen extends StatefulWidget {
  final AppState state;
  final Trip trip;
  final TripExpense? existing;

  const TripExpenseFormScreen({
    super.key,
    required this.state,
    required this.trip,
    this.existing,
  });

  @override
  State<TripExpenseFormScreen> createState() => _TripExpenseFormScreenState();
}

class _TripExpenseFormScreenState extends State<TripExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late String _category;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? "");
    _amount = TextEditingController(
        text: e == null ? "" : e.amount.toStringAsFixed(0));
    _category = e?.category ?? expenseCategories.first;
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.existing;
    final expense = TripExpense(
      id: existing?.id ?? _newId(),
      tripId: widget.trip.id,
      title: _title.text.trim(),
      amount: double.parse(_amount.text.trim()),
      category: _category,
      date: _date,
    );
    if (existing == null) {
      widget.state.addExpense(expense);
    } else {
      widget.state.updateExpense(expense);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? "مصروف جديد" : "تعديل المصروف"),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: "العنوان",
                hintText: "مثال: حجز الفندق",
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "اكتب العنوان" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              decoration: const InputDecoration(
                labelText: "المبلغ (جنيه)",
                prefixIcon: Icon(Icons.payments),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final parsed = double.tryParse((v ?? "").trim());
                if (parsed == null || parsed <= 0) {
                  return "اكتب مبلغ صحيح";
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text("التصنيف", style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in expenseCategories)
                  ChoiceChip(
                    avatar: Icon(iconForExpenseCategory(category), size: 18),
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month),
              title: const Text("التاريخ"),
              subtitle: Text(formatDate(_date)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: () async {
                final picked = await pickDate(context, _date);
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text("حفظ المصروف"),
            ),
          ],
        ),
      ),
    );
  }
}
