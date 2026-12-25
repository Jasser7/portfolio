import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

class AppState extends ChangeNotifier {
  static const _key = "booking_manager_v1";

  List<BookingService> services = [];
  List<Employee> employees = [];
  List<Booking> bookings = [];
  bool loaded = false;

  BookingService? serviceById(String id) {
    for (final s in services) {
      if (s.id == id) return s;
    }
    return null;
  }

  Employee? employeeById(String id) {
    for (final e in employees) {
      if (e.id == id) return e;
    }
    return null;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _seed();
      await _persist();
    } else {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      services = _list(j["services"], BookingService.fromJson);
      employees = _list(j["employees"], Employee.fromJson);
      bookings = _list(j["bookings"], Booking.fromJson);
    }
    loaded = true;
    notifyListeners();
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        "services": services.map((e) => e.toJson()).toList(),
        "employees": employees.map((e) => e.toJson()).toList(),
        "bookings": bookings.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addService(BookingService s) {
    services = [...services, s];
    _changed();
  }

  void addEmployee(Employee e) {
    employees = [...employees, e];
    _changed();
  }

  /// إضافة حجز — بيرجع الحجز المتعارض لو الموظف مشغول، و null لو نجح.
  Booking? addBooking(Booking booking) {
    final conflict = findConflict(bookings, booking);
    if (conflict != null) return conflict;
    bookings = [...bookings, booking];
    _changed();
    return null;
  }

  void setStatus(String id, BookingStatus status) {
    bookings = [
      for (final b in bookings)
        if (b.id == id) b.copyWith(status: status) else b,
    ];
    _changed();
  }

  void deleteBooking(String id) {
    bookings = bookings.where((b) => b.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    services = const [
      BookingService(
          id: "s1", name: "قص شعر (مثال)", price: 200, durationMinutes: 45),
      BookingService(
          id: "s2", name: "صبغة (مثال)", price: 600, durationMinutes: 120),
      BookingService(
          id: "s3", name: "تنظيف بشرة (مثال)", price: 450, durationMinutes: 60),
    ];
    employees = const [
      Employee(id: "e1", name: "أستاذ سامح (مثال)", role: "حلاق"),
      Employee(id: "e2", name: "أستاذة رنا (مثال)", role: "أخصائية بشرة"),
    ];
    bookings = [
      Booking(
        id: "b1",
        customerName: "محمد رضا (مثال)",
        phone: "01000000001",
        serviceId: "s1",
        employeeId: "e1",
        date: today,
        startMinutes: 12 * 60,
        durationMinutes: 45,
        price: 200,
        deposit: 100,
        status: BookingStatus.completed,
      ),
      Booking(
        id: "b2",
        customerName: "ليلى حسن (مثال)",
        phone: "01000000002",
        serviceId: "s2",
        employeeId: "e1",
        date: today,
        startMinutes: 14 * 60,
        durationMinutes: 120,
        price: 600,
        deposit: 200,
      ),
      Booking(
        id: "b3",
        customerName: "دينا عمر (مثال)",
        phone: "01000000003",
        serviceId: "s3",
        employeeId: "e2",
        date: today,
        startMinutes: 14 * 60,
        durationMinutes: 60,
        price: 450,
        deposit: 0,
        status: BookingStatus.pending,
      ),
      Booking(
        id: "b4",
        customerName: "كريم سامي (مثال)",
        phone: "01000000004",
        serviceId: "s1",
        employeeId: "e1",
        date: today.add(const Duration(days: 1)),
        startMinutes: 13 * 60,
        durationMinutes: 45,
        price: 200,
        deposit: 50,
      ),
    ];
  }
}
