/// مصروف واحد جوه رحلة.
class TripExpense {
  final String id;
  final String tripId;
  final String title;
  final double amount;
  final String category;
  final DateTime date;

  const TripExpense({
    required this.id,
    required this.tripId,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  TripExpense copyWith({
    String? title,
    double? amount,
    String? category,
    DateTime? date,
  }) {
    return TripExpense(
      id: id,
      tripId: tripId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "tripId": tripId,
        "title": title,
        "amount": amount,
        "category": category,
        "date": date.toIso8601String(),
      };

  factory TripExpense.fromJson(Map<String, dynamic> json) {
    return TripExpense(
      id: json["id"] as String,
      tripId: json["tripId"] as String,
      title: json["title"] as String,
      amount: (json["amount"] as num).toDouble(),
      category: json["category"] as String,
      date: DateTime.parse(json["date"] as String),
    );
  }
}

double totalTripExpenses(List<TripExpense> expenses) =>
    expenses.fold(0.0, (sum, e) => sum + e.amount);

/// تجميع مصروفات الرحلة حسب التصنيف، مرتبة من الأكبر للأصغر.
Map<String, double> tripExpensesByCategory(List<TripExpense> expenses) {
  final result = <String, double>{};
  for (final expense in expenses) {
    result[expense.category] = (result[expense.category] ?? 0) + expense.amount;
  }
  final sorted = result.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return Map.fromEntries(sorted);
}
