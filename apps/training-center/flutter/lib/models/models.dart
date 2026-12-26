// نماذج مركز التدريب — كورسات ومجموعات ومدربون بمنع تعارض المواعيد
// (مدرب أو قاعة)، طلاب وحضور، مدفوعات ومتأخرات.

enum EnrollmentStatus { active, completed, dropped }

extension EnrollmentStatusLabel on EnrollmentStatus {
  String get label => switch (this) {
        EnrollmentStatus.active => "نشط",
        EnrollmentStatus.completed => "خلّص",
        EnrollmentStatus.dropped => "انسحب",
      };
}

/// أيام الأسبوع: 1 = الاتنين ... 7 = الحد (زي DateTime.weekday).
const weekdayLabels = {
  1: "الاتنين",
  2: "التلات",
  3: "الأربع",
  4: "الخميس",
  5: "الجمعة",
  6: "السبت",
  7: "الحد",
};

class Course {
  final String id;
  final String name;
  final double price;
  final int sessions;
  const Course({
    required this.id,
    required this.name,
    required this.price,
    this.sessions = 12,
  });

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "price": price, "sessions": sessions};
  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j["id"] as String,
        name: j["name"] as String,
        price: (j["price"] as num).toDouble(),
        sessions: (j["sessions"] as num?)?.toInt() ?? 12,
      );
}

class Instructor {
  final String id;
  final String name;
  final String specialty;
  const Instructor({required this.id, required this.name, this.specialty = ""});

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "specialty": specialty};
  factory Instructor.fromJson(Map<String, dynamic> j) => Instructor(
        id: j["id"] as String,
        name: j["name"] as String,
        specialty: (j["specialty"] as String?) ?? "",
      );
}

/// مجموعة: حصة أسبوعية ثابتة (يوم + وقت) لمدرب في قاعة.
class Group {
  final String id;
  final String courseId;
  final String instructorId;
  final String name;
  final int weekday; // 1..7
  final int startMinutes;
  final int durationMinutes;
  final int capacity;
  final String room;
  const Group({
    required this.id,
    required this.courseId,
    required this.instructorId,
    required this.name,
    required this.weekday,
    required this.startMinutes,
    this.durationMinutes = 120,
    this.capacity = 20,
    this.room = "",
  });

  int get endMinutes => startMinutes + durationMinutes;

  Map<String, dynamic> toJson() => {
        "id": id,
        "courseId": courseId,
        "instructorId": instructorId,
        "name": name,
        "weekday": weekday,
        "startMinutes": startMinutes,
        "durationMinutes": durationMinutes,
        "capacity": capacity,
        "room": room,
      };
  factory Group.fromJson(Map<String, dynamic> j) => Group(
        id: j["id"] as String,
        courseId: j["courseId"] as String,
        instructorId: j["instructorId"] as String,
        name: j["name"] as String,
        weekday: (j["weekday"] as num).toInt(),
        startMinutes: (j["startMinutes"] as num).toInt(),
        durationMinutes: (j["durationMinutes"] as num?)?.toInt() ?? 120,
        capacity: (j["capacity"] as num?)?.toInt() ?? 20,
        room: (j["room"] as String?) ?? "",
      );
}

class Student {
  final String id;
  final String name;
  final String phone;
  const Student({required this.id, required this.name, this.phone = ""});

  Map<String, dynamic> toJson() => {"id": id, "name": name, "phone": phone};
  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j["id"] as String,
        name: j["name"] as String,
        phone: (j["phone"] as String?) ?? "",
      );
}

class Enrollment {
  final String id;
  final String studentId;
  final String groupId;

  /// سعر الكورس وقت التسجيل.
  final double price;
  final double paidAmount;
  final DateTime dueDate;
  final EnrollmentStatus status;
  const Enrollment({
    required this.id,
    required this.studentId,
    required this.groupId,
    required this.price,
    this.paidAmount = 0,
    required this.dueDate,
    this.status = EnrollmentStatus.active,
  });

  double get balance {
    final rest = price - paidAmount;
    return rest < 0 ? 0 : rest;
  }

  bool isOverdue(DateTime today) =>
      status == EnrollmentStatus.active &&
      balance > 0 &&
      DateTime(dueDate.year, dueDate.month, dueDate.day)
          .isBefore(DateTime(today.year, today.month, today.day));

  Enrollment copyWith({double? paidAmount, EnrollmentStatus? status}) =>
      Enrollment(
        id: id,
        studentId: studentId,
        groupId: groupId,
        price: price,
        paidAmount: paidAmount ?? this.paidAmount,
        dueDate: dueDate,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "studentId": studentId,
        "groupId": groupId,
        "price": price,
        "paidAmount": paidAmount,
        "dueDate": dueDate.toIso8601String(),
        "status": status.name,
      };
  factory Enrollment.fromJson(Map<String, dynamic> j) => Enrollment(
        id: j["id"] as String,
        studentId: j["studentId"] as String,
        groupId: j["groupId"] as String,
        price: (j["price"] as num).toDouble(),
        paidAmount: (j["paidAmount"] as num?)?.toDouble() ?? 0,
        dueDate: DateTime.parse(j["dueDate"] as String),
        status: EnrollmentStatus.values.firstWhere(
          (s) => s.name == j["status"],
          orElse: () => EnrollmentStatus.active,
        ),
      );
}

