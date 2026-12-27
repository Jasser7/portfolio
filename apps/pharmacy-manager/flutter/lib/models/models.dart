// نماذج إدارة صيدلية — نموذج تنظيمي للتجربة فقط،
// مش نظام طبي أو صيدلي معتمد ولا يغني عن الأنظمة الرسمية
// ولا عن إشراف صيدلي مسؤول.

class Supplier {
  final String id;
  final String name;
  final String phone;
  const Supplier({required this.id, required this.name, this.phone = ""});

  Map<String, dynamic> toJson() => {"id": id, "name": name, "phone": phone};
  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
        id: j["id"] as String,
        name: j["name"] as String,
        phone: (j["phone"] as String?) ?? "",
      );
}

class Item {
  final String id;
  final String name;
  final String category;
  final String supplierId;

  /// سعر البيع للوحدة.
  final double price;

  /// الحد الأدنى للمخزون — تحته يطلع تنبيه نقص.
  final int minStock;
  const Item({
    required this.id,
    required this.name,
    this.category = "",
    this.supplierId = "",
    required this.price,
    this.minStock = 10,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "category": category,
        "supplierId": supplierId,
        "price": price,
        "minStock": minStock,
      };
  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: j["id"] as String,
        name: j["name"] as String,
        category: (j["category"] as String?) ?? "",
        supplierId: (j["supplierId"] as String?) ?? "",
        price: (j["price"] as num).toDouble(),
        minStock: (j["minStock"] as num?)?.toInt() ?? 10,
      );
}

/// تشغيلة من صنف: كمية برقم تشغيلة وتاريخ صلاحية وتكلفة شراء.
class Batch {
  final String id;
  final String itemId;
  final String batchNo;
  final int quantity;
  final DateTime expiry;

  /// تكلفة شراء الوحدة.
  final double cost;
  const Batch({
    required this.id,
    required this.itemId,
    required this.batchNo,
    required this.quantity,
    required this.expiry,
    required this.cost,
  });

  Batch copyWith({int? quantity}) => Batch(
        id: id,
        itemId: itemId,
        batchNo: batchNo,
        quantity: quantity ?? this.quantity,
        expiry: expiry,
        cost: cost,
      );

  int daysToExpiry(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final exp = DateTime(expiry.year, expiry.month, expiry.day);
    return exp.difference(today).inDays;
  }

  bool isExpired(DateTime now) => daysToExpiry(now) < 0;

  /// قرب الانتهاء: لسه صالح بس فاضل 90 يوم أو أقل.
  bool isExpiringSoon(DateTime now, {int withinDays = 90}) {
    final d = daysToExpiry(now);
    return d >= 0 && d <= withinDays;
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "itemId": itemId,
        "batchNo": batchNo,
        "quantity": quantity,
        "expiry": expiry.toIso8601String(),
        "cost": cost,
      };
  factory Batch.fromJson(Map<String, dynamic> j) => Batch(
        id: j["id"] as String,
        itemId: j["itemId"] as String,
        batchNo: j["batchNo"] as String,
        quantity: (j["quantity"] as num).toInt(),
        expiry: DateTime.parse(j["expiry"] as String),
        cost: (j["cost"] as num).toDouble(),
      );
}

class Sale {
  final String id;
  final String itemId;
  final int quantity;
  final double revenue;
  final double costTotal;
  final DateTime date;
  const Sale({
    required this.id,
    required this.itemId,
    required this.quantity,
    required this.revenue,
    required this.costTotal,
    required this.date,
  });

  double get profit => revenue - costTotal;

  Map<String, dynamic> toJson() => {
        "id": id,
        "itemId": itemId,
        "quantity": quantity,
        "revenue": revenue,
        "costTotal": costTotal,
        "date": date.toIso8601String(),
      };
  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
        id: j["id"] as String,
        itemId: j["itemId"] as String,
        quantity: (j["quantity"] as num).toInt(),
        revenue: (j["revenue"] as num).toDouble(),
        costTotal: (j["costTotal"] as num).toDouble(),
        date: DateTime.parse(j["date"] as String),
      );
}

List<Batch> batchesOf(List<Batch> batches, String itemId) =>
    batches.where((b) => b.itemId == itemId).toList();

