import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة مركز التدريب: كورسات ومدربون ومجموعات وطلاب وحضور.
class AppState extends ChangeNotifier {
  static const _key = "training_center_v1";

  List<Course> courses = [];
  List<Instructor> instructors = [];
  List<Group> groups = [];
  List<Student> students = [];
  List<Enrollment> enrollments = [];
  List<Attendance> attendance = [];
  bool loaded = false;

  Course? courseById(String id) {
    for (final c in courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  Instructor? instructorById(String id) {
    for (final i in instructors) {
      if (i.id == id) return i;
    }
    return null;
  }

  Group? groupById(String id) {
    for (final g in groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  Student? studentById(String id) {
    for (final s in students) {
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
      courses = _list(j["courses"], Course.fromJson);
      instructors = _list(j["instructors"], Instructor.fromJson);
      groups = _list(j["groups"], Group.fromJson);
      students = _list(j["students"], Student.fromJson);
      enrollments = _list(j["enrollments"], Enrollment.fromJson);
      attendance = _list(j["attendance"], Attendance.fromJson);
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
        "courses": courses.map((e) => e.toJson()).toList(),
        "instructors": instructors.map((e) => e.toJson()).toList(),
        "groups": groups.map((e) => e.toJson()).toList(),
        "students": students.map((e) => e.toJson()).toList(),
        "enrollments": enrollments.map((e) => e.toJson()).toList(),
        "attendance": attendance.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addCourse(Course c) {
    courses = [...courses, c];
    _changed();
  }

  void addInstructor(Instructor i) {
    instructors = [...instructors, i];
    _changed();
  }

  /// إضافة مجموعة — بيرجع التعارض لو المدرب أو القاعة مشغولين.
  GroupConflict? addGroup(Group g) {
    final conflict = findGroupConflict(groups, g);
    if (conflict != null) return conflict;
    groups = [...groups, g];
    _changed();
    return null;
  }

  void deleteGroup(String id) {
    groups = groups.where((g) => g.id != id).toList();
    enrollments = enrollments.where((e) => e.groupId != id).toList();
    attendance = attendance.where((a) => a.groupId != id).toList();
    _changed();
  }

  void addStudent(Student s) {
    students = [...students, s];
    _changed();
  }

  /// تسجيل طالب في مجموعة — بيرجع سبب الرفض أو null عند النجاح.
  String? enroll(Enrollment e) {
    final group = groupById(e.groupId);
    if (group == null) return "المجموعة مش موجودة";
    final error = enrollmentError(group, e.studentId, enrollments);
    if (error != null) return error;
    enrollments = [...enrollments, e];
    _changed();
    return null;
  }

  void setEnrollmentStatus(String id, EnrollmentStatus status) {
    enrollments = [
      for (final e in enrollments)
        if (e.id == id) e.copyWith(status: status) else e,
    ];
    _changed();
  }

  /// دفعة على تسجيل — بيرجع خطأ لو المبلغ أكبر من الباقي.
  String? addPayment(String enrollmentId, double amount) {
    final e = enrollments.where((x) => x.id == enrollmentId).firstOrNull;
    if (e == null) return "التسجيل مش موجود";
    if (amount <= 0) return "المبلغ لازم يكون أكبر من صفر";
    if (amount > e.balance) {
      return "المبلغ أكبر من الباقي (${e.balance} ج)";
    }
    enrollments = [
      for (final x in enrollments)
        if (x.id == enrollmentId)
          x.copyWith(paidAmount: x.paidAmount + amount)
        else
          x,
    ];
    _changed();
    return null;
  }

  /// تسجيل حضور/غياب — لو اتسجل قبل كده في نفس اليوم بيتبدل.
  void recordAttendance(Attendance a) {
    attendance = [
      for (final x in attendance)
        if (!(x.groupId == a.groupId &&
            x.studentId == a.studentId &&
            x.date.year == a.date.year &&
            x.date.month == a.date.month &&
            x.date.day == a.date.day))
          x,
      a,
    ];
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    courses = const [
      Course(id: "c1", name: "إنجليزي عام (مثال)", price: 2400, sessions: 16),
      Course(id: "c2", name: "برمجة Flutter (مثال)", price: 4500, sessions: 20),
      Course(id: "c3", name: "محاسبة عملية (مثال)", price: 3000, sessions: 12),
    ];
    instructors = const [
      Instructor(id: "i1", name: "أ. هبة سامي (مثال)", specialty: "إنجليزي"),
      Instructor(id: "i2", name: "م. عمر فاروق (مثال)", specialty: "برمجة"),
      Instructor(id: "i3", name: "أ. رامي حسن (مثال)", specialty: "محاسبة"),
    ];
    groups = const [
      Group(
        id: "g1",
        courseId: "c1",
        instructorId: "i1",
        name: "إنجليزي A — مجموعة 1 (مثال)",
        weekday: 6,
        startMinutes: 16 * 60,
        capacity: 15,
        room: "قاعة 1",
      ),
      Group(
        id: "g2",
        courseId: "c2",
        instructorId: "i2",
        name: "Flutter — مجموعة 1 (مثال)",
        weekday: 6,
        startMinutes: 18 * 60 + 30,
        capacity: 12,
        room: "قاعة 1",
      ),
      Group(
        id: "g3",
        courseId: "c3",
        instructorId: "i3",
        name: "محاسبة — مجموعة 1 (مثال)",
        weekday: 2,
        startMinutes: 17 * 60,
        capacity: 20,
        room: "قاعة 2",
      ),
    ];
    students = const [
      Student(id: "s1", name: "يوسف أحمد (مثال)", phone: "01000000001"),
      Student(id: "s2", name: "نورهان علي (مثال)", phone: "01000000002"),
      Student(id: "s3", name: "كريم وليد (مثال)", phone: "01000000003"),
      Student(id: "s4", name: "مريم خالد (مثال)", phone: "01000000004"),
    ];
    enrollments = [
      Enrollment(
        id: "e1",
        studentId: "s1",
        groupId: "g1",
        price: 2400,
        paidAmount: 2400,
        dueDate: today.subtract(const Duration(days: 20)),
      ),
      Enrollment(
        id: "e2",
        studentId: "s2",
        groupId: "g1",
        price: 2400,
        paidAmount: 1200,
        dueDate: today.subtract(const Duration(days: 5)),
      ),
      Enrollment(
        id: "e3",
        studentId: "s3",
        groupId: "g2",
        price: 4500,
        paidAmount: 2000,
        dueDate: today.add(const Duration(days: 15)),
      ),
      Enrollment(
        id: "e4",
        studentId: "s4",
        groupId: "g3",
        price: 3000,
        paidAmount: 3000,
        dueDate: today.subtract(const Duration(days: 10)),
      ),
    ];
    attendance = [
      for (var w = 3; w >= 1; w--) ...[
        Attendance(
            id: "a-g1-s1-$w",
            groupId: "g1",
            studentId: "s1",
            date: today.subtract(Duration(days: 7 * w)),
            present: true),
        Attendance(
            id: "a-g1-s2-$w",
            groupId: "g1",
            studentId: "s2",
            date: today.subtract(Duration(days: 7 * w)),
            present: w != 2),
      ],
    ];
  }
}
