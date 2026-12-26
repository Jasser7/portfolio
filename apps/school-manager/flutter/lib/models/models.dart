// نماذج إدارة مدرسة — نموذج محلي للتنظيم والتجربة.

class Classroom {
  final String id;
  final String name;

  /// السعة القصوى لعدد الطلاب.
  final int capacity;
  const Classroom({required this.id, required this.name, this.capacity = 40});

  Map<String, dynamic> toJson() =>
      {"id": id, "name": name, "capacity": capacity};
  factory Classroom.fromJson(Map<String, dynamic> j) => Classroom(
        id: j["id"] as String,
        name: j["name"] as String,
        capacity: (j["capacity"] as num?)?.toInt() ?? 40,
      );
}

class Student {
  final String id;
  final String name;
  final String classroomId;
  final String guardianPhone;

  /// إجمالي المصروفات السنوية.
  final double totalFees;
  const Student({
    required this.id,
    required this.name,
    required this.classroomId,
    this.guardianPhone = "",
    required this.totalFees,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "classroomId": classroomId,
        "guardianPhone": guardianPhone,
        "totalFees": totalFees,
      };
  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j["id"] as String,
        name: j["name"] as String,
        classroomId: j["classroomId"] as String,
        guardianPhone: (j["guardianPhone"] as String?) ?? "",
        totalFees: (j["totalFees"] as num).toDouble(),
      );
}

/// قسط مصروفات بموعد استحقاق.
class Installment {
  final String id;
  final String studentId;
  final double amount;
  final DateTime dueDate;
  const Installment({
    required this.id,
    required this.studentId,
    required this.amount,
    required this.dueDate,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "studentId": studentId,
        "amount": amount,
        "dueDate": dueDate.toIso8601String(),
      };
  factory Installment.fromJson(Map<String, dynamic> j) => Installment(
        id: j["id"] as String,
        studentId: j["studentId"] as String,
        amount: (j["amount"] as num).toDouble(),
        dueDate: DateTime.parse(j["dueDate"] as String),
      );
}

class Payment {
  final String id;
  final String studentId;
  final double amount;
  final DateTime date;
  const Payment({
    required this.id,
    required this.studentId,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "studentId": studentId,
        "amount": amount,
        "date": date.toIso8601String(),
      };
  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j["id"] as String,
        studentId: j["studentId"] as String,
        amount: (j["amount"] as num).toDouble(),
        date: DateTime.parse(j["date"] as String),
      );
}

class AttendanceRecord {
  final String studentId;
  final DateTime date;
  final bool present;
  const AttendanceRecord({
    required this.studentId,
    required this.date,
    required this.present,
  });

  Map<String, dynamic> toJson() => {
        "studentId": studentId,
        "date": date.toIso8601String(),
        "present": present,
      };
  factory AttendanceRecord.fromJson(Map<String, dynamic> j) => AttendanceRecord(
        studentId: j["studentId"] as String,
        date: DateTime.parse(j["date"] as String),
        present: j["present"] as bool,
      );
}

class Grade {
  final String id;
  final String studentId;
  final String subject;
  final double score;
  final double maxScore;
  const Grade({
    required this.id,
    required this.studentId,
    required this.subject,
    required this.score,
    this.maxScore = 100,
  });

  double get percent => maxScore <= 0 ? 0 : score / maxScore * 100;

