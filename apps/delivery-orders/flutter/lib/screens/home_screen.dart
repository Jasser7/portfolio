import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFFB923C);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _day = DateTime.now();
  OrderStatus? _status;
  String _zone = "الكل";
  String _query = "";

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final dayOrders = ordersOn(state.orders, _day);
        final list = filterOrders(
          dayOrders,
          status: _status,
          zone: _zone,
          query: _query,
        );
        return Scaffold(
          appBar: AppBar(title: const Text("طلبات توصيل")),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _orderDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("طلب جديد"),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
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
                    label: "طلبات شغالة",
                    value: "${activeOrdersCount(state.orders, _day)}",
                    icon: Icons.delivery_dining_outlined,
                    color: _accent,
                  ),
                  StatCard(
                    label: "اتسلّم النهاردة",
                    value:
                        "${countByStatus(state.orders, _day, OrderStatus.delivered)}",
                    icon: Icons.task_alt_outlined,
                    color: Colors.greenAccent,
                  ),
                  StatCard(
                    label: "إيراد الطلبات",
                    value: "${money(dayOrderRevenue(state.orders, _day))} ج",
                    icon: Icons.receipt_long_outlined,
                    color: Colors.lightBlueAccent,
                  ),
                  StatCard(
                    label: "رسوم التوصيل",
                    value: "${money(dayDeliveryFees(state.orders, _day))} ج",
                    icon: Icons.payments_outlined,
                    color: Colors.amberAccent,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: "بحث بالعميل أو الموبايل أو المندوب",
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text("الكل"),
                      selected: _status == null,
                      onSelected: (_) => setState(() => _status = null),
                    ),
                    for (final s in OrderStatus.values) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _status == s,
                        onSelected: (_) => setState(() => _status = s),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _zone,
                decoration: const InputDecoration(labelText: "المنطقة"),
                items: [
                  for (final z in orderZones(state.orders))
                    DropdownMenuItem(value: z, child: Text(z)),
                ],
                onChanged: (v) => setState(() => _zone = v ?? "الكل"),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                const EmptyState(
                    message: "مفيش طلبات مطابقة في اليوم ده",
                    icon: Icons.delivery_dining_outlined),
              for (final o in list) _orderCard(context, o),
              const SizedBox(height: 72),
            ],
          ),
        );
      },
    );
  }

  Widget _orderCard(BuildContext context, DeliveryOrder o) {
    final statusColor = switch (o.status) {
      OrderStatus.newOrder => Colors.amberAccent,
      OrderStatus.preparing => Colors.lightBlueAccent,
      OrderStatus.onTheWay => _accent,
      OrderStatus.delivered => Colors.greenAccent,
      OrderStatus.cancelled => Colors.redAccent,
    };
    final next = nextStatus(o.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(o.customerName,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                Chip(
                  label: Text(o.status.label,
                      style: TextStyle(color: statusColor, fontSize: 12)),
                  side: BorderSide(color: statusColor),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text("${o.zone} · ${o.address}"),
            if (o.itemsSummary.isNotEmpty) Text(o.itemsSummary),
            Text(
              "${o.phone}${o.courier.isEmpty ? " · من غير مندوب" : " · المندوب: ${o.courier}"}",
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  "الإجمالي ${money(o.total)} ج "
                  "(طلب ${money(o.orderValue)} + توصيل ${money(o.deliveryFee)})",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                if (next != null)
                  FilledButton.tonalIcon(
                    onPressed: () {
                      final done = state.advanceStatus(o.id);
                      if (!done) snack(context, "الانتقال ده مش مسموح");
                    },
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text("نقل لـ: ${next.label}"),
                  ),
                if (o.isActive)
                  OutlinedButton.icon(
                    onPressed: () => _courierDialog(context, o),
                    icon: const Icon(Icons.person_outline, size: 18),
                    label: const Text("تعيين مندوب"),
                  ),
                if (canTransition(o.status, OrderStatus.cancelled))
                  OutlinedButton.icon(
                    onPressed: () =>
                        state.setStatus(o.id, OrderStatus.cancelled),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text("إلغاء"),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _courierDialog(BuildContext context, DeliveryOrder order) async {
    final controller = TextEditingController(text: order.courier);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تعيين مندوب"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: "اسم المندوب"),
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
    if (ok == true) state.assignCourier(order.id, controller.text.trim());
  }

  Future<void> _orderDialog(BuildContext context) async {
    final customer = TextEditingController();
    final phone = TextEditingController();
    final address = TextEditingController();
    final zone = TextEditingController();
    final items = TextEditingController();
    final value = TextEditingController();
    final fee = TextEditingController(text: "35");
    final courier = TextEditingController();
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
        title: const Text("طلب توصيل جديد"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(customer, "اسم العميل"),
              field(phone, "رقم الموبايل", keyboard: TextInputType.phone),
              field(address, "العنوان"),
              field(zone, "المنطقة"),
              field(items, "محتوى الطلب"),
              field(value, "قيمة الطلب (جنيه)", keyboard: TextInputType.number),
              field(fee, "رسوم التوصيل (جنيه)", keyboard: TextInputType.number),
              field(courier, "المندوب (اختياري)"),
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
    if (ok != true || !context.mounted) return;
    if (customer.text.trim().isEmpty || zone.text.trim().isEmpty) {
      snack(context, "اسم العميل والمنطقة مطلوبين");
      return;
    }
    state.addOrder(DeliveryOrder(
      id: newId(),
      customerName: customer.text.trim(),
      phone: phone.text.trim(),
      address: address.text.trim(),
      zone: zone.text.trim(),
      itemsSummary: items.text.trim(),
      orderValue: double.tryParse(value.text.trim()) ?? 0,
      deliveryFee: double.tryParse(fee.text.trim()) ?? 0,
      courier: courier.text.trim(),
      createdAt: DateTime.now(),
    ));
    setState(() => _day = DateTime.now());
  }
}
