import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFF97316);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("إدارة أسطول"),
            actions: [
              IconButton(
                icon: const Icon(Icons.directions_car_outlined),
                tooltip: "مركبة جديدة",
                onPressed: () => _vehicleDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.person_add_alt),
                tooltip: "سائق جديد",
                onPressed: () => _driverDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.local_gas_station_outlined),
                tooltip: "تسجيل تموين",
                onPressed: () => _fuelDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.build_outlined),
                tooltip: "تسجيل صيانة",
                onPressed: () => _maintenanceDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _tripDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("رحلة جديدة"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.directions_car_outlined),
                  selectedIcon: Icon(Icons.directions_car),
                  label: "المركبات"),
              NavigationDestination(
                  icon: Icon(Icons.route_outlined),
                  selectedIcon: Icon(Icons.route),
                  label: "الرحلات"),
            ],
          ),
          body: _tab == 0 ? _vehiclesTab(context) : _tripsTab(context),
        );
      },
    );
  }

  Widget _note() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2110),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6B5518)),
      ),
      child: const Text(
        "البيانات اللي شايفها أمثلة موسومة، وكل حاجة محفوظة على الجهاز بس. "
        "الصيانة الدورية بتستحق بالكيلومترات أو التاريخ، أيهما أقرب.",
        style: TextStyle(color: Color(0xFFE8C98A)),
      ),
    );
  }

  Widget _vehiclesTab(BuildContext context) {
    final today = DateTime.now();
    final dueCount = state.vehicles
        .expand((v) => maintenanceDue(v, state.maintenance, today))
        .length;
    final licenseAlerts =
        state.drivers.where((d) => d.licenseNeedsRenewal(today)).length;
    final list = searchVehicles(state.vehicles, _query);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _note(),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.9,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            StatCard(
              label: "مركبات متاحة",
              value:
                  "${state.vehicles.where((v) => v.status == VehicleStatus.available).length} / ${state.vehicles.length}",
              icon: Icons.directions_car_outlined,
              color: _accent,
            ),
            StatCard(
              label: "رحلات جارية",
              value:
                  "${state.trips.where((t) => t.status == TripStatus.ongoing).length}",
              icon: Icons.route_outlined,
              color: Colors.lightBlueAccent,
            ),
            StatCard(
              label: "صيانات مستحقة",
              value: "$dueCount",
              icon: Icons.build_outlined,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "رخص قربت تنتهي",
              value: "$licenseAlerts",
              icon: Icons.badge_outlined,
              color: Colors.amber,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث برقم اللوحة أو اسم المركبة",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش مركبات مطابقة",
              icon: Icons.directions_car_outlined),
        for (final v in list) _vehicleCard(context, v, today),
        const SizedBox(height: 16),
        const Text("السائقون",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final d in state.drivers)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(d.name),
              subtitle:
                  Text("${d.phone} · الرخصة لحد ${dateLabel(d.licenseExpiry)}"),
              trailing: d.licenseNeedsRenewal(today)
                  ? const Chip(
                      label: Text("تجديد رخصة",
                          style: TextStyle(color: Colors.amber, fontSize: 12)),
                      side: BorderSide(color: Colors.amber),
                    )
                  : null,
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _vehicleCard(BuildContext context, Vehicle v, DateTime today) {
    final due = maintenanceDue(v, state.maintenance, today);
    final consumption = fuelConsumption(v.id, state.fuelLogs);
    final perKm =
        costPerKm(v.id, state.trips, state.fuelLogs, state.maintenance);
    final kmLeft = kmUntilService(v, state.maintenance);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.directions_car, color: _accent),
        ),
        title: Text("${v.name} — ${v.plate}"),
        subtitle: Text(
          "العداد ${money(v.odometer.toDouble())} كم"
          "${consumption == null ? "" : " · استهلاك ${consumption.toStringAsFixed(1)} لتر/100كم"}"
          " · تكلفة إجمالية ${money(vehicleTotalCost(v.id, state.fuelLogs, state.maintenance))} ج"
          "${perKm == null ? "" : " · ${perKm.toStringAsFixed(2)} ج/كم"}"
          "${due.isNotEmpty ? "\n⚠ صيانة مستحقة: ${due.map((d) => "${d.record.type}${d.byKm ? " (كيلومترات)" : ""}${d.byDate ? " (تاريخ)" : ""}").join("، ")}" : kmLeft == null ? "" : "\nالصيانة الجاية بعد $kmLeft كم"}",
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "حالة المركبة",
          child: Chip(label: Text(v.status.label)),
          onSelected: (s) => state.setVehicleStatus(
              v.id, VehicleStatus.values.firstWhere((x) => x.name == s)),
          itemBuilder: (_) => [
            for (final s in VehicleStatus.values)
              PopupMenuItem(value: s.name, child: Text(s.label)),
          ],
        ),
      ),
    );
  }

  Widget _tripsTab(BuildContext context) {
    final trips = [...state.trips]..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : a.startMinutes.compareTo(b.startMinutes);
      });
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (trips.isEmpty)
          const EmptyState(
              message: "مفيش رحلات لسه", icon: Icons.route_outlined),
        for (final t in trips)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _accent.withValues(alpha: 0.18),
                child: const Icon(Icons.route, color: _accent),
              ),
              title: Text(t.destination.isEmpty ? "رحلة" : t.destination),
              subtitle: Text(
                "${dateLabel(t.date)} ${timeLabel(t.startMinutes)} · "
                "${state.vehicleById(t.vehicleId)?.name ?? ""} · "
                "${state.driverById(t.driverId)?.name ?? ""}"
                "${t.status == TripStatus.done ? " · ${t.distanceKm} كم" : ""}",
              ),
              trailing: PopupMenuButton<String>(
                tooltip: "حالة الرحلة",
                child: Chip(label: Text(t.status.label)),
                onSelected: (v) {
                  if (v == "finish") {
                    _finishTripDialog(context, t);
                  } else if (v == "delete") {
                    state.deleteTrip(t.id);
                  } else {
                    state.setTripStatus(
                        t.id, TripStatus.values.firstWhere((s) => s.name == v));
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: "ongoing", child: Text("بدء الرحلة")),
                  PopupMenuItem(
                      value: "finish", child: Text("إنهاء بقراءة العداد")),
                  PopupMenuItem(value: "cancelled", child: Text("إلغاء")),
                  PopupMenuItem(value: "delete", child: Text("حذف")),
                ],
              ),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Future<bool?> _dialog(
    BuildContext context,
    String title,
    List<Widget> fields,
    String action,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: fields),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action)),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Future<void> _vehicleDialog(BuildContext context) async {
    final name = TextEditingController();
    final plate = TextEditingController();
    final odometer = TextEditingController();
    final ok = await _dialog(
        context,
        "مركبة جديدة",
        [
          _field(name, "اسم / موديل المركبة"),
          _field(plate, "رقم اللوحة"),
          _field(odometer, "قراءة العداد الحالية (كم)", number: true),
        ],
        "حفظ");
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addVehicle(Vehicle(
        id: newId(),
        name: name.text.trim(),
        plate: plate.text.trim(),
        odometer: int.tryParse(odometer.text.trim()) ?? 0,
      ));
    }
  }

  Future<void> _driverDialog(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    var expiry = DateTime.now().add(const Duration(days: 365));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("سائق جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(name, "الاسم"),
                _field(phone, "رقم الموبايل"),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_outlined),
                  title: Text("انتهاء الرخصة: ${dateLabel(expiry)}"),
                  onTap: () async {
                    final picked = await pickDate(context, expiry);
                    if (picked != null) setLocal(() => expiry = picked);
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
                child: const Text("حفظ")),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addDriver(Driver(
        id: newId(),
        name: name.text.trim(),
        phone: phone.text.trim(),
        licenseExpiry: expiry,
      ));
    }
  }

  Future<void> _tripDialog(BuildContext context) async {
    if (state.vehicles.isEmpty || state.drivers.isEmpty) {
      snack(context, "ضيف مركبة وسائق الأول");
      return;
    }
    var vehicleId = state.vehicles.first.id;
    var driverId = state.drivers.first.id;
    final destination = TextEditingController();
    final duration = TextEditingController(text: "180");
    var date = DateTime.now();
    var start = 9 * 60;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("رحلة جديدة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: vehicleId,
                  decoration: const InputDecoration(labelText: "المركبة"),
                  items: [
                    for (final v in state.vehicles)
                      DropdownMenuItem(
                          value: v.id, child: Text("${v.name} — ${v.plate}")),
                  ],
                  onChanged: (v) => setLocal(() => vehicleId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: driverId,
                  decoration: const InputDecoration(labelText: "السائق"),
                  items: [
                    for (final d in state.drivers)
                      DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: (v) => setLocal(() => driverId = v!),
                ),
                const SizedBox(height: 10),
                _field(destination, "الوجهة"),
                _field(duration, "المدة المتوقعة (دقيقة)", number: true),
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
                child: const Text("حفظ الرحلة")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final vehicle = state.vehicleById(vehicleId)!;
    final conflict = state.addTrip(Trip(
      id: newId(),
      vehicleId: vehicleId,
      driverId: driverId,
      date: date,
      startMinutes: start,
      durationMinutes: int.tryParse(duration.text.trim()) ?? 180,
      destination: destination.text.trim(),
      startKm: vehicle.odometer,
    ));
    if (conflict != null) {
      snack(
        context,
        "تعارض: ${conflict.reason} — رحلة «${conflict.trip.destination}» "
        "${timeLabel(conflict.trip.startMinutes)} – "
        "${timeLabel(conflict.trip.endMinutes)}",
      );
    } else {
      snack(context, "اتضافت الرحلة");
    }
  }

  Future<void> _finishTripDialog(BuildContext context, Trip t) async {
    final endKm = TextEditingController();
    final ok = await _dialog(
        context,
        "إنهاء الرحلة",
        [
          _field(endKm, "قراءة العداد عند الوصول (كم)", number: true),
        ],
        "إنهاء");
    if (ok != true || !context.mounted) return;
    final error = state.finishTrip(t.id, int.tryParse(endKm.text.trim()) ?? 0);
    snack(context, error ?? "انتهت الرحلة واتحدّث عداد المركبة");
  }

  Future<void> _fuelDialog(BuildContext context) async {
    if (state.vehicles.isEmpty) {
      snack(context, "ضيف مركبة الأول");
      return;
    }
    var vehicleId = state.vehicles.first.id;
    final liters = TextEditingController();
    final cost = TextEditingController();
    final odometer =
        TextEditingController(text: "${state.vehicles.first.odometer}");
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("تسجيل تموين"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: vehicleId,
                  decoration: const InputDecoration(labelText: "المركبة"),
                  items: [
                    for (final v in state.vehicles)
                      DropdownMenuItem(
                          value: v.id, child: Text("${v.name} — ${v.plate}")),
                  ],
                  onChanged: (v) => setLocal(() {
                    vehicleId = v!;
                    odometer.text = "${state.vehicleById(vehicleId)!.odometer}";
                  }),
                ),
                const SizedBox(height: 10),
                _field(liters, "اللترات", number: true),
                _field(cost, "التكلفة (جنيه)", number: true),
                _field(odometer, "قراءة العداد (كم)", number: true),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("تسجيل التموين")),
          ],
        ),
      ),
    );
    if (ok != true) return;
    state.addFuelLog(FuelLog(
      id: newId(),
      vehicleId: vehicleId,
      date: DateTime.now(),
      liters: double.tryParse(liters.text.trim()) ?? 0,
      cost: double.tryParse(cost.text.trim()) ?? 0,
      odometer: int.tryParse(odometer.text.trim()) ?? 0,
    ));
  }

  Future<void> _maintenanceDialog(BuildContext context) async {
    if (state.vehicles.isEmpty) {
      snack(context, "ضيف مركبة الأول");
      return;
    }
    var vehicleId = state.vehicles.first.id;
    final type = TextEditingController(text: "تغيير زيت");
    final cost = TextEditingController();
    final nextKm = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("تسجيل صيانة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: vehicleId,
                  decoration: const InputDecoration(labelText: "المركبة"),
                  items: [
                    for (final v in state.vehicles)
                      DropdownMenuItem(
                          value: v.id, child: Text("${v.name} — ${v.plate}")),
                  ],
                  onChanged: (v) => setLocal(() => vehicleId = v!),
                ),
                const SizedBox(height: 10),
                _field(type, "نوع الصيانة"),
                _field(cost, "التكلفة (جنيه)", number: true),
                _field(nextKm, "الصيانة الجاية عند عداد (كم، اختياري)",
                    number: true),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("تسجيل الصيانة")),
          ],
        ),
      ),
    );
    if (ok != true || type.text.trim().isEmpty) return;
    final vehicle = state.vehicleById(vehicleId)!;
    state.addMaintenance(MaintenanceRecord(
      id: newId(),
      vehicleId: vehicleId,
      type: type.text.trim(),
      date: DateTime.now(),
      odometer: vehicle.odometer,
      cost: double.tryParse(cost.text.trim()) ?? 0,
      nextDueKm: int.tryParse(nextKm.text.trim()),
      nextDueDate: DateTime.now().add(const Duration(days: 180)),
    ));
    state.setVehicleStatus(vehicleId, VehicleStatus.available);
  }
}
