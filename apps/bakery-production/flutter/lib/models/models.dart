// نماذج إنتاج المخبز — وصفات بمكونات (BOM)، دفعات إنتاج، هالك،
// طلبات، وتكلفة وحدة وربح محسوبين من أسعار المكونات.

enum BatchStatus { planned, inProgress, done, cancelled }

extension BatchStatusLabel on BatchStatus {
  String get label => switch (this) {
        BatchStatus.planned => "مخططة",
        BatchStatus.inProgress => "قيد الإنتاج",
        BatchStatus.done => "انتهت",
        BatchStatus.cancelled => "ملغية",
      };
}

enum OrderStatus { fresh, preparing, delivered, cancelled }

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
        OrderStatus.fresh => "جديد",
        OrderStatus.preparing => "قيد التجهيز",
        OrderStatus.delivered => "اتسلّم",
        OrderStatus.cancelled => "ملغي",
      };
}

class Ingredient {
  final String id;
  final String name;
  final String unit; // كجم / لتر / قطعة
  final double costPerUnit;
  final double stock;
  const Ingredient({
    required this.id,
    required this.name,
    this.unit = "كجم",
    required this.costPerUnit,
    this.stock = 0,
  });

  Ingredient copyWith({double? stock, double? costPerUnit}) => Ingredient(
        id: id,
        name: name,
        unit: unit,
        costPerUnit: costPerUnit ?? this.costPerUnit,
        stock: stock ?? this.stock,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "unit": unit,
        "costPerUnit": costPerUnit,
        "stock": stock,
      };
  factory Ingredient.fromJson(Map<String, dynamic> j) => Ingredient(
        id: j["id"] as String,
        name: j["name"] as String,
        unit: (j["unit"] as String?) ?? "كجم",
        costPerUnit: (j["costPerUnit"] as num).toDouble(),
        stock: (j["stock"] as num?)?.toDouble() ?? 0,
      );
}

/// سطر مكون في الوصفة: كمية المكون اللازمة لدفعة واحدة.
class RecipeLine {
  final String ingredientId;
  final double qtyPerBatch;
  const RecipeLine({required this.ingredientId, required this.qtyPerBatch});

  Map<String, dynamic> toJson() =>
      {"ingredientId": ingredientId, "qtyPerBatch": qtyPerBatch};
  factory RecipeLine.fromJson(Map<String, dynamic> j) => RecipeLine(
        ingredientId: j["ingredientId"] as String,
        qtyPerBatch: (j["qtyPerBatch"] as num).toDouble(),
      );
}

