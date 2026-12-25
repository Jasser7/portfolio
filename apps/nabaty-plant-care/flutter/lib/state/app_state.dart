import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  List<Plant> plants = [];
  List<CareLogEntry> log = [];
  bool darkMode = false;

  static const _key = 'nabaty_data_v1';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      plants = seedPlants();
      log = seedLog();
    } else {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      plants = (map['plants'] as List)
          .map((e) => Plant.fromJson(e as Map<String, dynamic>))
          .toList();
      log = (map['log'] as List)
          .map((e) => CareLogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      darkMode = map['darkMode'] as bool? ?? false;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'plants': plants.map((e) => e.toJson()).toList(),
        'log': log.map((e) => e.toJson()).toList(),
        'darkMode': darkMode,
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  void toggleDark(bool value) {
    darkMode = value;
    _changed();
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void addPlant(Plant p) {
    plants.insert(
        0,
        Plant(
            id: _newId(),
            name: p.name,
            species: p.species,
            location: p.location,
            waterIntervalDays: p.waterIntervalDays,
            fertilizeIntervalDays: p.fertilizeIntervalDays,
            lastWatered: p.lastWatered,
            lastFertilized: p.lastFertilized,
            notes: p.notes));
    _changed();
  }

  void updatePlant(Plant p) {
    final i = plants.indexWhere((e) => e.id == p.id);
    if (i >= 0) plants[i] = p;
    _changed();
  }

  void deletePlant(String id) {
    plants.removeWhere((e) => e.id == id);
    _changed();
  }

  void markWatered(Plant plant) {
    plant.lastWatered = DateTime.now();
    log.insert(
        0,
        CareLogEntry(
            id: _newId(),
            plantId: plant.id,
            plantName: plant.name,
            type: 'ري',
            date: DateTime.now()));
    _changed();
  }

  void markFertilized(Plant plant) {
    plant.lastFertilized = DateTime.now();
    log.insert(
        0,
        CareLogEntry(
            id: _newId(),
            plantId: plant.id,
            plantName: plant.name,
            type: 'تسميد',
            date: DateTime.now()));
    _changed();
  }

  // ---- Computed stats ----
  List<Plant> get dueToday =>
      plants.where((p) => p.needsCareToday(DateTime.now())).toList();

  int get dueWaterCount =>
      plants.where((p) => p.needsWater(DateTime.now())).length;

  int get dueFertilizeCount =>
      plants.where((p) => p.needsFertilizer(DateTime.now())).length;

  int get careThisWeek {
    final weekAgo = dayOnly(DateTime.now()).subtract(const Duration(days: 7));
    return log.where((e) => !dayOnly(e.date).isBefore(weekAgo)).length;
  }

  List<CareLogEntry> get sortedLog {
    final list = [...log]..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }
}
