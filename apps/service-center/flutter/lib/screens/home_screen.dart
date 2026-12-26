import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFF59E0B);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  TicketStatus? _filter;
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("مركز صيانة أجهزة"),
            actions: [
              IconButton(
                icon: const Icon(Icons.engineering_outlined),
                tooltip: "فني / قطعة غيار",
                onPressed: () => _techPartDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _ticketDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("بلاغ جديد"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.build_outlined),
                selectedIcon: Icon(Icons.build),
                label: "البلاغات",
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: "الفنيون والقطع",
              ),
            ],
          ),
          body: _tab == 0 ? _ticketsTab(context) : _techTab(context),
        );
      },
    );
  }

  Widget _ticketsTab(BuildContext context) {
    final now = DateTime.now();
    var list = sortedTickets(searchTickets(state.tickets, _query));
    if (_filter != null) {
      list = list.where((t) => t.status == _filter).toList();
    }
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
            "نموذج محلي للتنظيم والتجربة، البيانات أمثلة موسومة ومحفوظة "
            "على الجهاز بس. اضغط مطولًا على بلاغ لحذفه.",
            style: TextStyle(color: Color(0xFFE8C98A)),
          ),
        ),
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
              label: "بلاغات مفتوحة",
              value: "${openCount(state.tickets)}",
              icon: Icons.build_circle_outlined,
              color: _accent,
            ),
            StatCard(
              label: "متأخرة عن SLA",
              value: "${slaBreachedCount(state.tickets, now)}",
              icon: Icons.timer_off_outlined,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "إيراد محصّل",
              value: "${money(collectedRevenue(state.tickets))} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "متأخرات جاهز/مسلّم",
              value: "${money(outstanding(state.tickets))} ج",
              icon: Icons.account_balance_wallet_outlined,
              color: Colors.lightBlueAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث بالعميل أو الجهاز أو العطل",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text("الكل"),
              selected: _filter == null,
              onSelected: (_) => setState(() => _filter = null),
            ),
            for (final s in TicketStatus.values)
              ChoiceChip(
                label: Text(s.label),
                selected: _filter == s,
                onSelected: (_) => setState(() => _filter = s),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش بلاغات مطابقة", icon: Icons.build_outlined),
        for (final t in list) _ticketCard(context, t, now),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _ticketCard(BuildContext context, Ticket t, DateTime now) {
    final tech = state.technicianById(t.technicianId);
    final breached = t.isSlaBreached(now);
    final priorityColor = switch (t.priority) {
      Priority.urgent => Colors.redAccent,
      Priority.high => Colors.orangeAccent,
      Priority.normal => Colors.lightBlueAccent,
      Priority.low => Colors.grey,
    };
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.devices_other, color: _accent),
        ),
        title: Text("${t.device} — ${t.customer}"),
        subtitle: Text(
          "${t.issue} · ${tech?.name ?? ""}\n"
          "تسليم ${dateLabel(t.dueAt)} · إجمالي ${money(t.total)} ج · "
          "متبقي ${money(t.remaining)} ج"
          "${breached ? "\nمتأخر عن SLA (${t.priority.slaHours} ساعة)" : ""}"
          "${t.isWarrantyActive(now) ? "\nضمان ساري لحد ${dateLabel(t.warrantyEndsAt!)}" : ""}",
          style: breached ? const TextStyle(color: Colors.redAccent) : null,
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(
              label: Text(t.priority.label,
                  style: TextStyle(color: priorityColor, fontSize: 11)),
              side: BorderSide(color: priorityColor),
              visualDensity: VisualDensity.compact,
            ),
            PopupMenuButton<String>(
              tooltip: "إجراءات",
              child: Chip(
                label:
                    Text(t.status.label, style: const TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
              ),
              onSelected: (action) {
                if (action.startsWith("status:")) {
                  final s = TicketStatus.values
                      .firstWhere((e) => e.name == action.substring(7));
                  final err = state.setStatus(t.id, s);
                  if (err != null) snack(context, err);
                } else if (action == "pay") {
                  _payDialog(context, t);
                } else if (action == "part") {
                  _usePartDialog(context, t);
                } else if (action == "delete") {
                  state.deleteTicket(t.id);
                }
              },
              itemBuilder: (_) => [
                for (final s in allowedTransitions[t.status] ?? [])
                  PopupMenuItem(
                      value: "status:${s.name}",
                      child: Text("إلى: ${s.label}")),
                if (t.remaining > 0)
                  const PopupMenuItem(value: "pay", child: Text("تسجيل دفع")),
                if (t.isOpen)
                  const PopupMenuItem(
                      value: "part", child: Text("استخدام قطعة غيار")),
                const PopupMenuItem(value: "delete", child: Text("حذف البلاغ")),
              ],
            ),
          ],
        ),
        onLongPress: () => state.deleteTicket(t.id),
      ),
    );
  }

  Widget _techTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text("الفنيون", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final tech in state.technicians)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.engineering)),
              title: Text(tech.name),
              subtitle: Text(tech.specialty),
              trailing: Text(
                  "${openLoad(state.tickets, tech.id)}/${tech.capacity} مفتوح"),
            ),
          ),
        const SizedBox(height: 20),
        Text("قطع الغيار", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final p in state.parts)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.settings)),
              title: Text(p.name),
              subtitle: Text("${money(p.price)} ج"),
              trailing: Text(
                p.stock == 0 ? "خلصت" : "مخزون ${p.stock}",
                style: TextStyle(color: p.stock == 0 ? Colors.redAccent : null),
              ),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Future<void> _payDialog(BuildContext context, Ticket t) async {
    final amount = TextEditingController(text: t.remaining.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تسجيل دفع"),
        content: TextField(
          controller: amount,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: "المبلغ (المتبقي ${money(t.remaining)} ج)"),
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
    if (ok == true && context.mounted) {
      final err = state.pay(t.id, double.tryParse(amount.text.trim()) ?? 0);
      snack(context, err ?? "اتسجل الدفع");
    }
  }

  Future<void> _usePartDialog(BuildContext context, Ticket t) async {
    if (state.parts.isEmpty) {
      snack(context, "مفيش قطع غيار مسجلة");
      return;
    }
    var partId = state.parts.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("استخدام قطعة غيار"),
          content: DropdownButtonFormField<String>(
            initialValue: partId,
            decoration: const InputDecoration(labelText: "القطعة"),
            items: [
              for (final p in state.parts)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(
                      "${p.name} — ${money(p.price)} ج (مخزون ${p.stock})"),
                ),
            ],
            onChanged: (v) => setLocal(() => partId = v!),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("استخدام")),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final err = state.usePart(t.id, partId);
      snack(context, err ?? "اتضافت القطعة للبلاغ ونقصت من المخزون");
    }
  }

  Future<void> _techPartDialog(BuildContext context) async {
    final techName = TextEditingController();
    final specialty = TextEditingController();
    final partName = TextEditingController();
    final stock = TextEditingController();
    final price = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("إضافة فني أو قطعة غيار"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: techName,
                  decoration:
                      const InputDecoration(labelText: "اسم الفني (اختياري)")),
              const SizedBox(height: 10),
              TextField(
                  controller: specialty,
                  decoration: const InputDecoration(labelText: "التخصص")),
              const Divider(height: 28),
              TextField(
                  controller: partName,
                  decoration: const InputDecoration(
                      labelText: "اسم قطعة الغيار (اختياري)")),
              const SizedBox(height: 10),
              TextField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "المخزون")),
              const SizedBox(height: 10),
              TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "السعر (جنيه)")),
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
    if (techName.text.trim().isNotEmpty) {
      state.addTechnician(Technician(
        id: newId(),
        name: techName.text.trim(),
        specialty: specialty.text.trim(),
      ));
    }
    if (partName.text.trim().isNotEmpty) {
      state.addPart(SparePart(
        id: newId(),
        name: partName.text.trim(),
        stock: int.tryParse(stock.text.trim()) ?? 0,
        price: double.tryParse(price.text.trim()) ?? 0,
      ));
    }
  }

  Future<void> _ticketDialog(BuildContext context) async {
    if (state.technicians.isEmpty) {
      snack(context, "ضيف فني الأول");
      return;
    }
    final customer = TextEditingController();
    final phone = TextEditingController();
    final device = TextEditingController();
    final issue = TextEditingController();
    final labor = TextEditingController(text: "300");
    final paid = TextEditingController(text: "0");
    var techId = state.technicians.first.id;
    var priority = Priority.normal;
    var due = DateTime.now().add(const Duration(days: 2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("بلاغ صيانة جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: customer,
                    decoration: const InputDecoration(labelText: "اسم العميل")),
                const SizedBox(height: 10),
                TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: "رقم الموبايل")),
                const SizedBox(height: 10),
                TextField(
                    controller: device,
                    decoration: const InputDecoration(labelText: "الجهاز")),
                const SizedBox(height: 10),
                TextField(
                    controller: issue,
                    decoration: const InputDecoration(labelText: "العطل")),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: techId,
                  decoration: const InputDecoration(labelText: "الفني"),
                  items: [
                    for (final t in state.technicians)
                      DropdownMenuItem(value: t.id, child: Text(t.name)),
                  ],
                  onChanged: (v) => setLocal(() => techId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<Priority>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: "الأولوية"),
                  items: [
                    for (final p in Priority.values)
                      DropdownMenuItem(
                          value: p,
                          child: Text("${p.label} — SLA ${p.slaHours} ساعة")),
                  ],
                  onChanged: (v) => setLocal(() => priority = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: labor,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: "تكلفة المصنعية التقديرية (ج)")),
                const SizedBox(height: 10),
                TextField(
                    controller: paid,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: "مدفوع مقدمًا (ج)")),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text("تسليم: ${dateLabel(due)}"),
                  onTap: () async {
                    final picked = await pickDate(context, due);
                    if (picked != null) setLocal(() => due = picked);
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
                child: const Text("فتح البلاغ")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = state.addTicket(Ticket(
      id: newId(),
      customer: customer.text.trim(),
      phone: phone.text.trim(),
      device: device.text.trim(),
      issue: issue.text.trim(),
      technicianId: techId,
      priority: priority,
      createdAt: DateTime.now(),
      dueAt: due,
      laborCost: double.tryParse(labor.text.trim()) ?? 0,
      paid: double.tryParse(paid.text.trim()) ?? 0,
    ));
    snack(context, err ?? "اتفتح البلاغ");
  }
}
