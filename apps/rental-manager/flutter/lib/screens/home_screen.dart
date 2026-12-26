import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFF38BDF8);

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
            title: const Text("إدارة إيجارات"),
            actions: [
              IconButton(
                icon: const Icon(Icons.apartment_outlined),
                tooltip: "وحدة جديدة",
                onPressed: () => _unitDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.person_add_alt),
                tooltip: "مستأجر جديد",
                onPressed: () => _tenantDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.payments_outlined),
                tooltip: "تحصيل إيجار",
                onPressed: () => _paymentDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.build_outlined),
                tooltip: "طلب صيانة",
                onPressed: () => _maintenanceDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _contractDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("عقد جديد"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.description_outlined),
                  selectedIcon: Icon(Icons.description),
                  label: "العقود"),
              NavigationDestination(
                  icon: Icon(Icons.apartment_outlined),
                  selectedIcon: Icon(Icons.apartment),
                  label: "الوحدات"),
              NavigationDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build),
                  label: "الصيانة"),
            ],
          ),
          body: switch (_tab) {
            0 => _contractsTab(context),
            1 => _unitsTab(context),
            _ => _maintenanceTab(context),
          },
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
        "الإيجار بيستحق أول كل شهر والمتأخرات بتتحسب شهر بشهر.",
        style: TextStyle(color: Color(0xFFE8C98A)),
      ),
    );
  }

  Widget _contractsTab(BuildContext context) {
    final today = DateTime.now();
    final expected = expectedInMonth(state.contracts, today.year, today.month);
    final collected = collectedInMonth(state.payments, today.year, today.month);
    final expiring = expiringSoon(state.contracts, today);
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
              label: "نسبة الإشغال",
              value:
                  "${occupancyRate(state.units, state.contracts, today).toStringAsFixed(0)}%",
              icon: Icons.apartment,
              color: _accent,
            ),
            StatCard(
              label: "تحصيل الشهر الحالي",
              value: "${money(collected)} / ${money(expected)} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "متأخرات مستحقة",
              value:
                  "${money(totalArrears(state.contracts, state.payments, today))} ج",
              icon: Icons.warning_amber_outlined,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "عقود بتنتهي خلال شهر",
              value: "${expiring.length}",
              icon: Icons.event_busy_outlined,
              color: Colors.amber,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (state.contracts.isEmpty)
          const EmptyState(
              message: "مفيش عقود لسه", icon: Icons.description_outlined),
        for (final c in state.contracts) _contractCard(context, c, today),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _contractCard(BuildContext context, Contract c, DateTime today) {
    final unit = state.unitById(c.unitId);
    final tenant = state.tenantById(c.tenantId);
    final balance = contractBalance(c, state.payments, today);
    final unpaid = unpaidMonths(c, state.payments, today);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.description, color: _accent),
        ),
        title: Text("${unit?.name ?? "وحدة محذوفة"} — ${tenant?.name ?? ""}"),
        subtitle: Text(
          "${dateLabel(c.startDate)} ← ${dateLabel(c.endDate)} · "
          "${money(c.monthlyRent)} ج/شهر · تأمين ${money(c.deposit)} ج\n"
          "${balance > 0 ? "مستحق غير مدفوع: ${money(balance)} ج (${unpaid.map((m) => m.label).join("، ")})" : "مفيش متأخرات"}",
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "إجراءات العقد",
          child: Chip(
            label: Text(c.status.label,
                style: TextStyle(
                    color: c.status == ContractStatus.active
                        ? Colors.greenAccent
                        : Colors.redAccent,
                    fontSize: 12)),
          ),
          onSelected: (v) {
            if (v == "end") {
              state.endContract(c.id);
            } else if (v == "delete") {
              state.deleteContract(c.id);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: "end", child: Text("إنهاء العقد")),
            PopupMenuItem(value: "delete", child: Text("حذف العقد")),
          ],
        ),
      ),
    );
  }

  Widget _unitsTab(BuildContext context) {
    final today = DateTime.now();
    final list = searchUnits(state.units, _query);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث باسم الوحدة أو العنوان",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش وحدات مطابقة", icon: Icons.apartment_outlined),
        for (final u in list)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.apartment)),
              title: Text(u.name),
              subtitle: Text(
                "${u.address} · ${money(u.monthlyRent)} ج/شهر"
                "${state.activeContractFor(u.id, today) == null ? "" : " · المستأجر: ${state.tenantById(state.activeContractFor(u.id, today)!.tenantId)?.name ?? ""}"}",
              ),
              trailing: PopupMenuButton<String>(
                tooltip: "حالة الوحدة",
                child: Chip(label: Text(u.status.label)),
                onSelected: (v) => state.setUnitStatus(
                    u.id, UnitStatus.values.firstWhere((s) => s.name == v)),
                itemBuilder: (_) => [
                  for (final s in UnitStatus.values)
                    PopupMenuItem(value: s.name, child: Text(s.label)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _maintenanceTab(BuildContext context) {
    final open = state.maintenance.where((m) => m.isOpen).toList();
    final openCost = open.fold(0.0, (sum, m) => sum + m.cost);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StatCard(
          label: "طلبات صيانة مفتوحة — تكلفة تقديرية ${money(openCost)} ج",
          value: "${open.length}",
          icon: Icons.build_outlined,
          color: Colors.amber,
        ),
        const SizedBox(height: 16),
        if (state.maintenance.isEmpty)
          const EmptyState(
              message: "مفيش طلبات صيانة", icon: Icons.build_outlined),
        for (final m in state.maintenance)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.build)),
              title: Text(m.title),
              subtitle: Text(
                  "${state.unitById(m.unitId)?.name ?? ""} · ${dateLabel(m.date)} · ${money(m.cost)} ج"),
              trailing: PopupMenuButton<String>(
                tooltip: "حالة الصيانة",
                child: Chip(label: Text(m.status.label)),
                onSelected: (v) {
                  if (v == "delete") {
                    state.deleteMaintenance(m.id);
                  } else {
                    state.setMaintenanceStatus(
                        m.id,
                        MaintenanceStatus.values
                            .firstWhere((s) => s.name == v));
                  }
                },
                itemBuilder: (_) => [
                  for (final s in MaintenanceStatus.values)
                    PopupMenuItem(value: s.name, child: Text(s.label)),
                  const PopupMenuItem(value: "delete", child: Text("حذف")),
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

  Future<void> _unitDialog(BuildContext context) async {
    final name = TextEditingController();
    final address = TextEditingController();
    final rent = TextEditingController();
    final ok = await _dialog(
        context,
        "وحدة جديدة",
        [
          _field(name, "اسم الوحدة"),
          _field(address, "العنوان"),
          _field(rent, "الإيجار الشهري (جنيه)", number: true),
        ],
        "حفظ");
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addUnit(RentalUnit(
        id: newId(),
        name: name.text.trim(),
        address: address.text.trim(),
        monthlyRent: double.tryParse(rent.text.trim()) ?? 0,
      ));
    }
  }

  Future<void> _tenantDialog(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await _dialog(
        context,
        "مستأجر جديد",
        [
          _field(name, "الاسم"),
          _field(phone, "رقم الموبايل"),
        ],
        "حفظ");
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addTenant(Tenant(
          id: newId(), name: name.text.trim(), phone: phone.text.trim()));
    }
  }

  Future<void> _contractDialog(BuildContext context) async {
    if (state.units.isEmpty || state.tenants.isEmpty) {
      snack(context, "ضيف وحدة ومستأجر الأول");
      return;
    }
    var unitId = state.units.first.id;
    var tenantId = state.tenants.first.id;
    final rent =
        TextEditingController(text: "${state.units.first.monthlyRent.toInt()}");
    final deposit = TextEditingController();
    var start = DateTime.now();
    var end = DateTime(start.year + 1, start.month, start.day);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("عقد جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: unitId,
                  decoration: const InputDecoration(labelText: "الوحدة"),
                  items: [
                    for (final u in state.units)
                      DropdownMenuItem(value: u.id, child: Text(u.name)),
                  ],
                  onChanged: (v) => setLocal(() {
                    unitId = v!;
                    rent.text =
                        "${state.unitById(unitId)!.monthlyRent.toInt()}";
                  }),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: tenantId,
                  decoration: const InputDecoration(labelText: "المستأجر"),
                  items: [
                    for (final t in state.tenants)
                      DropdownMenuItem(value: t.id, child: Text(t.name)),
                  ],
                  onChanged: (v) => setLocal(() => tenantId = v!),
                ),
                const SizedBox(height: 10),
                _field(rent, "الإيجار الشهري (جنيه)", number: true),
                _field(deposit, "التأمين (جنيه)", number: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text("البداية: ${dateLabel(start)}"),
                  onTap: () async {
                    final picked = await pickDate(context, start);
                    if (picked != null) setLocal(() => start = picked);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_busy),
                  title: Text("النهاية: ${dateLabel(end)}"),
                  onTap: () async {
                    final picked = await pickDate(context, end);
                    if (picked != null) setLocal(() => end = picked);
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
                child: const Text("حفظ العقد")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final conflict = state.addContract(Contract(
      id: newId(),
      unitId: unitId,
      tenantId: tenantId,
      startDate: start,
      endDate: end,
      monthlyRent: double.tryParse(rent.text.trim()) ?? 0,
      deposit: double.tryParse(deposit.text.trim()) ?? 0,
    ));
    if (conflict != null) {
      snack(
        context,
        "تعارض: الوحدة عليها عقد من ${dateLabel(conflict.startDate)} "
        "لحد ${dateLabel(conflict.endDate)}",
      );
    } else {
      snack(context, "اتحفظ العقد");
    }
  }

  Future<void> _paymentDialog(BuildContext context) async {
    final active = state.contracts
        .where((c) => c.status == ContractStatus.active)
        .toList();
    if (active.isEmpty) {
      snack(context, "مفيش عقود سارية");
      return;
    }
    final today = DateTime.now();
    var contractId = active.first.id;
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("تحصيل إيجار"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: contractId,
                  decoration: const InputDecoration(labelText: "العقد"),
                  items: [
                    for (final c in active)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          "${state.unitById(c.unitId)?.name ?? ""} — "
                          "${state.tenantById(c.tenantId)?.name ?? ""} "
                          "(مستحق ${money(contractBalance(c, state.payments, today))} ج)",
                        ),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => contractId = v!),
                ),
                const SizedBox(height: 10),
                _field(amount, "المبلغ المحصّل (جنيه)", number: true),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("تسجيل التحصيل")),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final value = double.tryParse(amount.text.trim()) ?? 0;
    if (value <= 0) return;
    state.addPayment(RentPayment(
      id: newId(),
      contractId: contractId,
      amount: value,
      date: DateTime.now(),
    ));
  }

  Future<void> _maintenanceDialog(BuildContext context) async {
    if (state.units.isEmpty) {
      snack(context, "ضيف وحدة الأول");
      return;
    }
    var unitId = state.units.first.id;
    final title = TextEditingController();
    final cost = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("طلب صيانة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: unitId,
                  decoration: const InputDecoration(labelText: "الوحدة"),
                  items: [
                    for (final u in state.units)
                      DropdownMenuItem(value: u.id, child: Text(u.name)),
                  ],
                  onChanged: (v) => setLocal(() => unitId = v!),
                ),
                const SizedBox(height: 10),
                _field(title, "وصف المشكلة"),
                _field(cost, "التكلفة التقديرية (جنيه)", number: true),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("حفظ الطلب")),
          ],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    state.addMaintenance(MaintenanceRequest(
      id: newId(),
      unitId: unitId,
      title: title.text.trim(),
      cost: double.tryParse(cost.text.trim()) ?? 0,
      date: DateTime.now(),
    ));
  }
}
