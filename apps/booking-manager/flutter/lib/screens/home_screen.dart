import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFA78BFA);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _day = DateTime.now();

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final dayBookings = bookingsOn(state.bookings, _day);
        return Scaffold(
          appBar: AppBar(
            title: const Text("حجوزات خدمات"),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_business_outlined),
                tooltip: "خدمة / موظف",
                onPressed: () => _serviceEmployeeDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _bookingDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("حجز جديد"),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _weekStrip(context),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: "اليوم اللي قبله",
                    onPressed: () => setState(
                        () => _day = _day.subtract(const Duration(days: 1))),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.event),
                      label: Text(dateLabel(_day)),
                      onPressed: () async {
                        final picked = await pickDate(context, _day);
                        if (picked != null) setState(() => _day = picked);
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: "اليوم اللي بعده",
                    onPressed: () => setState(
                        () => _day = _day.add(const Duration(days: 1))),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.9,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  StatCard(
                    label: "حجوزات اليوم",
                    value: "${dayBookings.where((b) => b.isActive).length}",
                    icon: Icons.event_available_outlined,
                    color: _accent,
                  ),
                  StatCard(
                    label: "اكتمل",
                    value:
                        "${countByStatus(state.bookings, _day, BookingStatus.completed)}",
                    icon: Icons.task_alt_outlined,
                    color: Colors.greenAccent,
                  ),
                  StatCard(
                    label: "إيراد اليوم",
                    value: "${money(dayRevenue(state.bookings, _day))} ج",
                    icon: Icons.payments_outlined,
                    color: Colors.lightBlueAccent,
                  ),
                  StatCard(
                    label: "متبقي مستحق",
                    value: "${money(dayRemainingDue(state.bookings, _day))} ج",
                    icon: Icons.hourglass_bottom_outlined,
                    color: Colors.amberAccent,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                "عربون محصّل النهاردة: ${money(dayDeposits(state.bookings, _day))} ج",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              if (dayBookings.isEmpty)
                const EmptyState(
                    message: "مفيش حجوزات في اليوم ده",
                    icon: Icons.event_busy_outlined),
              for (final b in dayBookings) _bookingCard(context, b),
              const SizedBox(height: 72),
            ],
          ),
        );
      },
    );
  }

  /// شريط أسبوع: 7 أيام من النهاردة، واليوم المختار مميز،
  /// وتحت كل يوم عدد حجوزاته.
  Widget _weekStrip(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const weekdayNames = [
      "إثنين",
      "ثلاثاء",
      "أربعاء",
      "خميس",
      "جمعة",
      "سبت",
      "أحد"
    ];
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = today.add(Duration(days: i));
                final selected = sameDay(day, _day);
                final count = bookingsOn(state.bookings, day)
                    .where((b) => b.isActive)
                    .length;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _day = day),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected
                          ? _accent.withValues(alpha: 0.22)
                          : const Color(0xFF171C24),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? _accent : const Color(0xFF2A323F),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(weekdayNames[day.weekday - 1],
                            style: const TextStyle(fontSize: 11)),
                        Text("${day.day}",
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        Text(count == 0 ? "—" : "$count حجز",
                            style: TextStyle(
                                fontSize: 11,
                                color: selected ? _accent : Colors.grey)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _bookingCard(BuildContext context, Booking b) {
    final service = state.serviceById(b.serviceId);
    final employee = state.employeeById(b.employeeId);
    final statusColor = switch (b.status) {
      BookingStatus.pending => Colors.amberAccent,
      BookingStatus.confirmed => Colors.lightBlueAccent,
      BookingStatus.completed => Colors.greenAccent,
      BookingStatus.cancelled => Colors.redAccent,
    };
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.event_available, color: _accent),
        ),
        title: Text(b.customerName),
        subtitle: Text(
          "${timeLabel(b.startMinutes)} – ${timeLabel(b.endMinutes)} "
          "(${b.durationMinutes} دقيقة)\n"
          "${service?.name ?? ""} · ${employee?.name ?? ""}\n"
          "السعر ${money(b.price)} ج · عربون ${money(b.deposit)} ج · "
          "متبقي ${money(b.remaining)} ج",
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<BookingStatus>(
          tooltip: "تغيير الحالة",
          child: Chip(
            label: Text(b.status.label,
                style: TextStyle(color: statusColor, fontSize: 12)),
            side: BorderSide(color: statusColor),
          ),
          onSelected: (s) => state.setStatus(b.id, s),
          itemBuilder: (_) => [
            for (final s in BookingStatus.values)
              PopupMenuItem(value: s, child: Text(s.label)),
          ],
        ),
        onLongPress: () => state.deleteBooking(b.id),
      ),
    );
  }

  Future<void> _serviceEmployeeDialog(BuildContext context) async {
    final serviceName = TextEditingController();
    final price = TextEditingController();
    final duration = TextEditingController(text: "60");
    final employeeName = TextEditingController();
    final role = TextEditingController();
    Widget field(TextEditingController c, String label,
            {TextInputType? keyboard}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: c,
            keyboardType: keyboard,
            decoration: InputDecoration(labelText: label),
          ),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("إضافة خدمة أو موظف"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(serviceName, "اسم الخدمة (اختياري)"),
              field(price, "السعر (جنيه)", keyboard: TextInputType.number),
              field(duration, "المدة (دقيقة)", keyboard: TextInputType.number),
              const Divider(height: 24),
              field(employeeName, "اسم الموظف (اختياري)"),
              field(role, "الدور / التخصص"),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("حفظ")),
        ],
      ),
    );
    if (ok != true) return;
    if (serviceName.text.trim().isNotEmpty) {
      state.addService(BookingService(
        id: newId(),
        name: serviceName.text.trim(),
        price: double.tryParse(price.text.trim()) ?? 0,
        durationMinutes: int.tryParse(duration.text.trim()) ?? 60,
      ));
    }
    if (employeeName.text.trim().isNotEmpty) {
      state.addEmployee(Employee(
        id: newId(),
        name: employeeName.text.trim(),
        role: role.text.trim(),
      ));
    }
  }

  Future<void> _bookingDialog(BuildContext context) async {
    if (state.services.isEmpty || state.employees.isEmpty) {
      snack(context, "لازم تضيف خدمة وموظف الأول");
      return;
    }
    final customer = TextEditingController();
    final phone = TextEditingController();
    final deposit = TextEditingController(text: "0");
    var serviceId = state.services.first.id;
    var employeeId = state.employees.first.id;
    var date = _day;
    var start = 12 * 60;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("حجز جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: customer,
                  decoration: const InputDecoration(labelText: "اسم العميل"),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: "رقم الموبايل"),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: serviceId,
                  decoration: const InputDecoration(labelText: "الخدمة"),
                  items: [
                    for (final s in state.services)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text(
                            "${s.name} — ${money(s.price)} ج · ${s.durationMinutes} د"),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => serviceId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: employeeId,
                  decoration: const InputDecoration(labelText: "الموظف"),
                  items: [
                    for (final e in state.employees)
                      DropdownMenuItem(value: e.id, child: Text(e.name)),
                  ],
                  onChanged: (v) => setLocal(() => employeeId = v!),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(dateLabel(date)),
                  onTap: () async {
                    final picked = await pickDate(context, date);
                    if (picked != null) setLocal(() => date = picked);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(timeLabel(start)),
                  onTap: () async {
                    final picked = await pickTimeMinutes(context, start);
                    if (picked != null) setLocal(() => start = picked);
                  },
                ),
                TextField(
                  controller: deposit,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: "العربون المدفوع (جنيه)"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("حجز")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    if (customer.text.trim().isEmpty) {
      snack(context, "اسم العميل مطلوب");
      return;
    }
    final service = state.serviceById(serviceId)!;
    final booking = Booking(
      id: newId(),
      customerName: customer.text.trim(),
      phone: phone.text.trim(),
      serviceId: serviceId,
      employeeId: employeeId,
      date: date,
      startMinutes: start,
      durationMinutes: service.durationMinutes,
      price: service.price,
      deposit: double.tryParse(deposit.text.trim()) ?? 0,
    );
    final conflict = state.addBooking(booking);
    if (conflict != null) {
      snack(
        context,
        "تعارض: الموظف عنده حجز ${timeLabel(conflict.startMinutes)} – "
        "${timeLabel(conflict.endMinutes)} مع ${conflict.customerName}",
      );
    } else {
      setState(() => _day = date);
      snack(context, "اتعمل الحجز");
    }
  }
}
