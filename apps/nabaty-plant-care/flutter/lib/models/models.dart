/// Domain models for Nabaty. Pure Dart (no Flutter imports) so they can be
/// unit-tested without pumping the app.

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class Plant {
  final String id;
  String name;
  String species;
  String location;
  int waterIntervalDays;
  int fertilizeIntervalDays;
  DateTime lastWatered;
  DateTime lastFertilized;
  String notes;

  Plant({
    required this.id,
    required this.name,
    required this.species,
    required this.location,
    required this.waterIntervalDays,
    required this.fertilizeIntervalDays,
    required this.lastWatered,
    required this.lastFertilized,
    this.notes = '',
  });

  DateTime get nextWatering =>
      dayOnly(lastWatered).add(Duration(days: waterIntervalDays));

  DateTime get nextFertilizing =>
      dayOnly(lastFertilized).add(Duration(days: fertilizeIntervalDays));

  /// Days until watering is due (0 = today, negative = overdue).
  int daysUntilWatering(DateTime now) =>
      nextWatering.difference(dayOnly(now)).inDays;

  int daysUntilFertilizing(DateTime now) =>
      nextFertilizing.difference(dayOnly(now)).inDays;

  bool needsWater(DateTime now) => daysUntilWatering(now) <= 0;

  bool needsFertilizer(DateTime now) => daysUntilFertilizing(now) <= 0;

  bool needsCareToday(DateTime now) => needsWater(now) || needsFertilizer(now);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'species': species,
        'location': location,
        'waterIntervalDays': waterIntervalDays,
        'fertilizeIntervalDays': fertilizeIntervalDays,
        'lastWatered': lastWatered.toIso8601String(),
        'lastFertilized': lastFertilized.toIso8601String(),
        'notes': notes,
      };

  factory Plant.fromJson(Map<String, dynamic> j) => Plant(
        id: j['id'] as String,
        name: j['name'] as String,
        species: j['species'] as String,
        location: j['location'] as String,
        waterIntervalDays: (j['waterIntervalDays'] as num).toInt(),
        fertilizeIntervalDays: (j['fertilizeIntervalDays'] as num).toInt(),
        lastWatered: DateTime.parse(j['lastWatered'] as String),
        lastFertilized: DateTime.parse(j['lastFertilized'] as String),
        notes: (j['notes'] as String?) ?? '',
      );
}

class CareLogEntry {
  final String id;
  String plantId;
  String plantName;
  String type; // ري | تسميد
  DateTime date;

  CareLogEntry({
    required this.id,
    required this.plantId,
    required this.plantName,
    required this.type,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'plantId': plantId,
        'plantName': plantName,
        'type': type,
        'date': date.toIso8601String(),
      };

  factory CareLogEntry.fromJson(Map<String, dynamic> j) => CareLogEntry(
        id: j['id'] as String,
        plantId: j['plantId'] as String,
        plantName: j['plantName'] as String,
        type: j['type'] as String,
        date: DateTime.parse(j['date'] as String),
      );
}

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

String dueLabel(int days) {
  if (days < 0) return 'متأخر ${-days} يوم';
  if (days == 0) return 'النهاردة';
  if (days == 1) return 'بكرة';
  return 'بعد $days يوم';
}