/// المخزون الصالح للبيع (غير المنتهي) لصنف.
int sellableStock(List<Batch> batches, String itemId, DateTime now) =>
    batchesOf(batches, itemId)
        .where((b) => !b.isExpired(now))
        .fold(0, (s, b) => s + b.quantity);

/// كل المخزون بما فيه المنتهي.
int totalStock(List<Batch> batches, String itemId) =>
    batchesOf(batches, itemId).fold(0, (s, b) => s + b.quantity);

bool isLowStock(Item item, List<Batch> batches, DateTime now) =>
    sellableStock(batches, item.id, now) < item.minStock;

/// أقرب تاريخ صلاحية صالح لصنف، أو null.
DateTime? nearestExpiry(List<Batch> batches, String itemId, DateTime now) {
  final valid = batchesOf(batches, itemId)
      .where((b) => !b.isExpired(now) && b.quantity > 0)
      .toList()
    ..sort((a, b) => a.expiry.compareTo(b.expiry));
  return valid.isEmpty ? null : valid.first.expiry;
}

/// خطة صرف FEFO: الأقرب انتهاءً الأول، والمنتهي مستبعد تمامًا.
/// بترجع قائمة (تشغيلة، كمية) أو null لو المخزون الصالح مش كافي.
List<(Batch, int)>? planFefoSale(
  List<Batch> batches,
  String itemId,
  int quantity,
  DateTime now,
) {
  if (quantity <= 0) return null;
  final valid = batchesOf(batches, itemId)
      .where((b) => !b.isExpired(now) && b.quantity > 0)
      .toList()
    ..sort((a, b) => a.expiry.compareTo(b.expiry));
  if (valid.fold(0, (s, b) => s + b.quantity) < quantity) return null;
  final plan = <(Batch, int)>[];
  var remaining = quantity;
  for (final b in valid) {
    if (remaining == 0) break;
    final take = remaining < b.quantity ? remaining : b.quantity;
    plan.add((b, take));
    remaining -= take;
  }
  return plan;
}

/// تنفيذ بيع: بيرجع (التشغيلات بعد الخصم، البيع) أو null لو مرفوض.
(List<Batch>, Sale)? executeSale(
  List<Batch> batches,
  Item item,
  int quantity,
  DateTime now, {
  required String saleId,
}) {
  final plan = planFefoSale(batches, item.id, quantity, now);
  if (plan == null) return null;
  final deduct = {for (final (b, q) in plan) b.id: q};
  final updated = [
    for (final b in batches)
      if (deduct.containsKey(b.id))
        b.copyWith(quantity: b.quantity - deduct[b.id]!)
      else
        b,
  ];
  final costTotal = plan.fold(0.0, (s, e) => s + e.$1.cost * e.$2);
  final sale = Sale(
    id: saleId,
    itemId: item.id,
    quantity: quantity,
    revenue: item.price * quantity,
    costTotal: costTotal,
    date: now,
  );
  return (updated, sale);
}

List<Batch> expiringSoonBatches(List<Batch> batches, DateTime now) =>
    batches.where((b) => b.quantity > 0 && b.isExpiringSoon(now)).toList()
      ..sort((a, b) => a.expiry.compareTo(b.expiry));

List<Batch> expiredBatches(List<Batch> batches, DateTime now) =>
    batches.where((b) => b.quantity > 0 && b.isExpired(now)).toList();

List<Item> lowStockItems(List<Item> items, List<Batch> batches, DateTime now) =>
    items.where((i) => isLowStock(i, batches, now)).toList();

/// قيمة المخزون الصالح بالتكلفة.
double inventoryValue(List<Batch> batches, DateTime now) => batches
    .where((b) => !b.isExpired(now))
    .fold(0.0, (s, b) => s + b.cost * b.quantity);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

double salesRevenueOn(List<Sale> sales, DateTime day) => sales
    .where((s) => sameDay(s.date, day))
    .fold(0.0, (sum, s) => sum + s.revenue);

double salesProfitOn(List<Sale> sales, DateTime day) => sales
    .where((s) => sameDay(s.date, day))
    .fold(0.0, (sum, s) => sum + s.profit);

List<Item> searchItems(List<Item> items, String query) {
  final q = query.trim();
  if (q.isEmpty) return items;
  return items
      .where((i) => i.name.contains(q) || i.category.contains(q))
      .toList();
}
