/// حاجة واحدة في قائمة تجهيز الشنطة.
class PackingItem {
  final String id;
  final String tripId;
  final String title;
  final String category;
  final bool packed;

  const PackingItem({
    required this.id,
    required this.tripId,
    required this.title,
    required this.category,
    this.packed = false,
  });

  PackingItem copyWith({String? title, String? category, bool? packed}) {
    return PackingItem(
      id: id,
      tripId: tripId,
      title: title ?? this.title,
      category: category ?? this.category,
      packed: packed ?? this.packed,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "tripId": tripId,
        "title": title,
        "category": category,
        "packed": packed,
      };

  factory PackingItem.fromJson(Map<String, dynamic> json) {
    return PackingItem(
      id: json["id"] as String,
      tripId: json["tripId"] as String,
      title: json["title"] as String,
      category: json["category"] as String,
      packed: (json["packed"] as bool?) ?? false,
    );
  }
}

/// نسبة تجهيز الشنطة (0 لـ 1).
double packingProgress(List<PackingItem> items) {
  if (items.isEmpty) return 0;
  return items.where((i) => i.packed).length / items.length;
}
