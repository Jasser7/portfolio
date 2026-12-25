import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة العيادة: أطباء ومرضى وخدمات ومواعيد، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "clinic_manager_v1";

  List<Doctor> doctors = [];
  List<Patient> patients = [];
  List<ClinicService> services = [];
  List<Appointment> appointments = [];
  bool loaded = false;

  Doctor? doctorById(String id) {
    for (final d in doctors) {
      if (d.id == id) return d;
    }
    return null;
  }

  Patient? patientById(String id) {
    for (final p in patients) {
      if (p.id == id) return p;
    }
    return null;
  }

  ClinicService? serviceById(String id) {
    for (final s in services) {
      if (s.id == id) return s;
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
      doctors = _list(j["doctors"], Doctor.fromJson);
      patients = _list(j["patients"], Patient.fromJson);
      services = _list(j["services"], ClinicService.fromJson);
      appointments = _list(j["appointments"], Appointment.fromJson);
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
        "doctors": doctors.map((e) => e.toJson()).toList(),
        "patients": patients.map((e) => e.toJson()).toList(),
        "services": services.map((e) => e.toJson()).toList(),
        "appointments": appointments.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addDoctor(Doctor d) {
    doctors = [...doctors, d];
    _changed();
  }

  void addPatient(Patient p) {
    patients = [...patients, p];
    _changed();
  }

  void addService(ClinicService s) {
    services = [...services, s];
    _changed();
  }

  /// إضافة موعد — بيرجع الموعد المتعارض لو فيه تعارض لنفس الطبيب،
  /// و null لو اتضاف بنجاح.
  Appointment? addAppointment(Appointment a) {
    final conflict = findConflict(appointments, a);
    if (conflict != null) return conflict;
    appointments = [...appointments, a];
    _changed();
    return null;
  }

  void setStatus(String id, AppointmentStatus status) {
    appointments = [
      for (final a in appointments)
        if (a.id == id) a.copyWith(status: status) else a,
    ];
    _changed();
  }

  void deleteAppointment(String id) {
    appointments = appointments.where((a) => a.id != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    doctors = const [
      Doctor(id: "d1", name: "د. أحمد سامي (مثال)", specialty: "باطنة"),
      Doctor(id: "d2", name: "د. منى خالد (مثال)", specialty: "أطفال"),
    ];
    patients = const [
      Patient(
          id: "p1", name: "محمود علي (مثال)", phone: "01000000001", age: 34),
      Patient(id: "p2", name: "سارة حسن (مثال)", phone: "01000000002", age: 27),
      Patient(id: "p3", name: "يوسف عمر (مثال)", phone: "01000000003", age: 9),
    ];
    services = const [
      ClinicService(
          id: "s1", name: "كشف عام (مثال)", price: 300, durationMinutes: 30),
      ClinicService(
          id: "s2",
          name: "استشارة متابعة (مثال)",
          price: 150,
          durationMinutes: 15),
      ClinicService(
          id: "s3", name: "كشف أطفال (مثال)", price: 250, durationMinutes: 30),
    ];
    appointments = [
      Appointment(
        id: "a1",
        patientId: "p1",
        doctorId: "d1",
        serviceId: "s1",
        date: today,
        startMinutes: 10 * 60,
        durationMinutes: 30,
        price: 300,
        status: AppointmentStatus.done,
      ),
      Appointment(
        id: "a2",
        patientId: "p2",
        doctorId: "d1",
        serviceId: "s2",
        date: today,
        startMinutes: 10 * 60 + 30,
        durationMinutes: 15,
        price: 150,
        status: AppointmentStatus.inExam,
      ),
      Appointment(
        id: "a3",
        patientId: "p3",
        doctorId: "d2",
        serviceId: "s3",
        date: today,
        startMinutes: 11 * 60,
        durationMinutes: 30,
        price: 250,
      ),
      Appointment(
        id: "a4",
        patientId: "p1",
        doctorId: "d2",
        serviceId: "s2",
        date: today.add(const Duration(days: 1)),
        startMinutes: 12 * 60,
        durationMinutes: 15,
        price: 150,
      ),
    ];
  }
}
