/// نشاط واحد في برنامج الرحلة، مربوط بيوم معين.
class ItineraryItem {
  final String id;
  final String tripId;

  /// ترتيب اليوم في الرحلة: 0 = يوم الوصول.
  final int dayOffset;
  final String title;

  /// الوقت كنص "09:30" — بسيط ومرن.
  final String time;
  final String place;
  final String notes;
  final bool done;

  const ItineraryItem({
    required this.id,
    required this.tripId,
    required this.dayOffset,
    required this.title,
    this.time = "",
    this.place = "",
    this.notes = "",
    this.done = false,
  });

  ItineraryItem copyWith({
    int? dayOffset,
    String? title,
    String? time,
    String? place,
    String? notes,
    bool? done,
  }) {
    return ItineraryItem(
      id: id,
      tripId: tripId,
      dayOffset: dayOffset ?? this.dayOffset,
      title: title ?? this.title,
      time: time ?? this.time,
      place: place ?? this.place,
      notes: notes ?? this.notes,
      done: done ?? this.done,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "tripId": tripId,
        "dayOffset": dayOffset,
        "title": title,
        "time": time,
        "place": place,
        "notes": notes,
        "done": done,
      };

  factory ItineraryItem.fromJson(Map<String, dynamic> json) {
    return ItineraryItem(
      id: json["id"] as String,
      tripId: json["tripId"] as String,
      dayOffset: (json["dayOffset"] as num).toInt(),
      title: json["title"] as String,
      time: (json["time"] as String?) ?? "",
      place: (json["place"] as String?) ?? "",
      notes: (json["notes"] as String?) ?? "",
      done: (json["done"] as bool?) ?? false,
    );
  }
}

/// تجميع أنشطة البرنامج حسب اليوم، وكل يوم مرتب بالوقت.
Map<int, List<ItineraryItem>> groupItineraryByDay(List<ItineraryItem> items) {
  final result = <int, List<ItineraryItem>>{};
  for (final item in items) {
    result.putIfAbsent(item.dayOffset, () => []).add(item);
  }
  for (final dayItems in result.values) {
    dayItems.sort((a, b) => a.time.compareTo(b.time));
  }
  final sortedKeys = result.keys.toList()..sort();
  return {for (final key in sortedKeys) key: result[key]!};
}