  Map<String, dynamic> toJson() => {
        "id": id,
        "studentId": studentId,
        "subject": subject,
        "score": score,
        "maxScore": maxScore,
      };
  factory Grade.fromJson(Map<String, dynamic> j) => Grade(
        id: j["id"] as String,
        studentId: j["studentId"] as String,
        subject: j["subject"] as String,
        score: (j["score"] as num).toDouble(),
        maxScore: (j["maxScore"] as num?)?.toDouble() ?? 100,
      );
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

int classSize(List<Student> students, String classroomId) =>
    students.where((s) => s.classroomId == classroomId).length;

/// التسجيل مسموح بس لو الفصل لسه فيه مكان.
bool canEnroll(List<Student> students, Classroom classroom) =>
    classSize(students, classroom.id) < classroom.capacity;

/// تقسيم المصروفات أقساط شهرية متساوية، والباقي من القسمة
/// بيروح لآخر قسط عشان المجموع يبقى مضبوط.
List<Installment> splitFees({
  required String studentId,
  required double total,
  required int count,
  required DateTime firstDue,
  required String Function(int index) idOf,
}) {
  if (count <= 0) return [];
  final base = (total / count * 100).floor() / 100;
  return [
    for (var i = 0; i < count; i++)
      Installment(
        id: idOf(i),
        studentId: studentId,
        amount: i == count - 1 ? total - base * (count - 1) : base,
        dueDate: DateTime(firstDue.year, firstDue.month + i, firstDue.day),
      ),
  ];
}

double paidBy(List<Payment> payments, String studentId) => payments
    .where((p) => p.studentId == studentId)
    .fold(0.0, (s, p) => s + p.amount);

double studentBalance(Student student, List<Payment> payments) =>
    (student.totalFees - paidBy(payments, student.id))
        .clamp(0, double.infinity);

/// دفعة صالحة؟ لازم موجبة وما تتجاوزش المتبقي.
bool isValidPayment(Student student, List<Payment> payments, double amount) =>
    amount > 0 && amount <= studentBalance(student, payments);

/// المتأخر لطالب: أقساط استحقت ولسه ما اتغطتش بالدفعات
/// (الدفعات بتتوزع على الأقساط الأقدم أولًا).
double overdueAmount(
  List<Installment> installments,
  List<Payment> payments,
  String studentId,
  DateTime now,
) {
  final mine = installments.where((i) => i.studentId == studentId).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  var paid = paidBy(payments, studentId);
  var overdue = 0.0;
  for (final inst in mine) {
    final covered = paid >= inst.amount ? inst.amount : paid;
    paid -= covered;
    final unpaid = inst.amount - covered;
    if (unpaid > 0 && inst.dueDate.isBefore(now)) overdue += unpaid;
  }
  return overdue;
}

double totalCollected(List<Payment> payments) =>
    payments.fold(0.0, (s, p) => s + p.amount);

double totalOverdue(
  List<Student> students,
  List<Installment> installments,
  List<Payment> payments,
  DateTime now,
) =>
    students.fold(
      0.0,
      (s, st) => s + overdueAmount(installments, payments, st.id, now),
    );

/// نسبة التحصيل من إجمالي المصروفات.
double collectionRate(List<Student> students, List<Payment> payments) {
  final total = students.fold(0.0, (s, st) => s + st.totalFees);
  if (total <= 0) return 0;
  return totalCollected(payments) / total * 100;
}

bool? attendanceOn(
  List<AttendanceRecord> records,
  String studentId,
  DateTime day,
) {
  for (final r in records) {
    if (r.studentId == studentId && sameDay(r.date, day)) return r.present;
  }
  return null;
}

/// نسبة حضور يوم: الحاضرين من اللي اتسجل لهم حضور.
double attendanceRateOn(
  List<AttendanceRecord> records,
  List<Student> students,
  DateTime day,
) {
  if (students.isEmpty) return 0;
  var present = 0;
  var recorded = 0;
  for (final s in students) {
    final a = attendanceOn(records, s.id, day);
    if (a != null) {
      recorded++;
      if (a) present++;
    }
  }
  if (recorded == 0) return 0;
  return present / recorded * 100;
}

/// نسبة حضور طالب عبر كل الأيام المسجلة.
double studentAttendanceRate(
  List<AttendanceRecord> records,
  String studentId,
) {
  final mine = records.where((r) => r.studentId == studentId).toList();
  if (mine.isEmpty) return 0;
  return mine.where((r) => r.present).length / mine.length * 100;
}

/// متوسط نسبة درجات طالب، أو null لو مفيش درجات.
double? averagePercent(List<Grade> grades, String studentId) {
  final mine = grades.where((g) => g.studentId == studentId).toList();
  if (mine.isEmpty) return null;
  return mine.fold(0.0, (s, g) => s + g.percent) / mine.length;
}

String gradeLetter(double percent) {
  if (percent >= 90) return "ممتاز";
  if (percent >= 80) return "جيد جدًا";
  if (percent >= 70) return "جيد";
  if (percent >= 60) return "مقبول";
  return "يحتاج متابعة";
}

/// درجة صالحة؟ بين صفر والدرجة النهائية.
bool isValidGrade(double score, double maxScore) =>
    maxScore > 0 && score >= 0 && score <= maxScore;

/// الأوائل حسب متوسط النسبة.
List<Student> topStudents(
  List<Student> students,
  List<Grade> grades, {
  int count = 3,
}) {
  final withAvg = students
      .map((s) => (s, averagePercent(grades, s.id)))
      .where((e) => e.$2 != null)
      .toList()
    ..sort((a, b) => b.$2!.compareTo(a.$2!));
  return withAvg.take(count).map((e) => e.$1).toList();
}

List<Student> searchStudents(List<Student> students, String query) {
  final q = query.trim();
  if (q.isEmpty) return students;
  return students
      .where((s) => s.name.contains(q) || s.guardianPhone.contains(q))
      .toList();
}
