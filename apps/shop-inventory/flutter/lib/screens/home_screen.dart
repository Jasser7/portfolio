import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFFBBF24);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  String _category = "الكل";
  bool _onlyLow = false;
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text("مخزون محلي")),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _productDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("منتج جديد"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: "المنتجات"),
              NavigationDestination(
                  icon: Icon(Icons.swap_horiz_outlined),
                  selectedIcon: Icon(Icons.swap_horiz),
                  label: "الحركات"),
            ],
          ),
          body: _tab == 0 ? _productsTab(context) : _movementsTab(context),
        );
      },
    );
  }

  Widget _productsTab(BuildContext context) {
    final low = lowStockProducts(state.products);
    final list = filterProducts(
      state.products,
      query: _query,
      category: _category,
      onlyLowStock: _onlyLow,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.9,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            StatCard(
              label: "قيمة المخزون (شراء)",
              value: "${money(totalStockValue(state.products))} ج",
              icon: Icons.warehouse_outlined,
              color: _accent,
            ),
            StatCard(
              label: "ربح متوقع",
              value: "${money(totalExpectedProfit(state.products))} ج",
              icon: Icons.trending_up,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "إجمالي القطع",
              value: "${totalUnits(state.products)}",
              icon: Icons.inventory_outlined,
              color: Colors.lightBlueAccent,
            ),
            StatCard(
              label: "منتجات ناقصة",
              value: "${low.length}",
              icon: Icons.warning_amber_outlined,
              color: Colors.redAccent,
            ),
          ],
        ),
        if (low.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1414),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF7A2E2E)),
            ),
            child: Text(
              "تنبيه نقص: ${low.map((p) => "${p.name} (${p.quantity})").join("، ")}",
              style: const TextStyle(color: Color(0xFFFFB4A8)),
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث بالاسم أو SKU",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: "الفئة"),
                items: [
                  for (final c in productCategories(state.products))
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _category = v ?? "الكل"),
              ),
            ),
            const SizedBox(width: 12),
            FilterChip(
              label: const Text("الناقص بس"),
              selected: _onlyLow,
              onSelected: (v) => setState(() => _onlyLow = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش منتجات مطابقة", icon: Icons.inventory_2_outlined),
        for (final p in list) _productCard(context, p),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _productCard(BuildContext context, Product p) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (p.isLowStock ? Colors.redAccent : _accent)
              .withValues(alpha: 0.18),
          child: Icon(
            p.isOutOfStock ? Icons.remove_shopping_cart : Icons.inventory_2,
            color: p.isLowStock ? Colors.redAccent : _accent,
          ),
        ),
        title: Text(p.name),
        subtitle: Text(
          "SKU: ${p.sku} · ${p.category}\n"
          "شراء ${money(p.buyPrice)} ج · بيع ${money(p.sellPrice)} ج · "
          "هامش ${(p.marginRatio * 100).toStringAsFixed(0)}%",
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("${p.quantity}",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: p.isLowStock ? Colors.redAccent : null,
                )),
            Text(p.isOutOfStock ? "خلص" : "قطعة",
                style: const TextStyle(fontSize: 12)),
          ],
        ),
        onTap: () => _movementDialog(context, p),
        onLongPress: () => state.deleteProduct(p.id),
      ),
    );
  }

  Widget _movementsTab(BuildContext context) {
    if (state.movements.isEmpty) {
      return const EmptyState(
          message: "لسه مفيش حركات مخزون", icon: Icons.swap_horiz);
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final m in state.movements)
          Card(
            child: ListTile(
              leading: Icon(
                m.type == MovementType.stockIn
                    ? Icons.arrow_downward
                    : Icons.arrow_upward,
                color: m.type == MovementType.stockIn
                    ? Colors.greenAccent
                    : Colors.orangeAccent,
              ),
              title: Text(
                  "${m.type.label} — ${state.productById(m.productId)?.name ?? "منتج محذوف"}"),
              subtitle: Text(
                  "${dateLabel(m.date)}${m.note.isEmpty ? "" : " · ${m.note}"}"),
              trailing: Text(
                "${m.type == MovementType.stockIn ? "+" : "-"}${m.quantity}",
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _productDialog(BuildContext context) async {
    final name = TextEditingController();
    final sku = TextEditingController();
    final category = TextEditingController(text: "عام");
    final buy = TextEditingController();
    final sell = TextEditingController();
    final qty = TextEditingController(text: "0");
    final threshold = TextEditingController(text: "5");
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
        title: const Text("منتج جديد"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(name, "اسم المنتج"),
              field(sku, "SKU (كود المنتج)"),
              field(category, "الفئة"),
              field(buy, "سعر الشراء (جنيه)", keyboard: TextInputType.number),
              field(sell, "سعر البيع (جنيه)", keyboard: TextInputType.number),
              field(qty, "الكمية الابتدائية", keyboard: TextInputType.number),
              field(threshold, "حد تنبيه النقص",
                  keyboard: TextInputType.number),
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
    if (name.text.trim().isEmpty || sku.text.trim().isEmpty) {
      snack(context, "الاسم والـ SKU مطلوبين");
      return;
    }
    final added = state.addProduct(Product(
      id: newId(),
      name: name.text.trim(),
      sku: sku.text.trim(),
      category: category.text.trim().isEmpty ? "عام" : category.text.trim(),
      buyPrice: double.tryParse(buy.text.trim()) ?? 0,
      sellPrice: double.tryParse(sell.text.trim()) ?? 0,
      quantity: int.tryParse(qty.text.trim()) ?? 0,
      lowStockThreshold: int.tryParse(threshold.text.trim()) ?? 5,
    ));
    snack(context, added ? "اتضاف المنتج" : "الـ SKU ده مستخدم قبل كده");
  }

  Future<void> _movementDialog(BuildContext context, Product product) async {
    final qty = TextEditingController(text: "1");
    final note = TextEditingController();
    var type = MovementType.stockIn;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text("حركة مخزون — ${product.name}"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("المتاح دلوقتي: ${product.quantity} قطعة"),
              const SizedBox(height: 12),
              SegmentedButton<MovementType>(
                segments: const [
                  ButtonSegment(
                      value: MovementType.stockIn, label: Text("دخول")),
                  ButtonSegment(
                      value: MovementType.stockOut, label: Text("خروج / بيع")),
                ],
                selected: {type},
                onSelectionChanged: (s) => setLocal(() => type = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "الكمية"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: note,
                decoration:
                    const InputDecoration(labelText: "ملحوظة (اختياري)"),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("تسجيل")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final done = state.recordMovement(StockMovement(
      id: newId(),
      productId: product.id,
      type: type,
      quantity: int.tryParse(qty.text.trim()) ?? 0,
      date: DateTime.now(),
      note: note.text.trim(),
    ));
    snack(
      context,
      done
          ? "اتسجلت الحركة"
          : "الحركة مرفوضة: الكمية لازم تكون موجبة والخروج ما يزيدش عن المتاح",
    );
  }
}