class Attendance {
  final String id;
  final String groupId;
  final String studentId;
  final DateTime date;
  final bool present;
  const Attendance({
    required this.id,
    required this.groupId,
    required this.studentId,
    required this.date,
    required this.present,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "groupId": groupId,
        "studentId": studentId,
        "date": date.toIso8601String(),
        "present": present,
      };
  factory Attendance.fromJson(Map<String, dynamic> j) => Attendance(
        id: j["id"] as String,
        groupId: j["groupId"] as String,
        studentId: j["studentId"] as String,
        date: DateTime.parse(j["date"] as String),
        present: j["present"] as bool,
      );
}

bool intervalsOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
    aStart < bEnd && bStart < aEnd;

enum ConflictKind { instructor, room }

class GroupConflict {
  final Group group;
  final ConflictKind kind;
  const GroupConflict(this.group, this.kind);
  String get reason =>
      kind == ConflictKind.instructor ? "المدرب مشغول" : "القاعة مشغولة";
}

/// تعارض مجموعة جديدة: نفس المدرب أو نفس القاعة في نفس اليوم
/// ووقت متداخل. بيرجع أول تعارض وسببه، أو null.
GroupConflict? findGroupConflict(List<Group> groups, Group candidate) {
  for (final g in groups) {
    if (g.id == candidate.id || g.weekday != candidate.weekday) continue;
    if (!intervalsOverlap(g.startMinutes, g.endMinutes, candidate.startMinutes,
        candidate.endMinutes)) {
      continue;
    }
    if (g.instructorId == candidate.instructorId) {
      return GroupConflict(g, ConflictKind.instructor);
    }
    if (candidate.room.isNotEmpty && g.room == candidate.room) {
      return GroupConflict(g, ConflictKind.room);
    }
  }
  return null;
}

/// عدد الطلاب النشطين في مجموعة.
int enrolledCount(String groupId, List<Enrollment> enrollments) => enrollments
    .where((e) => e.groupId == groupId && e.status == EnrollmentStatus.active)
    .length;

int seatsLeft(Group group, List<Enrollment> enrollments) {
  final left = group.capacity - enrolledCount(group.id, enrollments);
  return left < 0 ? 0 : left;
}

bool isFull(Group group, List<Enrollment> enrollments) =>
    seatsLeft(group, enrollments) <= 0;

/// سبب رفض تسجيل طالب في مجموعة، أو null لو التسجيل ينفع:
/// مجموعة كاملة أو الطالب مسجل فيها أصلًا.
String? enrollmentError(
  Group group,
  String studentId,
  List<Enrollment> enrollments,
) {
  final duplicate = enrollments.any((e) =>
      e.groupId == group.id &&
      e.studentId == studentId &&
      e.status == EnrollmentStatus.active);
  if (duplicate) return "الطالب مسجل في المجموعة دي أصلًا";
  if (isFull(group, enrollments)) return "المجموعة كاملة العدد";
  return null;
}

/// نسبة حضور طالب في مجموعة (%) — صفر لو لسه مفيش حصص متسجلة.
double attendanceRate(
    String groupId, String studentId, List<Attendance> attendance) {
  final mine = attendance
      .where((a) => a.groupId == groupId && a.studentId == studentId)
      .toList();
  if (mine.isEmpty) return 0;
  return mine.where((a) => a.present).length / mine.length * 100;
}

/// نسبة حضور المجموعة كلها (%).
double groupAttendanceRate(String groupId, List<Attendance> attendance) {
  final all = attendance.where((a) => a.groupId == groupId).toList();
  if (all.isEmpty) return 0;
  return all.where((a) => a.present).length / all.length * 100;
}

double totalCollected(List<Enrollment> enrollments) =>
    enrollments.fold(0.0, (sum, e) => sum + e.paidAmount);

/// متأخرات: باقي التسجيلات النشطة اللي معاد سدادها فات.
double totalOverdue(List<Enrollment> enrollments, DateTime today) => enrollments
    .where((e) => e.isOverdue(today))
    .fold(0.0, (sum, e) => sum + e.balance);

/// باقي مستحقات طالب في كل تسجيلاته النشطة.
double studentBalance(
        String studentId, List<Enrollment> enrollments) =>
    enrollments
        .where((e) =>
            e.studentId == studentId && e.status == EnrollmentStatus.active)
        .fold(0.0, (sum, e) => sum + e.balance);

List<Student> searchStudents(List<Student> students, String query) {
  final q = query.trim();
  if (q.isEmpty) return students;
  return students
      .where((s) => s.name.contains(q) || s.phone.contains(q))
      .toList();
}
