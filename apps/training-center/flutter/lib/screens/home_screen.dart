import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFFB7185);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("مركز تدريب"),
            actions: [
              IconButton(
                icon: const Icon(Icons.school_outlined),
                tooltip: "كورس / مدرب",
                onPressed: () => _courseInstructorDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.person_add_alt),
                tooltip: "طالب جديد",
                onPressed: () => _studentDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.how_to_reg_outlined),
                tooltip: "تسجيل طالب في مجموعة",
                onPressed: () => _enrollDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _groupDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("مجموعة جديدة"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: "المجموعات"),
              NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: "الطلاب"),
            ],
          ),
          body: _tab == 0 ? _groupsTab(context) : _studentsTab(context),
        );
      },
    );
  }

  Widget _note() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2110),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6B5518)),
      ),
      child: const Text(
        "البيانات اللي شايفها أمثلة موسومة، وكل حاجة محفوظة على الجهاز بس. "
        "المجموعات بتتمنع لو المدرب أو القاعة مشغولين في نفس الوقت.",
        style: TextStyle(color: Color(0xFFE8C98A)),
      ),
    );
  }

  Widget _groupsTab(BuildContext context) {
    final today = DateTime.now();
    final activeStudents = state.enrollments
        .where((e) => e.status == EnrollmentStatus.active)
        .length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _note(),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.9,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            StatCard(
              label: "مجموعات شغالة",
              value: "${state.groups.length}",
              icon: Icons.groups_outlined,
              color: _accent,
            ),
            StatCard(
              label: "تسجيلات نشطة",
              value: "$activeStudents",
              icon: Icons.how_to_reg_outlined,
              color: Colors.lightBlueAccent,
            ),
            StatCard(
              label: "اتحصّل من الطلاب",
              value: "${money(totalCollected(state.enrollments))} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "متأخرات سداد",
              value: "${money(totalOverdue(state.enrollments, today))} ج",
              icon: Icons.warning_amber_outlined,
              color: Colors.redAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (state.groups.isEmpty)
          const EmptyState(
              message: "مفيش مجموعات لسه", icon: Icons.groups_outlined),
        for (final g in state.groups) _groupCard(context, g),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _groupCard(BuildContext context, Group g) {
    final course = state.courseById(g.courseId);
    final instructor = state.instructorById(g.instructorId);
    final count = enrolledCount(g.id, state.enrollments);
    final rate = groupAttendanceRate(g.id, state.attendance);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.groups, color: _accent),
        ),
        title: Text(g.name),
        subtitle: Text(
          "${course?.name ?? ""} · ${instructor?.name ?? ""}\n"
          "كل ${weekdayLabels[g.weekday]} ${timeLabel(g.startMinutes)} – "
          "${timeLabel(g.endMinutes)} · ${g.room} · "
          "$count/${g.capacity} طالب"
          "${isFull(g, state.enrollments) ? " (كاملة)" : " (فاضل ${seatsLeft(g, state.enrollments)} مكان)"}"
          "${rate > 0 ? " · حضور ${rate.toStringAsFixed(0)}%" : ""}",
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "إجراءات المجموعة",
          onSelected: (v) {
            if (v == "attendance") {
              _attendanceDialog(context, g);
            } else if (v == "delete") {
              state.deleteGroup(g.id);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
                value: "attendance", child: Text("تسجيل حضور النهاردة")),
            PopupMenuItem(value: "delete", child: Text("حذف المجموعة")),
          ],
        ),
      ),
    );
  }

  Widget _studentsTab(BuildContext context) {
    final today = DateTime.now();
    final list = searchStudents(state.students, _query);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث بالاسم أو رقم الموبايل",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش طلاب مطابقين", icon: Icons.person_search),
        for (final s in list) _studentCard(context, s, today),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _studentCard(BuildContext context, Student s, DateTime today) {
    final mine = state.enrollments.where((e) => e.studentId == s.id).toList();
    final balance = studentBalance(s.id, state.enrollments);
    final overdue = mine.any((e) => e.isOverdue(today));
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(s.name),
        subtitle: Text(
          "${s.phone}\n"
          "${mine.map((e) {
            final g = state.groupById(e.groupId);
            final rate = attendanceRate(e.groupId, s.id, state.attendance);
            return "${g?.name ?? ""} (${e.status.label})"
                "${rate > 0 ? " · حضور ${rate.toStringAsFixed(0)}%" : ""}";
          }).join("\n")}"
          "${balance > 0 ? "\nباقي مستحق: ${money(balance)} ج${overdue ? " — متأخر" : ""}" : ""}",
        ),
        isThreeLine: true,
        trailing: mine.isEmpty
            ? null
            : PopupMenuButton<String>(
                tooltip: "إجراءات الطالب",
                onSelected: (v) {
                  final parts = v.split(":");
                  if (parts[0] == "pay") {
                    _paymentDialog(context, parts[1]);
                  } else if (parts[0] == "status") {
                    state.setEnrollmentStatus(
                      parts[1],
                      EnrollmentStatus.values
                          .firstWhere((x) => x.name == parts[2]),
                    );
                  }
                },
                itemBuilder: (_) => [
                  for (final e in mine) ...[
                    PopupMenuItem(
                      value: "pay:${e.id}",
                      child: Text(
                          "دفعة — ${state.groupById(e.groupId)?.name ?? ""} (باقي ${money(e.balance)} ج)"),
                    ),
                    PopupMenuItem(
                      value: "status:${e.id}:completed",
                      child: Text(
                          "خلّص — ${state.groupById(e.groupId)?.name ?? ""}"),
                    ),
                    PopupMenuItem(
                      value: "status:${e.id}:dropped",
                      child: Text(
                          "انسحب — ${state.groupById(e.groupId)?.name ?? ""}"),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Future<bool?> _dialog(
    BuildContext context,
    String title,
    List<Widget> fields,
    String action,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: fields),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action)),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Future<void> _courseInstructorDialog(BuildContext context) async {
    final courseName = TextEditingController();
    final price = TextEditingController();
    final sessions = TextEditingController(text: "12");
    final instructorName = TextEditingController();
    final specialty = TextEditingController();
    final ok = await _dialog(
        context,
        "إضافة كورس أو مدرب",
        [
          _field(courseName, "اسم الكورس (اختياري)"),
          _field(price, "سعر الكورس (جنيه)", number: true),
          _field(sessions, "عدد الحصص", number: true),
          const Divider(height: 28),
          _field(instructorName, "اسم المدرب (اختياري)"),
          _field(specialty, "التخصص"),
        ],
        "حفظ");
    if (ok != true) return;
    if (courseName.text.trim().isNotEmpty) {
      state.addCourse(Course(
        id: newId(),
        name: courseName.text.trim(),
        price: double.tryParse(price.text.trim()) ?? 0,
        sessions: int.tryParse(sessions.text.trim()) ?? 12,
      ));
    }
    if (instructorName.text.trim().isNotEmpty) {
      state.addInstructor(Instructor(
        id: newId(),
        name: instructorName.text.trim(),
        specialty: specialty.text.trim(),
      ));
    }
  }

  Future<void> _studentDialog(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await _dialog(
        context,
        "طالب جديد",
        [
          _field(name, "الاسم"),
          _field(phone, "رقم الموبايل"),
        ],
        "حفظ");
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addStudent(Student(
          id: newId(), name: name.text.trim(), phone: phone.text.trim()));
    }
  }

  Future<void> _groupDialog(BuildContext context) async {
    if (state.courses.isEmpty || state.instructors.isEmpty) {
      snack(context, "ضيف كورس ومدرب الأول");
      return;
    }
    final name = TextEditingController();
    final room = TextEditingController(text: "قاعة 1");
    final capacity = TextEditingController(text: "15");
    final duration = TextEditingController(text: "120");
    var courseId = state.courses.first.id;
    var instructorId = state.instructors.first.id;
    var weekday = 6;
    var start = 16 * 60;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("مجموعة جديدة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(name, "اسم المجموعة"),
                DropdownButtonFormField<String>(
                  initialValue: courseId,
                  decoration: const InputDecoration(labelText: "الكورس"),
                  items: [
                    for (final c in state.courses)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setLocal(() => courseId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: instructorId,
                  decoration: const InputDecoration(labelText: "المدرب"),
                  items: [
                    for (final i in state.instructors)
                      DropdownMenuItem(value: i.id, child: Text(i.name)),
                  ],
                  onChanged: (v) => setLocal(() => instructorId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: weekday,
                  decoration: const InputDecoration(labelText: "يوم الحصة"),
                  items: [
                    for (final e in weekdayLabels.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setLocal(() => weekday = v!),
                ),
                const SizedBox(height: 10),
                _field(room, "القاعة"),
                _field(capacity, "السعة (عدد الطلاب)", number: true),
                _field(duration, "مدة الحصة (دقيقة)", number: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text("تبدأ ${timeLabel(start)}"),
                  onTap: () async {
                    final picked = await pickTimeMinutes(context, start);
                    if (picked != null) setLocal(() => start = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("حفظ المجموعة")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final conflict = state.addGroup(Group(
      id: newId(),
      courseId: courseId,
      instructorId: instructorId,
      name: name.text.trim().isEmpty ? "مجموعة جديدة" : name.text.trim(),
      weekday: weekday,
      startMinutes: start,
      durationMinutes: int.tryParse(duration.text.trim()) ?? 120,
      capacity: int.tryParse(capacity.text.trim()) ?? 15,
      room: room.text.trim(),
    ));
    if (conflict != null) {
      snack(
        context,
        "تعارض: ${conflict.reason} — «${conflict.group.name}» "
        "كل ${weekdayLabels[conflict.group.weekday]} "
        "${timeLabel(conflict.group.startMinutes)} – "
        "${timeLabel(conflict.group.endMinutes)}",
      );
    } else {
      snack(context, "اتضافت المجموعة");
    }
  }

  Future<void> _enrollDialog(BuildContext context) async {
    if (state.students.isEmpty || state.groups.isEmpty) {
      snack(context, "لازم طالب ومجموعة الأول");
      return;
    }
    var studentId = state.students.first.id;
    var groupId = state.groups.first.id;
    final paid = TextEditingController();
    var due = DateTime.now().add(const Duration(days: 30));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("تسجيل طالب في مجموعة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: studentId,
                  decoration: const InputDecoration(labelText: "الطالب"),
                  items: [
                    for (final s in state.students)
                      DropdownMenuItem(value: s.id, child: Text(s.name)),
                  ],
                  onChanged: (v) => setLocal(() => studentId = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: groupId,
                  decoration: const InputDecoration(labelText: "المجموعة"),
                  items: [
                    for (final g in state.groups)
                      DropdownMenuItem(
                        value: g.id,
                        child: Text(
                            "${g.name} (فاضل ${seatsLeft(g, state.enrollments)} مكان)"),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => groupId = v!),
                ),
                const SizedBox(height: 10),
                _field(paid, "المدفوع مقدمًا (جنيه)", number: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text("آخر معاد سداد: ${dateLabel(due)}"),
                  onTap: () async {
                    final picked = await pickDate(context, due);
                    if (picked != null) setLocal(() => due = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("تسجيل")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final group = state.groupById(groupId)!;
    final course = state.courseById(group.courseId);
    final error = state.enroll(Enrollment(
      id: newId(),
      studentId: studentId,
      groupId: groupId,
      price: course?.price ?? 0,
      paidAmount: double.tryParse(paid.text.trim()) ?? 0,
      dueDate: due,
    ));
    snack(context, error ?? "اتسجل الطالب");
  }

  Future<void> _paymentDialog(BuildContext context, String enrollmentId) async {
    final amount = TextEditingController();
    final ok = await _dialog(
        context,
        "دفعة من طالب",
        [
          _field(amount, "المبلغ (جنيه)", number: true),
        ],
        "تسجيل الدفعة");
    if (ok != true || !context.mounted) return;
    final error = state.addPayment(
        enrollmentId, double.tryParse(amount.text.trim()) ?? 0);
    snack(context, error ?? "اتسجلت الدفعة");
  }

  Future<void> _attendanceDialog(BuildContext context, Group g) async {
    final members = state.enrollments
        .where((e) => e.groupId == g.id && e.status == EnrollmentStatus.active)
        .toList();
    if (members.isEmpty) {
      snack(context, "المجموعة مفيهاش طلاب نشطين");
      return;
    }
    final present = {for (final e in members) e.studentId: true};
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text("حضور النهاردة — ${g.name}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final e in members)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(state.studentById(e.studentId)?.name ?? ""),
                    value: present[e.studentId],
                    onChanged: (v) =>
                        setLocal(() => present[e.studentId] = v ?? false),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("حفظ الحضور")),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final today = DateTime.now();
    present.forEach((studentId, isPresent) {
      state.recordAttendance(Attendance(
        id: newId(),
        groupId: g.id,
        studentId: studentId,
        date: DateTime(today.year, today.month, today.day),
        present: isPresent,
      ));
    });
  }
}
