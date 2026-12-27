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
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("إنتاج مخبز"),
            actions: [
              IconButton(
                icon: const Icon(Icons.inventory_2_outlined),
                tooltip: "مكون جديد",
                onPressed: () => _ingredientDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.menu_book_outlined),
                tooltip: "وصفة جديدة",
                onPressed: () => _recipeDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.shopping_bag_outlined),
                tooltip: "طلب جديد",
                onPressed: () => _orderDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _batchDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("دفعة إنتاج"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.bakery_dining_outlined),
                  selectedIcon: Icon(Icons.bakery_dining),
                  label: "الإنتاج"),
              NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book),
                  label: "الوصفات"),
              NavigationDestination(
                  icon: Icon(Icons.shopping_bag_outlined),
                  selectedIcon: Icon(Icons.shopping_bag),
                  label: "الطلبات"),
            ],
          ),
          body: switch (_tab) {
            0 => _productionTab(context),
            1 => _recipesTab(context),
            _ => _ordersTab(context),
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
        "تكلفة القطعة بتتحسب من مكونات الوصفة وأسعارها.",
        style: TextStyle(color: Color(0xFFE8C98A)),
      ),
    );
  }

  Widget _productionTab(BuildContext context) {
    final today = DateTime.now();
    final summary =
        daySummary(state.batches, state.recipes, state.ingredients, today);
    final batches = [...state.batches]
      ..sort((a, b) => b.date.compareTo(a.date));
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
              label: "إنتاج النهاردة (قطعة سليمة)",
              value: "${summary.sellable}",
              icon: Icons.bakery_dining,
              color: _accent,
            ),
            StatCard(
              label: "هالك النهاردة",
              value:
                  "${summary.waste} (${summary.wastePercent.toStringAsFixed(1)}%)",
              icon: Icons.delete_outline,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "تكلفة مكونات النهاردة",
              value: "${money(summary.cost)} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "طلبات مستحقة",
              value: "${dueOrders(state.orders, today).length}",
              icon: Icons.shopping_bag_outlined,
              color: Colors.lightBlueAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (batches.isEmpty)
          const EmptyState(
              message: "مفيش دفعات إنتاج لسه", icon: Icons.bakery_dining),
        for (final b in batches) _batchCard(context, b),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _batchCard(BuildContext context, ProductionBatch b) {
    final recipe = state.recipeById(b.recipeId);
    final color = switch (b.status) {
      BatchStatus.planned => Colors.amber,
      BatchStatus.inProgress => Colors.lightBlueAccent,
      BatchStatus.done => Colors.greenAccent,
      BatchStatus.cancelled => Colors.redAccent,
    };
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.bakery_dining, color: _accent),
        ),
        title: Text("${recipe?.name ?? "وصفة محذوفة"} — ${b.batches} دفعة"),
        subtitle: Text(
          "${dateLabel(b.date)} · أنتج ${b.produced} · هالك ${b.waste} "
          "(${b.wastePercent.toStringAsFixed(1)}%)"
          "${recipe == null ? "" : " · تكلفة ${money(batchCost(b, recipe, state.ingredients))} ج"}",
        ),
        trailing: PopupMenuButton<String>(
          tooltip: "إجراءات الدفعة",
          child: Chip(
            label: Text(b.status.label,
                style: TextStyle(color: color, fontSize: 12)),
            side: BorderSide(color: color),
          ),
          onSelected: (v) {
            if (v == "finish") {
              _finishDialog(context, b);
            } else if (v == "delete") {
              state.deleteBatch(b.id);
            } else {
              state.setBatchStatus(
                  b.id, BatchStatus.values.firstWhere((s) => s.name == v));
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
                value: "inProgress", child: Text("بدء الإنتاج")),
            const PopupMenuItem(
                value: "finish", child: Text("إنهاء وتسجيل الهالك")),
            const PopupMenuItem(
                value: "cancelled", child: Text("إلغاء (بيرجع المخزون)")),
            const PopupMenuItem(value: "delete", child: Text("حذف")),
          ],
        ),
      ),
    );
  }

  Widget _recipesTab(BuildContext context) {
    final list = searchRecipes(state.recipes, _query);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث في الوصفات",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش وصفات مطابقة", icon: Icons.menu_book_outlined),
        for (final r in list)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.cake_outlined)),
              title: Text(r.name),
              subtitle: Text(
                "الدفعة ${r.batchYield} قطعة · تكلفة القطعة "
                "${money(unitCost(r, state.ingredients))} ج · بيع "
                "${money(r.salePrice)} ج · ربح القطعة "
                "${money(unitProfit(r, state.ingredients))} ج "
                "(${marginPercent(r, state.ingredients).toStringAsFixed(0)}%)\n"
                "${r.lines.map((l) {
                  final ing = ingredientById(state.ingredients, l.ingredientId);
                  return "${ing?.name ?? ""} ${l.qtyPerBatch} ${ing?.unit ?? ""}";
                }).join(" · ")}",
              ),
              isThreeLine: true,
            ),
          ),
        const SizedBox(height: 16),
        const Text("المخزون",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final ing in state.ingredients)
          Card(
            child: ListTile(
              leading:
                  const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
              title: Text(ing.name),
              subtitle: Text("سعر ${ing.unit}: ${money(ing.costPerUnit)} ج"),
              trailing: Text("${ing.stock.toStringAsFixed(1)} ${ing.unit}",
                  style: TextStyle(
                      color: ing.stock <= 0
                          ? Colors.redAccent
                          : Colors.greenAccent,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _ordersTab(BuildContext context) {
    final orders = [...state.orders]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (orders.isEmpty)
          const EmptyState(
              message: "مفيش طلبات لسه", icon: Icons.shopping_bag_outlined),
        for (final o in orders)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _accent.withValues(alpha: 0.18),
                child: const Icon(Icons.shopping_bag, color: _accent),
              ),
              title: Text(o.customer),
              subtitle: Text(
                "${state.recipeById(o.recipeId)?.name ?? ""} · ${o.qty} قطعة · "
                "التسليم ${dateLabel(o.dueDate)} · الإجمالي ${money(o.total)} ج"
                "${state.recipeById(o.recipeId) == null ? "" : " · ربح متوقع ${money(orderProfit(o, state.recipeById(o.recipeId)!, state.ingredients))} ج"}",
              ),
              trailing: PopupMenuButton<String>(
                tooltip: "حالة الطلب",
                child: Chip(label: Text(o.status.label)),
                onSelected: (v) {
                  if (v == "delete") {
                    state.deleteOrder(o.id);
                  } else {
                    state.setOrderStatus(o.id,
                        OrderStatus.values.firstWhere((s) => s.name == v));
                  }
                },
                itemBuilder: (_) => [
                  for (final s in OrderStatus.values)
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

  Future<void> _ingredientDialog(BuildContext context) async {
    final name = TextEditingController();
    final unit = TextEditingController(text: "كجم");
    final cost = TextEditingController();
    final stock = TextEditingController();
    final ok = await _dialog(
        context,
        "مكون جديد",
        [
          _field(name, "اسم المكون"),
          _field(unit, "الوحدة (كجم / لتر / قطعة)"),
          _field(cost, "تكلفة الوحدة (جنيه)", number: true),
          _field(stock, "المخزون الحالي", number: true),
        ],
        "حفظ");
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addIngredient(Ingredient(
        id: newId(),
        name: name.text.trim(),
        unit: unit.text.trim().isEmpty ? "كجم" : unit.text.trim(),
        costPerUnit: double.tryParse(cost.text.trim()) ?? 0,
        stock: double.tryParse(stock.text.trim()) ?? 0,
      ));
    }
  }

  Future<void> _recipeDialog(BuildContext context) async {
    if (state.ingredients.isEmpty) {
      snack(context, "ضيف مكونات الأول");
      return;
    }
    final name = TextEditingController();
    final price = TextEditingController();
    final yieldCtrl = TextEditingController(text: "24");
    final qtyCtrls = {
      for (final ing in state.ingredients) ing.id: TextEditingController(),
    };
    final ok = await _dialog(
        context,
        "وصفة جديدة",
        [
          _field(name, "اسم المنتج"),
          _field(price, "سعر بيع القطعة (جنيه)", number: true),
          _field(yieldCtrl, "قطع الدفعة الواحدة", number: true),
          const Divider(),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text("كميات المكونات في الدفعة (سيب الفاضي لو مش مستخدم)"),
          ),
          const SizedBox(height: 8),
          for (final ing in state.ingredients)
            _field(qtyCtrls[ing.id]!, "${ing.name} (${ing.unit})",
                number: true),
        ],
        "حفظ");
    if (ok != true || name.text.trim().isEmpty) return;
    final lines = <RecipeLine>[];
    qtyCtrls.forEach((id, c) {
      final q = double.tryParse(c.text.trim()) ?? 0;
      if (q > 0) lines.add(RecipeLine(ingredientId: id, qtyPerBatch: q));
    });
    state.addRecipe(Recipe(
      id: newId(),
      name: name.text.trim(),
      salePrice: double.tryParse(price.text.trim()) ?? 0,
      batchYield: int.tryParse(yieldCtrl.text.trim()) ?? 1,
      lines: lines,
    ));
  }

  Future<void> _batchDialog(BuildContext context) async {
    if (state.recipes.isEmpty) {
      snack(context, "ضيف وصفة الأول");
      return;
    }
    var recipeId = state.recipes.first.id;
    final count = TextEditingController(text: "1");
    var date = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("دفعة إنتاج جديدة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: recipeId,
                  decoration: const InputDecoration(labelText: "الوصفة"),
                  items: [
                    for (final r in state.recipes)
                      DropdownMenuItem(value: r.id, child: Text(r.name)),
                  ],
                  onChanged: (v) => setLocal(() => recipeId = v!),
                ),
                const SizedBox(height: 10),
                _field(count, "عدد الدفعات", number: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(dateLabel(date)),
                  onTap: () async {
                    final picked = await pickDate(context, date);
                    if (picked != null) setLocal(() => date = picked);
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
                child: const Text("بدء وخصم المخزون")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = state.addBatch(ProductionBatch(
      id: newId(),
      recipeId: recipeId,
      date: date,
      batches: int.tryParse(count.text.trim()) ?? 1,
      status: BatchStatus.inProgress,
    ));
    snack(context, error ?? "بدأت الدفعة واتخصمت المكونات من المخزون");
  }

  Future<void> _finishDialog(BuildContext context, ProductionBatch b) async {
    final recipe = state.recipeById(b.recipeId);
    final expected = (recipe?.batchYield ?? 0) * b.batches;
    final produced = TextEditingController(text: "$expected");
    final waste = TextEditingController(text: "0");
    final ok = await _dialog(
        context,
        "إنهاء الدفعة",
        [
          _field(produced, "قطع اتنتجت فعلًا", number: true),
          _field(waste, "قطع هالك", number: true),
        ],
        "إنهاء");
    if (ok == true) {
      state.finishBatch(
        b.id,
        int.tryParse(produced.text.trim()) ?? 0,
        int.tryParse(waste.text.trim()) ?? 0,
      );
    }
  }

  Future<void> _orderDialog(BuildContext context) async {
    if (state.recipes.isEmpty) {
      snack(context, "ضيف وصفة الأول");
      return;
    }
    final customer = TextEditingController();
    final qty = TextEditingController();
    var recipeId = state.recipes.first.id;
    var date = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("طلب جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(customer, "اسم العميل"),
                DropdownButtonFormField<String>(
                  initialValue: recipeId,
                  decoration: const InputDecoration(labelText: "المنتج"),
                  items: [
                    for (final r in state.recipes)
                      DropdownMenuItem(value: r.id, child: Text(r.name)),
                  ],
                  onChanged: (v) => setLocal(() => recipeId = v!),
                ),
                const SizedBox(height: 10),
                _field(qty, "الكمية (قطعة)", number: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text("التسليم: ${dateLabel(date)}"),
                  onTap: () async {
                    final picked = await pickDate(context, date);
                    if (picked != null) setLocal(() => date = picked);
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
                child: const Text("حفظ الطلب")),
          ],
        ),
      ),
    );
    if (ok != true || customer.text.trim().isEmpty) return;
    final recipe = state.recipeById(recipeId)!;
    state.addOrder(BakeryOrder(
      id: newId(),
      customer: customer.text.trim(),
      recipeId: recipeId,
      qty: int.tryParse(qty.text.trim()) ?? 0,
      dueDate: date,
      unitPrice: recipe.salePrice,
    ));
  }
}
