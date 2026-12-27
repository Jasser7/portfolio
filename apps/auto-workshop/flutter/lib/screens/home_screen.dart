import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFFB7185);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  OrderStatus? _filter;
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("ورشة سيارات"),
            actions: [
              IconButton(
                icon: const Icon(Icons.engineering_outlined),
                tooltip: "فني / قطعة غيار",
                onPressed: () => _techPartDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _orderDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("أمر شغل"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.directions_car_outlined),
                selectedIcon: Icon(Icons.directions_car),
                label: "أوامر الشغل",
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: "الفنيون والقطع",
              ),
            ],
          ),
          body: _tab == 0 ? _ordersTab(context) : _techTab(context),
        );
      },
    );
  }

  Widget _ordersTab(BuildContext context) {
    final now = DateTime.now();
    var list = sortedOrders(searchOrders(state.orders, _query));
    if (_filter != null) {
      list = list.where((o) => o.status == _filter).toList();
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
            "على الجهاز بس. اضغط مطولًا على أمر لحذفه.",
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
              label: "أوامر مفتوحة",
              value: "${openCount(state.orders)}",
              icon: Icons.directions_car_outlined,
              color: _accent,
            ),
            StatCard(
              label: "متأخرة عن التسليم",
              value: "${overdueCount(state.orders, now)}",
              icon: Icons.timer_off_outlined,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "إيراد محصّل",
              value: "${money(collectedRevenue(state.orders))} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "متوسط الفاتورة",
              value: "${money(averageInvoice(state.orders))} ج",
              icon: Icons.receipt_long_outlined,
              color: Colors.lightBlueAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث بالعميل أو السيارة أو اللوحة",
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
            for (final s in OrderStatus.values)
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
              message: "مفيش أوامر مطابقة",
              icon: Icons.directions_car_outlined),
        for (final o in list) _orderCard(context, o, now),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _orderCard(BuildContext context, WorkOrder o, DateTime now) {
    final tech = state.technicianById(o.technicianId);
    final overdue = o.isOverdue(now);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.directions_car, color: _accent),
        ),
        title: Text("${o.car} — ${o.customer}"),
        subtitle: Text(
          "${o.plate.isEmpty ? "" : "${o.plate} · "}${o.issue} · ${tech?.name ?? ""}\n"
          "تسليم ${dateLabel(o.dueAt)}${overdue ? " (متأخر)" : ""} · "
          "فاتورة ${money(o.invoiceTotal)} ج "
          "(قطع ${money(o.partsTotal)} + مصنعية ${money(o.laborTotal)}"
          "${o.discountPercent > 0 ? " − خصم ${o.discountPercent.toStringAsFixed(0)}%" : ""}) · "
          "متبقي ${money(o.remaining)} ج",
          style: overdue ? const TextStyle(color: Colors.redAccent) : null,
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "إجراءات",
          child: Chip(
            label: Text(o.status.label, style: const TextStyle(fontSize: 11)),
            visualDensity: VisualDensity.compact,
          ),
          onSelected: (action) {
            if (action.startsWith("status:")) {
              final s = OrderStatus.values
                  .firstWhere((e) => e.name == action.substring(7));
              final err = state.setStatus(o.id, s);
              if (err != null) snack(context, err);
            } else if (action == "pay") {
              _payDialog(context, o);
            } else if (action == "part") {
              _partDialog(context, o);
            } else if (action == "labor") {
              _laborDialog(context, o);
            } else if (action == "delete") {
              state.deleteOrder(o.id);
            }
          },
          itemBuilder: (_) => [
            for (final s in allowedTransitions[o.status] ?? [])
              PopupMenuItem(
                  value: "status:${s.name}", child: Text("إلى: ${s.label}")),
            if (o.isOpen)
              const PopupMenuItem(
                  value: "part", child: Text("إضافة قطعة غيار")),
            if (o.isOpen)
              const PopupMenuItem(value: "labor", child: Text("مصنعية وخصم")),
            if (o.remaining > 0)
              const PopupMenuItem(value: "pay", child: Text("تسجيل دفع")),
            const PopupMenuItem(value: "delete", child: Text("حذف الأمر")),
          ],
        ),
        onLongPress: () => state.deleteOrder(o.id),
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
                  "${openLoad(state.orders, tech.id)}/${tech.capacity} مفتوح"),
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
        const SizedBox(height: 20),
        Text("متأخرات جاهز/مسلّم: ${money(outstanding(state.orders))} ج"),
        const SizedBox(height: 72),
      ],
    );
  }

  Future<void> _payDialog(BuildContext context, WorkOrder o) async {
    final amount = TextEditingController(text: o.remaining.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تسجيل دفع"),
        content: TextField(
          controller: amount,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: "المبلغ (المتبقي ${money(o.remaining)} ج)"),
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
      final err = state.pay(o.id, double.tryParse(amount.text.trim()) ?? 0);
      snack(context, err ?? "اتسجل الدفع");
    }
  }

  Future<void> _partDialog(BuildContext context, WorkOrder o) async {
    if (state.parts.isEmpty) {
      snack(context, "مفيش قطع غيار مسجلة");
      return;
    }
    var partId = state.parts.first.id;
    final qty = TextEditingController(text: "1");
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("إضافة قطعة غيار"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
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
              const SizedBox(height: 10),
              TextField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "الكمية"),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("إضافة")),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final err = state.addPartToOrder(
          o.id, partId, int.tryParse(qty.text.trim()) ?? 0);
      snack(context, err ?? "اتضافت القطعة للفاتورة ونقصت من المخزون");
    }
  }

  Future<void> _laborDialog(BuildContext context, WorkOrder o) async {
    final hours = TextEditingController(text: o.laborHours.toStringAsFixed(1));
    final discount =
        TextEditingController(text: o.discountPercent.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("مصنعية وخصم"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: hours,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: "ساعات مصنعية (الساعة ${money(o.laborRate)} ج)"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: discount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "نسبة الخصم %"),
            ),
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
    if (ok == true && context.mounted) {
      final err = state.setLabor(
        o.id,
        double.tryParse(hours.text.trim()) ?? 0,
        double.tryParse(discount.text.trim()) ?? 0,
      );
      snack(context, err ?? "اتحدثت الفاتورة");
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
      state.addPart(Part(
        id: newId(),
        name: partName.text.trim(),
        stock: int.tryParse(stock.text.trim()) ?? 0,
        price: double.tryParse(price.text.trim()) ?? 0,
      ));
    }
  }

  Future<void> _orderDialog(BuildContext context) async {
    if (state.technicians.isEmpty) {
      snack(context, "ضيف فني الأول");
      return;
    }
    final customer = TextEditingController();
    final phone = TextEditingController();
    final car = TextEditingController();
    final plate = TextEditingController();
    final issue = TextEditingController();
    final hours = TextEditingController(text: "2");
    var techId = state.technicians.first.id;
    var due = DateTime.now().add(const Duration(days: 2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("أمر شغل جديد"),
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
                    controller: car,
                    decoration:
                        const InputDecoration(labelText: "السيارة (الموديل)")),
                const SizedBox(height: 10),
                TextField(
                    controller: plate,
                    decoration: const InputDecoration(labelText: "رقم اللوحة")),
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
                TextField(
                    controller: hours,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: "ساعات مصنعية تقديرية")),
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
                child: const Text("فتح الأمر")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = state.addOrder(WorkOrder(
      id: newId(),
      customer: customer.text.trim(),
      phone: phone.text.trim(),
      car: car.text.trim(),
      plate: plate.text.trim(),
      issue: issue.text.trim(),
      technicianId: techId,
      createdAt: DateTime.now(),
      dueAt: due,
      laborHours: double.tryParse(hours.text.trim()) ?? 0,
    ));
    snack(context, err ?? "اتفتح أمر الشغل");
  }
}
