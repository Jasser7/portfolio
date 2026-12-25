import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../data/seed_data.dart";
import "../models/itinerary_item.dart";
import "../models/packing_item.dart";
import "../models/trip.dart";
import "../models/trip_expense.dart";

/// حالة التطبيق: الرحلات وبرامجها ومصروفاتها وقوائم الشنطة.
/// كل حاجة بتتحفظ محليًا بـ shared_preferences على شكل JSON.
class AppState extends ChangeNotifier {
  static const _tripsKey = "rehlaty_trips_v1";
  static const _itineraryKey = "rehlaty_itinerary_v1";
  static const _expensesKey = "rehlaty_expenses_v1";
  static const _packingKey = "rehlaty_packing_v1";
  static const _darkKey = "rehlaty_dark_v1";

  List<Trip> _trips = [];
  List<ItineraryItem> _itinerary = [];
  List<TripExpense> _expenses = [];
  List<PackingItem> _packing = [];
  bool _darkMode = false;
  bool _loaded = false;

  /// الرحلات مرتبة: القادمة الأول (الأقرب)، وبعدين اللي خلصت.
  List<Trip> get trips {
    final sorted = [..._trips]..sort((a, b) {
        final aPast = a.status() == TripStatus.past;
        final bPast = b.status() == TripStatus.past;
        if (aPast != bPast) return aPast ? 1 : -1;
        return a.startDate.compareTo(b.startDate);
      });
    return sorted;
  }

  bool get darkMode => _darkMode;
  bool get loaded => _loaded;

  Trip? tripById(String id) {
    for (final trip in _trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  List<ItineraryItem> itineraryFor(String tripId) =>
      _itinerary.where((i) => i.tripId == tripId).toList();

  List<TripExpense> expensesFor(String tripId) {
    final list = _expenses.where((e) => e.tripId == tripId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<PackingItem> packingFor(String tripId) =>
      _packing.where((i) => i.tripId == tripId).toList();

  double spentFor(String tripId) => totalTripExpenses(expensesFor(tripId));

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final tripsRaw = prefs.getString(_tripsKey);
    if (tripsRaw == null) {
      _trips = seedTrips();
      _itinerary = seedItinerary();
      _expenses = seedExpenses();
      _packing = seedPacking();
      await _saveAll(prefs);
    } else {
      _trips = _decodeList(tripsRaw, Trip.fromJson);
      _itinerary =
          _decodeList(prefs.getString(_itineraryKey), ItineraryItem.fromJson);
      _expenses =
          _decodeList(prefs.getString(_expensesKey), TripExpense.fromJson);
      _packing =
          _decodeList(prefs.getString(_packingKey), PackingItem.fromJson);
    }
    _darkMode = prefs.getBool(_darkKey) ?? false;
    _loaded = true;
    notifyListeners();
  }

  List<T> _decodeList<T>(
      String? raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveAll(SharedPreferences prefs) async {
    await prefs.setString(
        _tripsKey, jsonEncode(_trips.map((e) => e.toJson()).toList()));
    await prefs.setString(
        _itineraryKey, jsonEncode(_itinerary.map((e) => e.toJson()).toList()));
    await prefs.setString(
        _expensesKey, jsonEncode(_expenses.map((e) => e.toJson()).toList()));
    await prefs.setString(
        _packingKey, jsonEncode(_packing.map((e) => e.toJson()).toList()));
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await _saveAll(prefs);
  }

  // ---- رحلات ----

  void addTrip(Trip trip) {
    _trips = [..._trips, trip];
    notifyListeners();
    _persist();
  }

  void updateTrip(Trip trip) {
    _trips = [
      for (final t in _trips)
        if (t.id == trip.id) trip else t,
    ];
    notifyListeners();
    _persist();
  }

  /// حذف رحلة بكل اللي مربوط بيها (برنامج ومصروفات وشنطة).
  void deleteTrip(String id) {
    _trips = _trips.where((t) => t.id != id).toList();
    _itinerary = _itinerary.where((i) => i.tripId != id).toList();
    _expenses = _expenses.where((e) => e.tripId != id).toList();
    _packing = _packing.where((i) => i.tripId != id).toList();
    notifyListeners();
    _persist();
  }

  // ---- برنامج الرحلة ----

  void addItineraryItem(ItineraryItem item) {
    _itinerary = [..._itinerary, item];
    notifyListeners();
    _persist();
  }

  void updateItineraryItem(ItineraryItem item) {
    _itinerary = [
      for (final i in _itinerary)
        if (i.id == item.id) item else i,
    ];
    notifyListeners();
    _persist();
  }

  void toggleItineraryDone(String id) {
    _itinerary = [
      for (final i in _itinerary)
        if (i.id == id) i.copyWith(done: !i.done) else i,
    ];
    notifyListeners();
    _persist();
  }

  void deleteItineraryItem(String id) {
    _itinerary = _itinerary.where((i) => i.id != id).toList();
    notifyListeners();
    _persist();
  }

  // ---- مصروفات الرحلة ----

  void addExpense(TripExpense expense) {
    _expenses = [..._expenses, expense];
    notifyListeners();
    _persist();
  }

  void updateExpense(TripExpense expense) {
    _expenses = [
      for (final e in _expenses)
        if (e.id == expense.id) expense else e,
    ];
    notifyListeners();
    _persist();
  }

  void deleteExpense(String id) {
    _expenses = _expenses.where((e) => e.id != id).toList();
    notifyListeners();
    _persist();
  }

  // ---- قائمة الشنطة ----

  void addPackingItem(PackingItem item) {
    _packing = [..._packing, item];
    notifyListeners();
    _persist();
  }

  void togglePackingItem(String id) {
    _packing = [
      for (final i in _packing)
        if (i.id == id) i.copyWith(packed: !i.packed) else i,
    ];
    notifyListeners();
    _persist();
  }

  void deletePackingItem(String id) {
    _packing = _packing.where((i) => i.id != id).toList();
    notifyListeners();
    _persist();
  }

  // ---- إعدادات وإحصائيات ----

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkKey, value);
  }

  int get upcomingTripsCount =>
      _trips.where((t) => t.status() != TripStatus.past).length;

  int get fullyBookedTripsCount =>
      _trips.where((t) => t.bookingStatus == BookingStatus.fullyBooked).length;

  int get pastTripsCount =>
      _trips.where((t) => t.status() == TripStatus.past).length;

  double get totalBudgetAllTrips =>
      _trips.fold(0.0, (sum, t) => sum + t.budget);

  double get totalSpentAllTrips => totalTripExpenses(_expenses);

  /// أقرب رحلة جاية (للعد التنازلي في الإحصائيات).
  Trip? get nextTrip {
    final upcoming =
        trips.where((t) => t.status() == TripStatus.upcoming).toList();
    return upcoming.isEmpty ? null : upcoming.first;
  }
}
