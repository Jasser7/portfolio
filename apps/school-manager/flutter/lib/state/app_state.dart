import "dart:convert";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/models.dart";

/// حالة المدرسة: فصول وطلاب وأقساط ودفعات وحضور ودرجات، حفظ محلي JSON.
class AppState extends ChangeNotifier {
  static const _key = "school_manager_v1";

  List<Classroom> classrooms = [];
  List<Student> students = [];
  List<Installment> installments = [];
  List<Payment> payments = [];
  List<AttendanceRecord> attendance = [];
  List<Grade> grades = [];
  bool loaded = false;

  Classroom? classroomById(String id) {
    for (final c in classrooms) {
      if (c.id == id) return c;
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
      classrooms = _list(j["classrooms"], Classroom.fromJson);
      students = _list(j["students"], Student.fromJson);
      installments = _list(j["installments"], Installment.fromJson);
      payments = _list(j["payments"], Payment.fromJson);
      attendance = _list(j["attendance"], AttendanceRecord.fromJson);
      grades = _list(j["grades"], Grade.fromJson);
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
        "classrooms": classrooms.map((e) => e.toJson()).toList(),
        "students": students.map((e) => e.toJson()).toList(),
        "installments": installments.map((e) => e.toJson()).toList(),
        "payments": payments.map((e) => e.toJson()).toList(),
        "attendance": attendance.map((e) => e.toJson()).toList(),
        "grades": grades.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void addClassroom(Classroom c) {
    classrooms = [...classrooms, c];
    _changed();
  }

  /// تسجيل طالب مع تقسيم مصروفاته أقساط — بيرجع الخطأ أو null.
  String? addStudent(
    Student student, {
    required int installmentCount,
    required DateTime firstDue,
  }) {
    final classroom = classroomById(student.classroomId);
    if (classroom == null) return "اختار فصل الأول";
    if (!canEnroll(students, classroom)) {
      return "فصل «${classroom.name}» اكتمل (${classroom.capacity} طالب)";
    }
    students = [...students, student];
    installments = [
      ...installments,
      ...splitFees(
        studentId: student.id,
        total: student.totalFees,
        count: installmentCount,
        firstDue: firstDue,
        idOf: (i) => "${student.id}-inst-$i",
      ),
    ];
    _changed();
    return null;
  }

  String? pay(String studentId, double amount) {
    final student = studentById(studentId);
    if (student == null) return "الطالب مش موجود";
    if (!isValidPayment(student, payments, amount)) {
      return "مبلغ غير صالح — المتبقي "
          "${studentBalance(student, payments).toStringAsFixed(0)} ج";
    }
    payments = [
      ...payments,
      Payment(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        studentId: studentId,
        amount: amount,
        date: DateTime.now(),
      ),
    ];
    _changed();
    return null;
  }

  void setAttendance(String studentId, DateTime day, bool present) {
    attendance = [
      for (final r in attendance)
        if (!(r.studentId == studentId && sameDay(r.date, day))) r,
      AttendanceRecord(
        studentId: studentId,
        date: DateTime(day.year, day.month, day.day),
        present: present,
      ),
    ];
    _changed();
  }

  String? addGrade(Grade grade) {
    if (!isValidGrade(grade.score, grade.maxScore)) {
      return "الدرجة لازم تكون بين 0 و${grade.maxScore.toStringAsFixed(0)}";
    }
    grades = [...grades, grade];
    _changed();
    return null;
  }

  void deleteStudent(String id) {
    students = students.where((s) => s.id != id).toList();
    installments = installments.where((i) => i.studentId != id).toList();
    payments = payments.where((p) => p.studentId != id).toList();
    attendance = attendance.where((a) => a.studentId != id).toList();
    grades = grades.where((g) => g.studentId != id).toList();
    _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    classrooms = const [
      Classroom(id: "c1", name: "أولى ابتدائي أ (مثال)", capacity: 30),
      Classroom(id: "c2", name: "ثانية ابتدائي ب (مثال)", capacity: 3),
    ];
    students = const [
      Student(
        id: "st1",
        name: "يوسف عمر (مثال)",
        classroomId: "c1",
        guardianPhone: "01000000001",
        totalFees: 12000,
      ),
      Student(
        id: "st2",
        name: "مريم أحمد (مثال)",
        classroomId: "c1",
        guardianPhone: "01000000002",
        totalFees: 12000,
      ),
      Student(
        id: "st3",
        name: "كريم سامي (مثال)",
        classroomId: "c2",
        guardianPhone: "01000000003",
        totalFees: 10000,
      ),
    ];
    installments = [
      for (final s in students)
        ...splitFees(
          studentId: s.id,
          total: s.totalFees,
          count: 4,
          firstDue: today.subtract(const Duration(days: 60)),
          idOf: (i) => "${s.id}-inst-$i",
        ),
    ];
    payments = [
      Payment(id: "pay1", studentId: "st1", amount: 6000, date: today),
      Payment(id: "pay2", studentId: "st2", amount: 3000, date: today),
    ];
    attendance = [
      AttendanceRecord(studentId: "st1", date: today, present: true),
      AttendanceRecord(studentId: "st2", date: today, present: true),
      AttendanceRecord(studentId: "st3", date: today, present: false),
    ];
    grades = const [
      Grade(id: "g1", studentId: "st1", subject: "عربي", score: 92),
      Grade(id: "g2", studentId: "st1", subject: "رياضيات", score: 88),
      Grade(id: "g3", studentId: "st2", subject: "عربي", score: 97),
      Grade(id: "g4", studentId: "st2", subject: "رياضيات", score: 95),
      Grade(id: "g5", studentId: "st3", subject: "عربي", score: 64),
    ];
  }
}
