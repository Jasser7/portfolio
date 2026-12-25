import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFF2DD4BF);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _day = DateTime.now();
  String _query = "";
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final dayAppointments = appointmentsOn(state.appointments, _day);
        return Scaffold(
          appBar: AppBar(
            title: const Text("إدارة عيادة"),
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add_alt),
                tooltip: "مريض جديد",
                onPressed: () => _patientDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.medical_services_outlined),
                tooltip: "طبيب / خدمة",
                onPressed: () => _doctorServiceDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _appointmentDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("موعد جديد"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  selectedIcon: Icon(Icons.calendar_today),
                  label: "مواعيد اليوم"),
              NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: "المرضى"),
            ],
          ),
          body: _tab == 0
              ? _appointmentsTab(context, dayAppointments)
              : _patientsTab(context),
        );
      },
    );
  }

  Widget _appointmentsTab(
      BuildContext context, List<Appointment> dayAppointments) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2110),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF6B5518)),
          ),
          child: const Text(
            "تنبيه: ده نموذج محلي للتنظيم والتجربة، مش نظام طبي معتمد. "
            "البيانات اللي شايفها أمثلة موسومة، وكل حاجة محفوظة على الجهاز بس.",
            style: TextStyle(color: Color(0xFFE8C98A)),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: "اليوم اللي قبله",
              onPressed: () =>
                  setState(() => _day = _day.subtract(const Duration(days: 1))),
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
              onPressed: () =>
                  setState(() => _day = _day.add(const Duration(days: 1))),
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
              label: "مواعيد اليوم",
              value: "${dayAppointments.where((a) => a.isActive).length}",
              icon: Icons.event_note,
              color: _accent,
            ),
            StatCard(
              label: "في الانتظار",
              value:
                  "${countByStatus(state.appointments, _day, AppointmentStatus.waiting)}",
              icon: Icons.hourglass_top,
              color: Colors.amber,
            ),
            StatCard(
              label: "إيراد اليوم (منتهي)",
              value: "${money(dayRevenue(state.appointments, _day))} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "إيراد متوقع",
              value: "${money(dayExpectedRevenue(state.appointments, _day))} ج",
              icon: Icons.trending_up,
              color: Colors.lightBlueAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (dayAppointments.isEmpty)
          const EmptyState(
              message: "مفيش مواعيد في اليوم ده", icon: Icons.event_busy),
        for (final a in dayAppointments) _appointmentCard(context, a),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _appointmentCard(BuildContext context, Appointment a) {
    final patient = state.patientById(a.patientId);
    final doctor = state.doctorById(a.doctorId);
    final service = state.serviceById(a.serviceId);
    final statusColor = switch (a.status) {
      AppointmentStatus.waiting => Colors.amber,
      AppointmentStatus.inExam => Colors.lightBlueAccent,
      AppointmentStatus.done => Colors.greenAccent,
      AppointmentStatus.cancelled => Colors.redAccent,
    };
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.person, color: _accent),
        ),
        title: Text(patient?.name ?? "مريض محذوف"),
        subtitle: Text(
          "${timeLabel(a.startMinutes)} – ${timeLabel(a.endMinutes)} · "
          "${doctor?.name ?? ""} · ${service?.name ?? ""} · ${money(a.price)} ج",
        ),
        trailing: PopupMenuButton<AppointmentStatus>(
          tooltip: "تغيير الحالة",
          child: Chip(
            label: Text(a.status.label,
                style: TextStyle(color: statusColor, fontSize: 12)),
            side: BorderSide(color: statusColor),
          ),
          onSelected: (s) => state.setStatus(a.id, s),
          itemBuilder: (_) => [
            for (final s in AppointmentStatus.values)
              PopupMenuItem(value: s, child: Text(s.label)),
          ],
        ),
        onLongPress: () => state.deleteAppointment(a.id),
      ),
    );
  }

  Widget _patientsTab(BuildContext context) {
    final list = searchPatients(state.patients, _query);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث بالاسم أو رقم الموبايل",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش مرضى مطابقين للبحث", icon: Icons.person_search),
        for (final p in list)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(p.name),
              subtitle: Text(
                  "${p.phone.isEmpty ? "من غير رقم" : p.phone}${p.age > 0 ? " · ${p.age} سنة" : ""}"),
              trailing: Text(
                  "${state.appointments.where((a) => a.patientId == p.id).length} موعد"),
            ),
          ),
      ],
    );
  }

  Future<void> _patientDialog(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final age = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("مريض جديد"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: "الاسم")),
            const SizedBox(height: 10),
            TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: "رقم الموبايل")),
            const SizedBox(height: 10),
            TextField(
                controller: age,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "السن (اختياري)")),
          ],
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
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addPatient(Patient(
        id: newId(),
        name: name.text.trim(),
        phone: phone.text.trim(),
        age: int.tryParse(age.text.trim()) ?? 0,
      ));
    }
  }

  Future<void> _doctorServiceDialog(BuildContext context) async {
    final doctorName = TextEditingController();
    final specialty = TextEditingController();
    final serviceName = TextEditingController();
    final price = TextEditingController();
    final duration = TextEditingController(text: "30");
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("إضافة طبيب أو خدمة"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: doctorName,
                  decoration:
                      const InputDecoration(labelText: "اسم الطبيب (اختياري)")),
              const SizedBox(height: 10),
              TextField(
                  controller: specialty,
                  decoration: const InputDecoration(labelText: "التخصص")),
              const Divider(height: 28),
              TextField(
                  controller: serviceName,
                  decoration:
                      const InputDecoration(labelText: "اسم الخدمة (اختياري)")),
              const SizedBox(height: 10),
              TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "السعر (جنيه)")),
              const SizedBox(height: 10),
              TextField(
                  controller: duration,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: "المدة (دقيقة)")),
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
    if (doctorName.text.trim().isNotEmpty) {
      state.addDoctor(Doctor(
          id: newId(),
          name: doctorName.text.trim(),
          specialty: specialty.text.trim()));
    }
    if (serviceName.text.trim().isNotEmpty) {
      state.addService(ClinicService(
        id: newId(),
        name: serviceName.text.trim(),
        price: double.tryParse(price.text.trim()) ?? 0,
        durationMinutes: int.tryParse(duration.text.trim()) ?? 30,
      ));
    }
  }

  Future<void> _appointmentDialog(BuildContext context) async {
    if (state.patients.isEmpty ||
        state.doctors.isEmpty ||
        state.services.isEmpty) {
      snack(context, "لازم تضيف مريض وطبيب وخدمة الأول");
      return;
    }
    var patientId = state.patients.first.id;
    var doctorId = state.doctors.first.id;
    var serviceId = state.services.first.id;
    var date = _day;
    var start = 10 * 60;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("موعد جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: patientId,
                  decoration: const InputDecoration(labelText: "المريض"),
                  items: [
                    for (final p in state.patients)
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged: (v) => setLocal(() => patientId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: doctorId,
                  decoration: const InputDecoration(labelText: "الطبيب"),
                  items: [
                    for (final d in state.doctors)
                      DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: (v) => setLocal(() => doctorId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: serviceId,
                  decoration: const InputDecoration(labelText: "الخدمة"),
                  items: [
                    for (final s in state.services)
                      DropdownMenuItem(
                          value: s.id,
                          child: Text("${s.name} — ${money(s.price)} ج")),
                  ],
                  onChanged: (v) => setLocal(() => serviceId = v!),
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
    final service = state.serviceById(serviceId)!;
    final appointment = Appointment(
      id: newId(),
      patientId: patientId,
      doctorId: doctorId,
      serviceId: serviceId,
      date: date,
      startMinutes: start,
      durationMinutes: service.durationMinutes,
      price: service.price,
    );
    final conflict = state.addAppointment(appointment);
    if (conflict != null) {
      final other = state.patientById(conflict.patientId)?.name ?? "";
      snack(
        context,
        "تعارض: الطبيب عنده موعد ${timeLabel(conflict.startMinutes)} – "
        "${timeLabel(conflict.endMinutes)} مع $other",
      );
    } else {
      setState(() => _day = date);
      snack(context, "اتحجز الموعد");
    }
  }
}
