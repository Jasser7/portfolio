// نماذج مخزون المحل: منتجات وحركات دخول/خروج وحسابات قيمة وربح.

class Product {
  final String id;
  final String name;
  final String sku;
  final String category;
  final double buyPrice;
  final double sellPrice;
  final int quantity;

  /// حد التنبيه: لو الكمية وصلت له أو أقل يظهر تنبيه نقص.
  final int lowStockThreshold;

  const Product({
    required this.id,
    required this.name,
    required this.sku,
    this.category = "عام",
    required this.buyPrice,
    required this.sellPrice,
    this.quantity = 0,
    this.lowStockThreshold = 5,
  });

  bool get isLowStock => quantity <= lowStockThreshold;
  bool get isOutOfStock => quantity <= 0;

  /// قيمة المخزون بسعر الشراء.
  double get stockValue => buyPrice * quantity;

  /// ربح متوقع لو كل الكمية اتباعت بسعر البيع الحالي.
  double get expectedProfit => (sellPrice - buyPrice) * quantity;

  /// هامش الربح على سعر الشراء (0.5 = 50%).
  double get marginRatio =>
      buyPrice <= 0 ? 0 : (sellPrice - buyPrice) / buyPrice;

  Product copyWith({int? quantity, double? buyPrice, double? sellPrice}) {
    return Product(
      id: id,
      name: name,
      sku: sku,
      category: category,
      buyPrice: buyPrice ?? this.buyPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      quantity: quantity ?? this.quantity,
      lowStockThreshold: lowStockThreshold,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "sku": sku,
        "category": category,
        "buyPrice": buyPrice,
        "sellPrice": sellPrice,
        "quantity": quantity,
        "lowStockThreshold": lowStockThreshold,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j["id"] as String,
        name: j["name"] as String,
        sku: j["sku"] as String,
        category: (j["category"] as String?) ?? "عام",
        buyPrice: (j["buyPrice"] as num).toDouble(),
        sellPrice: (j["sellPrice"] as num).toDouble(),
        quantity: (j["quantity"] as num?)?.toInt() ?? 0,
        lowStockThreshold: (j["lowStockThreshold"] as num?)?.toInt() ?? 5,
      );
}

enum MovementType { stockIn, stockOut }

extension MovementTypeLabel on MovementType {
  String get label =>
      this == MovementType.stockIn ? "دخول مخزون" : "خروج / بيع";
}

class StockMovement {
  final String id;
  final String productId;
  final MovementType type;
  final int quantity;
  final DateTime date;
  final String note;

  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.date,
    this.note = "",
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "productId": productId,
        "type": type.name,
        "quantity": quantity,
        "date": date.toIso8601String(),
        "note": note,
      };

  factory StockMovement.fromJson(Map<String, dynamic> j) => StockMovement(
        id: j["id"] as String,
        productId: j["productId"] as String,
        type: MovementType.values.firstWhere((t) => t.name == j["type"],
            orElse: () => MovementType.stockIn),
        quantity: (j["quantity"] as num).toInt(),
        date: DateTime.parse(j["date"] as String),
        note: (j["note"] as String?) ?? "",
      );
}

/// تطبيق حركة على منتج. بيرجع المنتج بعد التعديل، أو null لو الحركة
/// مرفوضة (كمية صفر/سالبة، أو خروج أكبر من المتاح — المخزون ما ينفعش
/// يبقى بالسالب).
Product? applyMovement(Product product, MovementType type, int quantity) {
  if (quantity <= 0) return null;
  if (type == MovementType.stockIn) {
    return product.copyWith(quantity: product.quantity + quantity);
  }
  if (quantity > product.quantity) return null;
  return product.copyWith(quantity: product.quantity - quantity);
}

double totalStockValue(List<Product> products) =>
    products.fold(0.0, (sum, p) => sum + p.stockValue);

double totalExpectedProfit(List<Product> products) =>
    products.fold(0.0, (sum, p) => sum + p.expectedProfit);

double totalSellValue(List<Product> products) =>
    products.fold(0.0, (sum, p) => sum + p.sellPrice * p.quantity);

List<Product> lowStockProducts(List<Product> products) =>
    products.where((p) => p.isLowStock).toList();

int totalUnits(List<Product> products) =>
    products.fold(0, (sum, p) => sum + p.quantity);

/// بحث بالاسم أو SKU + فلترة بالفئة وحالة النقص.
List<Product> filterProducts(
  List<Product> products, {
  String query = "",
  String? category,
  bool onlyLowStock = false,
}) {
  final q = query.trim().toLowerCase();
  return products.where((p) {
    if (q.isNotEmpty &&
        !p.name.toLowerCase().contains(q) &&
        !p.sku.toLowerCase().contains(q)) {
      return false;
    }
    if (category != null && category != "الكل" && p.category != category) {
      return false;
    }
    if (onlyLowStock && !p.isLowStock) return false;
    return true;
  }).toList();
}

List<String> productCategories(List<Product> products) {
  final set = <String>{for (final p in products) p.category};
  return ["الكل", ...set.toList()..sort()];
}

/// SKU مكرر؟ (من غير حساسية لحالة الحروف والمسافات)
bool skuExists(List<Product> products, String sku, {String? excludeId}) {
  final normalized = sku.trim().toLowerCase();
  return products.any(
      (p) => p.id != excludeId && p.sku.trim().toLowerCase() == normalized);
}
