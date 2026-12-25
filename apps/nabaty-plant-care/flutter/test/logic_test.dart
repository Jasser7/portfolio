import 'package:flutter_test/flutter_test.dart';
import 'package:nabaty_plant_care/models/models.dart';

Plant samplePlant() => Plant(
      id: 'p1',
      name: 'مونستيرا',
      species: 'مونستيرا',
      location: 'الصالون',
      waterIntervalDays: 7,
      fertilizeIntervalDays: 30,
      lastWatered: DateTime(2026, 1, 1),
      lastFertilized: DateTime(2026, 1, 1),
    );

void main() {
  test('next watering is last watered plus interval', () {
    final plant = samplePlant();
    expect(plant.nextWatering, DateTime(2026, 1, 8));
    expect(plant.nextFertilizing, DateTime(2026, 1, 31));
  });

  test('due-today and overdue detection', () {
    final plant = samplePlant();
    expect(plant.needsWater(DateTime(2026, 1, 7)), isFalse);
    expect(plant.needsWater(DateTime(2026, 1, 8)), isTrue);
    expect(plant.daysUntilWatering(DateTime(2026, 1, 10)), -2);
    expect(dueLabel(-2), 'متأخر 2 يوم');
    expect(dueLabel(0), 'النهاردة');
  });

  test('plant JSON round-trip keeps schedule', () {
    final plant = samplePlant();
    final restored = Plant.fromJson(plant.toJson());
    expect(restored.waterIntervalDays, 7);
    expect(restored.nextWatering, plant.nextWatering);
  });

  test('care log entry JSON round-trip', () {
    final entry = CareLogEntry(
      id: 'l1',
      plantId: 'p1',
      plantName: 'مونستيرا',
      type: 'ري',
      date: DateTime(2026, 1, 5),
    );
    final restored = CareLogEntry.fromJson(entry.toJson());
    expect(restored.type, 'ري');
    expect(restored.date, DateTime(2026, 1, 5));
  });
}
