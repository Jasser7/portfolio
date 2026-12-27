import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFF34D399);

enum _Filter { all, expiring, low, expired }

extension on _Filter {
  String get label => switch (this) {
        _Filter.all => "الكل",
        _Filter.expiring => "قرب انتهاء",
        _Filter.low => "نقص مخزون",
        _Filter.expired => "فيه منتهي",
      };
}

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  _Filter _filter = _Filter.all;
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("إدارة صيدلية"),
            actions: [
              IconButton(
                icon: const Icon(Icons.local_shipping_outlined),
                tooltip: "مورد جديد",
                onPressed: () => _supplierDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _itemDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("صنف جديد"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.medication_outlined),
                selectedIcon: Icon(Icons.medication),
                label: "الأصناف",
              ),
              NavigationDestination(
                icon: Icon(Icons.warning_amber_outlined),
                selectedIcon: Icon(Icons.warning_amber),
                label: "التنبيهات والموردون",
              ),
            ],
          ),
          body: _tab == 0 ? _itemsTab(context) : _alertsTab(context),
        );
      },
    );
  }

  Widget _disclaimer() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1414),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7A2E2E)),
      ),
      child: const Text(
        "تنبيه مهم: ده نموذج تنظيمي للتجربة فقط، مش نظام طبي أو صيدلي "
        "معتمد، ولا يغني عن الأنظمة الرسمية ولا عن إشراف صيدلي مسؤول. "
        "البيانات أمثلة موسومة ومحفوظة على الجهاز بس.",
        style: TextStyle(color: Color(0xFFF2B8B5)),
      ),
    );
  }

  Widget _itemsTab(BuildContext context) {
    final now = DateTime.now();
    var list = searchItems(state.items, _query);
    list = switch (_filter) {
      _Filter.all => list,
      _Filter.expiring => list
          .where((i) => batchesOf(state.batches, i.id)
              .any((b) => b.quantity > 0 && b.isExpiringSoon(now)))
          .toList(),
      _Filter.low =>
        list.where((i) => isLowStock(i, state.batches, now)).toList(),
      _Filter.expired => list
          .where((i) => batchesOf(state.batches, i.id)
              .any((b) => b.quantity > 0 && b.isExpired(now)))
          .toList(),
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _disclaimer(),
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
              label: "أصناف",
              value: "${state.items.length}",
              icon: Icons.medication_outlined,
              color: _accent,
            ),
            StatCard(
              label: "تشغيلات قرب انتهاء",
              value: "${expiringSoonBatches(state.batches, now).length}",
              icon: Icons.schedule,
              color: Colors.orangeAccent,
            ),
            StatCard(
              label: "أصناف ناقصة",
              value: "${lowStockItems(state.items, state.batches, now).length}",
              icon: Icons.trending_down,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "مبيعات اليوم",
              value: "${money(salesRevenueOn(state.sales, now))} ج",
              icon: Icons.point_of_sale_outlined,
              color: Colors.greenAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث باسم الصنف أو التصنيف",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final f in _Filter.values)
              ChoiceChip(
                label: Text(f.label),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش أصناف مطابقة", icon: Icons.medication_outlined),
        for (final item in list) _itemCard(context, item, now),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _itemCard(BuildContext context, Item item, DateTime now) {
    final stock = sellableStock(state.batches, item.id, now);
    final nearest = nearestExpiry(state.batches, item.id, now);
    final low = isLowStock(item, state.batches, now);
    final supplier = state.supplierById(item.supplierId);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.medication, color: _accent),
        ),
        title: Text(item.name),
        subtitle: Text(
          "${item.category} · ${money(item.price)} ج · مخزون صالح $stock"
          "${low ? " (نقص! الحد ${item.minStock})" : ""}\n"
          "${nearest != null ? "أقرب صلاحية ${dateLabel(nearest)}" : "مفيش مخزون صالح"}"
          "${supplier != null ? " · ${supplier.name}" : ""}",
          style: low ? const TextStyle(color: Colors.redAccent) : null,
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "إجراءات",
          onSelected: (action) {
            if (action == "sell") _sellDialog(context, item);
            if (action == "batch") _batchDialog(context, item);
            if (action == "delete") state.deleteItem(item.id);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: "sell", child: Text("بيع (FEFO)")),
            PopupMenuItem(value: "batch", child: Text("إضافة تشغيلة")),
            PopupMenuItem(value: "delete", child: Text("حذف الصنف")),
          ],
        ),
        onLongPress: () => state.deleteItem(item.id),
      ),
    );
  }

  Widget _alertsTab(BuildContext context) {
    final now = DateTime.now();
    final expiring = expiringSoonBatches(state.batches, now);
    final expired = expiredBatches(state.batches, now);
    final low = lowStockItems(state.items, state.batches, now);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _disclaimer(),
        const SizedBox(height: 16),
        Text("قيمة المخزون الصالح بالتكلفة: "
            "${money(inventoryValue(state.batches, now))} ج · "
            "ربح مبيعات اليوم التقديري: "
            "${money(salesProfitOn(state.sales, now))} ج"),
        const SizedBox(height: 20),
        Text("تشغيلات قرب الانتهاء (90 يوم)",
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (expiring.isEmpty) const Text("مفيش تشغيلات قرب الانتهاء."),
        for (final b in expiring)
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule, color: Colors.orangeAccent),
              title: Text(
                  "${state.itemById(b.itemId)?.name ?? ""} — ${b.batchNo}"),
              subtitle:
                  Text("كمية ${b.quantity} · تنتهي ${dateLabel(b.expiry)} "
                      "(${b.daysToExpiry(now)} يوم)"),
            ),
          ),
        const SizedBox(height: 20),
        Text("تشغيلات منتهية (لا تُباع)",
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (expired.isEmpty) const Text("مفيش تشغيلات منتهية."),
        for (final b in expired)
          Card(
            child: ListTile(
              leading: const Icon(Icons.block, color: Colors.redAccent),
              title: Text(
                  "${state.itemById(b.itemId)?.name ?? ""} — ${b.batchNo}"),
              subtitle:
                  Text("كمية ${b.quantity} · انتهت ${dateLabel(b.expiry)}"),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: "حذف التشغيلة",
                onPressed: () => state.deleteBatch(b.id),
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text("نقص المخزون", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (low.isEmpty) const Text("مفيش نقص."),
        for (final i in low)
          Card(
            child: ListTile(
              leading: const Icon(Icons.trending_down, color: Colors.redAccent),
              title: Text(i.name),
              subtitle:
                  Text("مخزون صالح ${sellableStock(state.batches, i.id, now)} "
                      "من حد أدنى ${i.minStock}"),
            ),
          ),
        const SizedBox(height: 20),
        Text("الموردون", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final s in state.suppliers)
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                  child: Icon(Icons.local_shipping_outlined)),
              title: Text(s.name),
              subtitle: Text(s.phone),
              trailing: Text(
                  "${state.items.where((i) => i.supplierId == s.id).length} صنف"),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Future<void> _sellDialog(BuildContext context, Item item) async {
    final qty = TextEditingController(text: "1");
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("بيع: ${item.name}"),
        content: TextField(
          controller: qty,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              labelText: "الكمية (الأقرب انتهاءً يتصرف الأول)"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("بيع")),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final err = state.sell(item.id, int.tryParse(qty.text.trim()) ?? 0);
      snack(context, err ?? "اتسجل البيع");
    }
  }

  Future<void> _batchDialog(BuildContext context, Item item) async {
    final batchNo = TextEditingController();
    final qty = TextEditingController();
    final cost = TextEditingController();
    var expiry = DateTime.now().add(const Duration(days: 365));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text("تشغيلة جديدة: ${item.name}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: batchNo,
                    decoration:
                        const InputDecoration(labelText: "رقم التشغيلة")),
                const SizedBox(height: 10),
                TextField(
                    controller: qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "الكمية")),
                const SizedBox(height: 10),
                TextField(
                    controller: cost,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: "تكلفة شراء الوحدة (ج)")),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text("صلاحية: ${dateLabel(expiry)}"),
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
    if (ok == true && context.mounted) {
      final err = state.addBatch(Batch(
        id: newId(),
        itemId: item.id,
        batchNo: batchNo.text.trim(),
        quantity: int.tryParse(qty.text.trim()) ?? 0,
        expiry: expiry,
        cost: double.tryParse(cost.text.trim()) ?? 0,
      ));
      snack(context, err ?? "اتضافت التشغيلة");
    }
  }

  Future<void> _supplierDialog(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("مورد جديد"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: "اسم المورد")),
            const SizedBox(height: 10),
            TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: "رقم الموبايل")),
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
      state.addSupplier(Supplier(
        id: newId(),
        name: name.text.trim(),
        phone: phone.text.trim(),
      ));
    }
  }

  Future<void> _itemDialog(BuildContext context) async {
    final name = TextEditingController();
    final category = TextEditingController();
    final price = TextEditingController();
    final minStock = TextEditingController(text: "10");
    var supplierId = state.suppliers.isEmpty ? "" : state.suppliers.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("صنف جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: "اسم الصنف")),
                const SizedBox(height: 10),
                TextField(
                    controller: category,
                    decoration: const InputDecoration(labelText: "التصنيف")),
                const SizedBox(height: 10),
                TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: "سعر البيع (ج)")),
                const SizedBox(height: 10),
                TextField(
                    controller: minStock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: "الحد الأدنى للمخزون")),
                if (state.suppliers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: supplierId,
                    decoration: const InputDecoration(labelText: "المورد"),
                    items: [
                      for (final s in state.suppliers)
                        DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ],
                    onChanged: (v) => setLocal(() => supplierId = v!),
                  ),
                ],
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
      state.addItem(Item(
        id: newId(),
        name: name.text.trim(),
        category: category.text.trim(),
        supplierId: supplierId,
        price: double.tryParse(price.text.trim()) ?? 0,
        minStock: int.tryParse(minStock.text.trim()) ?? 10,
      ));
      if (context.mounted) {
        snack(context, "اتضاف الصنف — ضيف له تشغيلة من قائمة الإجراءات");
      }
    }
  }
}
