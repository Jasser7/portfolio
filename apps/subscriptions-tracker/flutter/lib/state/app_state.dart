import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  static const _subsKey = 'subscriptions_v1';
  static const _darkKey = 'dark_mode';

  List<Subscription> subscriptions = [];
  bool darkMode = true;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool(_darkKey) ?? true;
    final raw = prefs.getString(_subsKey);
    if (raw == null) {
      subscriptions = seedSubscriptions(DateTime.now());
      await _save();
    } else {
      subscriptions = (jsonDecode(raw) as List)
          .map((e) => Subscription.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _subsKey, jsonEncode(subscriptions.map((s) => s.toJson()).toList()));
  }

  void addSubscription(Subscription s) {
    subscriptions = [...subscriptions, s];
    _save();
    notifyListeners();
  }

  void deleteSubscription(String id) {
    subscriptions = subscriptions.where((s) => s.id != id).toList();
    _save();
    notifyListeners();
  }

  /// Mark a subscription as renewed: push its date one cycle forward.
  void markRenewed(String id) {
    for (final s in subscriptions) {
      if (s.id == id) s.advanceRenewal();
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
