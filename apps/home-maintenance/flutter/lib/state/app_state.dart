import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  static const _tasksKey = 'maintenance_tasks_v1';
  static const _darkKey = 'dark_mode';

  List<MaintenanceTask> tasks = [];
  bool darkMode = true;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool(_darkKey) ?? true;
    final raw = prefs.getString(_tasksKey);
    if (raw == null) {
      tasks = seedTasks(DateTime.now());
      await _save();
    } else {
      tasks = (jsonDecode(raw) as List)
          .map((e) => MaintenanceTask.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _tasksKey, jsonEncode(tasks.map((t) => t.toJson()).toList()));
  }

  void addTask(MaintenanceTask t) {
    tasks = [...tasks, t];
    _save();
    notifyListeners();
  }

  void deleteTask(String id) {
    tasks = tasks.where((t) => t.id != id).toList();
    _save();
    notifyListeners();
  }

  /// Completing a task reschedules it: next due = today + interval.
  void completeTask(String id) {
    for (final t in tasks) {
      if (t.id == id) t.markDone(DateTime.now());
    }
    _save();
    notifyListeners();
  }

  void toggleDark(bool value) async {
    darkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkKey, value);
    notifyListeners();
  }
}
