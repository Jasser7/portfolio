import "package:flutter_test/flutter_test.dart";
import "package:school_manager/models/models.dart";

void main() {
  group("سعة الفصل", () {
    const classroom = Classroom(id: "c1", name: "فصل", capacity: 2);
    Student st(String id) =>
        Student(id: id, name: "طالب $id", classroomId: "c1", totalFees: 12000);

    test("التسجيل مسموح لحد السعة وبعدها يترفض", () {
      expect(canEnroll([], classroom), isTrue);
      expect(canEnroll([st("1")], classroom), isTrue);
      expect(canEnroll([st("1"), st("2")], classroom), isFalse);
    });
  });

  group("الأقساط والدفعات", () {
    test("تقسيم متساوي والمجموع مضبوط", () {
      final parts = splitFees(
        studentId: "s1",
        total: 10000,
        count: 3,
        firstDue: DateTime(2027, 1, 1),
        idOf: (i) => "i$i",
      );
      expect(parts.length, 3);
      expect(parts.fold(0.0, (s, p) => s + p.amount), 10000);
      expect(parts[0].dueDate, DateTime(2027, 1, 1));
      expect(parts[1].dueDate, DateTime(2027, 2, 1));
      expect(parts[2].dueDate, DateTime(2027, 3, 1));
    });

    test("المتبقي وصحة الدفعة", () {
      const student =
          Student(id: "s1", name: "طالب", classroomId: "c1", totalFees: 12000);
      final payments = [
        Payment(id: "p1", studentId: "s1", amount: 6000, date: DateTime(2027)),
      ];
      expect(studentBalance(student, payments), 6000);
      expect(isValidPayment(student, payments, 6000), isTrue);
      expect(isValidPayment(student, payments, 6001), isFalse);
      expect(isValidPayment(student, payments, 0), isFalse);
    });

    test("المتأخر: الدفعات بتغطي الأقدم أولًا", () {
      final installments = splitFees(
        studentId: "s1",
        total: 12000,
        count: 4,
        firstDue: DateTime(2027, 1, 1),
        idOf: (i) => "i$i",
      );
      // دفع قسط واحد، والنهارده بعد استحقاق قسطين
      final payments = [
        Payment(id: "p1", studentId: "s1", amount: 3000, date: DateTime(2027)),
      ];
      expect(
        overdueAmount(installments, payments, "s1", DateTime(2027, 2, 15)),
        3000,
      );
      // قبل استحقاق التاني مفيش متأخر
      expect(
        overdueAmount(installments, payments, "s1", DateTime(2027, 1, 15)),
        0,
      );
      // دفع جزئي من القسط المتأخر
      final partial = [
        Payment(id: "p1", studentId: "s1", amount: 4500, date: DateTime(2027)),
      ];
      expect(
        overdueAmount(installments, partial, "s1", DateTime(2027, 2, 15)),
        1500,
      );
    });

    test("نسبة التحصيل", () {
      const students = [
        Student(id: "s1", name: "أ", classroomId: "c1", totalFees: 10000),
        Student(id: "s2", name: "ب", classroomId: "c1", totalFees: 10000),
      ];
      final payments = [
        Payment(id: "p1", studentId: "s1", amount: 5000, date: DateTime(2027)),
      ];
      expect(collectionRate(students, payments), 25);
      expect(totalCollected(payments), 5000);
    });
  });

  group("الحضور", () {
    final day = DateTime(2027, 1, 10);
    const students = [
      Student(id: "s1", name: "أ", classroomId: "c1", totalFees: 0),
      Student(id: "s2", name: "ب", classroomId: "c1", totalFees: 0),
      Student(id: "s3", name: "ج", classroomId: "c1", totalFees: 0),
    ];
    final records = [
      AttendanceRecord(studentId: "s1", date: day, present: true),
      AttendanceRecord(studentId: "s2", date: day, present: true),
      AttendanceRecord(studentId: "s3", date: day, present: false),
      AttendanceRecord(
          studentId: "s1",
          date: day.subtract(const Duration(days: 1)),
          present: false),
    ];

    test("نسبة حضور اليوم", () {
      expect(attendanceRateOn(records, students, day), closeTo(66.67, 0.01));
      expect(attendanceOn(records, "s3", day), isFalse);
      expect(attendanceOn(records, "s1", DateTime(2027, 2, 1)), isNull);
    });

    test("نسبة حضور طالب عبر الأيام", () {
      expect(studentAttendanceRate(records, "s1"), 50);
      expect(studentAttendanceRate(records, "s9"), 0);
    });
  });

  group("الدرجات", () {
    final grades = [
      const Grade(id: "g1", studentId: "s1", subject: "عربي", score: 92),
      const Grade(
          id: "g2",
          studentId: "s1",
          subject: "رياضيات",
          score: 44,
          maxScore: 50),
      const Grade(id: "g3", studentId: "s2", subject: "عربي", score: 97),
    ];

    test("متوسط النسبة بيحترم الدرجة النهائية", () {
      expect(averagePercent(grades, "s1"), 90); // 92 و88
      expect(averagePercent(grades, "s9"), isNull);
    });

    test("التقدير وصحة الدرجة", () {
      expect(gradeLetter(95), "ممتاز");
      expect(gradeLetter(85), "جيد جدًا");
      expect(gradeLetter(55), "يحتاج متابعة");
      expect(isValidGrade(100, 100), isTrue);
      expect(isValidGrade(101, 100), isFalse);
      expect(isValidGrade(-1, 100), isFalse);
    });

    test("الأوائل وبحث وJSON", () {
      const students = [
        Student(id: "s1", name: "أحمد", classroomId: "c1", totalFees: 0),
        Student(id: "s2", name: "مريم", classroomId: "c1", totalFees: 0),
      ];
      expect(topStudents(students, grades).first.id, "s2");
      expect(searchStudents(students, "مريم").single.id, "s2");
      final back = Grade.fromJson(grades.first.toJson());
      expect(back.percent, 92);
    });
  });
}