/// وصفة منتج: دفعة واحدة بتنتج [batchYield] قطعة.
class Recipe {
  final String id;
  final String name;
  final double salePrice; // سعر بيع القطعة
  final int batchYield; // عدد القطع في الدفعة
  final List<RecipeLine> lines;
  const Recipe({
    required this.id,
    required this.name,
    required this.salePrice,
    required this.batchYield,
    this.lines = const [],
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "salePrice": salePrice,
        "batchYield": batchYield,
        "lines": lines.map((e) => e.toJson()).toList(),
      };
  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        id: j["id"] as String,
        name: j["name"] as String,
        salePrice: (j["salePrice"] as num).toDouble(),
        batchYield: (j["batchYield"] as num).toInt(),
        lines: ((j["lines"] as List<dynamic>?) ?? [])
            .map((e) => RecipeLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ProductionBatch {
  final String id;
  final String recipeId;
  final DateTime date;
  final int batches; // عدد الدفعات
  final int produced; // قطع اتنتجت فعلًا
  final int waste; // قطع هالك
  final BatchStatus status;
  const ProductionBatch({
    required this.id,
    required this.recipeId,
    required this.date,
    required this.batches,
    this.produced = 0,
    this.waste = 0,
    this.status = BatchStatus.planned,
  });

  /// القطع السليمة القابلة للبيع.
  int get sellable => produced - waste < 0 ? 0 : produced - waste;

  /// نسبة الهالك من الإنتاج (%).
  double get wastePercent => produced <= 0 ? 0 : waste / produced * 100;

  ProductionBatch copyWith({BatchStatus? status, int? produced, int? waste}) {
    return ProductionBatch(
      id: id,
      recipeId: recipeId,
      date: date,
      batches: batches,
      produced: produced ?? this.produced,
      waste: waste ?? this.waste,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "recipeId": recipeId,
        "date": date.toIso8601String(),
        "batches": batches,
        "produced": produced,
        "waste": waste,
        "status": status.name,
      };
  factory ProductionBatch.fromJson(Map<String, dynamic> j) => ProductionBatch(
        id: j["id"] as String,
        recipeId: j["recipeId"] as String,
        date: DateTime.parse(j["date"] as String),
        batches: (j["batches"] as num).toInt(),
        produced: (j["produced"] as num?)?.toInt() ?? 0,
        waste: (j["waste"] as num?)?.toInt() ?? 0,
        status: BatchStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => BatchStatus.planned,
        ),
      );
}

class BakeryOrder {
  final String id;
  final String customer;
  final String recipeId;
  final int qty;
  final DateTime dueDate;

  /// سعر القطعة وقت الطلب (بيتثبت حتى لو سعر الوصفة اتغير).
  final double unitPrice;
  final OrderStatus status;
  const BakeryOrder({
    required this.id,
    required this.customer,
    required this.recipeId,
    required this.qty,
    required this.dueDate,
    required this.unitPrice,
    this.status = OrderStatus.fresh,
  });

  double get total => qty * unitPrice;
  bool get isOpen =>
      status == OrderStatus.fresh || status == OrderStatus.preparing;

  BakeryOrder copyWith({OrderStatus? status}) => BakeryOrder(
        id: id,
        customer: customer,
        recipeId: recipeId,
        qty: qty,
        dueDate: dueDate,
        unitPrice: unitPrice,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "customer": customer,
        "recipeId": recipeId,
        "qty": qty,
        "dueDate": dueDate.toIso8601String(),
        "unitPrice": unitPrice,
        "status": status.name,
      };
  factory BakeryOrder.fromJson(Map<String, dynamic> j) => BakeryOrder(
        id: j["id"] as String,
        customer: j["customer"] as String,
        recipeId: j["recipeId"] as String,
        qty: (j["qty"] as num).toInt(),
        dueDate: DateTime.parse(j["dueDate"] as String),
        unitPrice: (j["unitPrice"] as num).toDouble(),
        status: OrderStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => OrderStatus.fresh,
        ),
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

Ingredient? ingredientById(List<Ingredient> all, String id) {
  for (final i in all) {
    if (i.id == id) return i;
  }
  return null;
}

/// تكلفة مكونات دفعة واحدة من الوصفة.
double recipeBatchCost(Recipe recipe, List<Ingredient> ingredients) {
  var sum = 0.0;
  for (final line in recipe.lines) {
    final ing = ingredientById(ingredients, line.ingredientId);
    if (ing != null) sum += line.qtyPerBatch * ing.costPerUnit;
  }
  return sum;
}

/// تكلفة القطعة الواحدة (تكلفة الدفعة ÷ عدد قطعها).
double unitCost(Recipe recipe, List<Ingredient> ingredients) =>
    recipe.batchYield <= 0
        ? 0
        : recipeBatchCost(recipe, ingredients) / recipe.batchYield;

/// ربح القطعة الواحدة قبل الهالك.
double unitProfit(Recipe recipe, List<Ingredient> ingredients) =>
    recipe.salePrice - unitCost(recipe, ingredients);

/// هامش الربح كنسبة من سعر البيع (%).
double marginPercent(Recipe recipe, List<Ingredient> ingredients) =>
    recipe.salePrice <= 0
        ? 0
        : unitProfit(recipe, ingredients) / recipe.salePrice * 100;

/// الكميات المطلوبة من كل مكون لإنتاج [batches] دفعة.
Map<String, double> requiredQuantities(Recipe recipe, int batches) => {
      for (final line in recipe.lines)
        line.ingredientId: line.qtyPerBatch * batches,
    };

/// المكونات الناقصة لإنتاج [batches] دفعة: ingredientId → كمية النقص.
/// فاضية لو المخزون كافي.
Map<String, double> shortages(
  Recipe recipe,
  int batches,
  List<Ingredient> ingredients,
) {
  final result = <String, double>{};
  requiredQuantities(recipe, batches).forEach((id, need) {
    final have = ingredientById(ingredients, id)?.stock ?? 0;
    if (need > have) result[id] = need - have;
  });
  return result;
}

bool canProduce(Recipe recipe, int batches, List<Ingredient> ingredients) =>
    batches > 0 && shortages(recipe, batches, ingredients).isEmpty;

/// خصم كميات الإنتاج من المخزون (بيرجع قائمة جديدة، ما بيعدلش الأصلية).
List<Ingredient> deductStock(
  Recipe recipe,
  int batches,
  List<Ingredient> ingredients,
) {
  final need = requiredQuantities(recipe, batches);
  return [
    for (final ing in ingredients)
      if (need.containsKey(ing.id))
        ing.copyWith(stock: ing.stock - need[ing.id]!)
      else
        ing,
  ];
}

/// إرجاع كميات دفعة ملغية للمخزون.
List<Ingredient> restoreStock(
  Recipe recipe,
  int batches,
  List<Ingredient> ingredients,
) {
  final qty = requiredQuantities(recipe, batches);
  return [
    for (final ing in ingredients)
      if (qty.containsKey(ing.id))
        ing.copyWith(stock: ing.stock + qty[ing.id]!)
      else
        ing,
  ];
}

/// تكلفة دفعة إنتاج فعلية (مكونات كل الدفعات).
double batchCost(
  ProductionBatch batch,
  Recipe recipe,
  List<Ingredient> ingredients,
) =>
    recipeBatchCost(recipe, ingredients) * batch.batches;

/// ربح طلب: الإيراد ناقص تكلفة القطع المطلوبة بسعر تكلفة الوحدة.
double orderProfit(
  BakeryOrder order,
  Recipe recipe,
  List<Ingredient> ingredients,
) =>
    order.total - unitCost(recipe, ingredients) * order.qty;

class DaySummary {
  final int produced;
  final int waste;
  final int sellable;
  final double cost;
  const DaySummary(this.produced, this.waste, this.sellable, this.cost);
  double get wastePercent => produced <= 0 ? 0 : waste / produced * 100;
}

/// ملخص إنتاج يوم: الدفعات المنتهية وقيد الإنتاج بس (الملغية بره).
DaySummary daySummary(
  List<ProductionBatch> batches,
  List<Recipe> recipes,
  List<Ingredient> ingredients,
  DateTime day,
) {
  var produced = 0;
  var waste = 0;
  var cost = 0.0;
  for (final b in batches) {
    if (!sameDay(b.date, day)) continue;
    if (b.status == BatchStatus.cancelled) continue;
    produced += b.produced;
    waste += b.waste;
    final recipe = recipes.where((r) => r.id == b.recipeId).firstOrNull;
    if (recipe != null) cost += batchCost(b, recipe, ingredients);
  }
  return DaySummary(produced, waste, produced - waste, cost);
}

/// طلبات مفتوحة مستحقة النهاردة أو متأخرة.
List<BakeryOrder> dueOrders(List<BakeryOrder> orders, DateTime today) {
  final list = orders
      .where((o) =>
          o.isOpen &&
          !DateTime(o.dueDate.year, o.dueDate.month, o.dueDate.day)
              .isAfter(DateTime(today.year, today.month, today.day)))
      .toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return list;
}

List<Recipe> searchRecipes(List<Recipe> recipes, String query) {
  final q = query.trim();
  if (q.isEmpty) return recipes;
  return recipes.where((r) => r.name.contains(q)).toList();
}
