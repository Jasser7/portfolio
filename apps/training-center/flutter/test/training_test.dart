import "package:flutter_test/flutter_test.dart";
import "package:training_center/models/models.dart";

Group grp({
  String id = "g1",
  String instructor = "i1",
  int weekday = 6,
  int start = 960, // 4 العصر
  int duration = 120,
  int capacity = 2,
  String room = "قاعة 1",
}) =>
    Group(
      id: id,
      courseId: "c1",
      instructorId: instructor,
      name: "مجموعة $id",
      weekday: weekday,
      startMinutes: start,
      durationMinutes: duration,
      capacity: capacity,
      room: room,
    );

Enrollment enrollment({
  String id = "e",
  String student = "s1",
  String groupId = "g1",
  double price = 2400,
  double paid = 0,
  DateTime? due,
  EnrollmentStatus status = EnrollmentStatus.active,
}) =>
    Enrollment(
      id: id,
      studentId: student,
      groupId: groupId,
      price: price,
      paidAmount: paid,
      dueDate: due ?? DateTime(2027, 5, 20),
      status: status,
    );

void main() {
  group("منع تعارض المدرب والقاعة", () {
    final existing = [grp()];

    test("نفس المدرب في وقت متداخل تعارض مدرب", () {
      final c = findGroupConflict(
          existing, grp(id: "g2", start: 1020, room: "قاعة 2"));
      expect(c?.kind, ConflictKind.instructor);
      expect(c?.group.id, "g1");
    });

    test("مدرب تاني في نفس القاعة والوقت تعارض قاعة", () {
      final c = findGroupConflict(
          existing, grp(id: "g2", instructor: "i2", start: 1000));
      expect(c?.kind, ConflictKind.room);
    });

    test("مجموعة تبدأ لحظة انتهاء اللي قبلها مش تعارض", () {
      expect(findGroupConflict(existing, grp(id: "g2", start: 1080)), isNull);
    });

    test("يوم مختلف أو قاعة ومدرب مختلفين مش تعارض", () {
      expect(findGroupConflict(existing, grp(id: "g2", weekday: 1)), isNull);
      expect(
        findGroupConflict(
            existing, grp(id: "g2", instructor: "i2", room: "قاعة 9")),
        isNull,
      );
    });
  });

  group("السعة والتسجيل", () {
    test("العدد والمقاعد المتبقية من النشطين بس", () {
      final g = grp(capacity: 3);
      final list = [
        enrollment(id: "1", student: "s1"),
        enrollment(id: "2", student: "s2"),
        enrollment(id: "3", student: "s3", status: EnrollmentStatus.dropped),
        enrollment(id: "4", student: "s4", groupId: "gX"),
      ];
      expect(enrolledCount("g1", list), 2);
      expect(seatsLeft(g, list), 1);
      expect(isFull(g, list), isFalse);
    });

    test("تسجيل مكرر أو مجموعة كاملة بيترفض", () {
      final g = grp(capacity: 2);
      final list = [
        enrollment(id: "1", student: "s1"),
        enrollment(id: "2", student: "s2"),
      ];
      expect(enrollmentError(g, "s1", list), contains("مسجل"));
      expect(enrollmentError(g, "s9", list), contains("كاملة"));
      expect(enrollmentError(grp(capacity: 5), "s9", list), isNull);
    });
  });

  group("المدفوعات والمتأخرات", () {
    final today = DateTime(2027, 5, 10);

    test("الباقي وتصنيف المتأخر", () {
      final late = enrollment(paid: 1200, due: DateTime(2027, 5, 1));
      final notYet =
          enrollment(id: "2", paid: 1200, due: DateTime(2027, 5, 20));
      final settled =
          enrollment(id: "3", paid: 2400, due: DateTime(2027, 5, 1));
      expect(late.balance, 1200);
      expect(late.isOverdue(today), isTrue);
      expect(notYet.isOverdue(today), isFalse);
      expect(settled.isOverdue(today), isFalse);
      expect(totalOverdue([late, notYet, settled], today), 1200);
      expect(totalCollected([late, notYet, settled]), 4800);
    });

    test("المنسحب ما بيتحسبش في المتأخرات ولا باقي الطالب", () {
      final dropped = enrollment(
          paid: 0, due: DateTime(2027, 5, 1), status: EnrollmentStatus.dropped);
      expect(totalOverdue([dropped], today), 0);
      expect(studentBalance("s1", [dropped]), 0);
      expect(
        studentBalance("s1", [enrollment(paid: 400), dropped]),
        2000,
      );
    });
  });

  group("الحضور", () {
    Attendance att(String student, bool present, int day) => Attendance(
          id: "$student-$day",
          groupId: "g1",
          studentId: student,
          date: DateTime(2027, 5, day),
          present: present,
        );

    test("نسبة حضور الطالب والمجموعة", () {
      final list = [
        att("s1", true, 1),
        att("s1", true, 8),
        att("s1", false, 15),
        att("s2", true, 1),
      ];
      expect(attendanceRate("g1", "s1", list), closeTo(66.7, 0.1));
      expect(attendanceRate("g1", "s9", list), 0);
      expect(groupAttendanceRate("g1", list), 75);
      expect(groupAttendanceRate("gX", list), 0);
    });
  });

  group("بحث وحفظ", () {
    test("بحث الطلاب وJSON round-trip", () {
      const students = [
        Student(id: "s1", name: "يوسف أحمد", phone: "01001234567"),
        Student(id: "s2", name: "نورهان علي", phone: "01119876543"),
      ];
      expect(searchStudents(students, "نورهان").single.id, "s2");
      expect(searchStudents(students, "0100").single.id, "s1");
      expect(searchStudents(students, "").length, 2);
      final g = grp();
      final back = Group.fromJson(g.toJson());
      expect(back.endMinutes, 1080);
      expect(back.room, "قاعة 1");
      final e = enrollment(paid: 500, status: EnrollmentStatus.completed);
      expect(Enrollment.fromJson(e.toJson()).balance, 1900);
    });
  });
}
