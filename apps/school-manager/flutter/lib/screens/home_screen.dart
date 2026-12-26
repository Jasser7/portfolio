import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFFA78BFA);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = "";
  String? _classFilter;
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("إدارة مدرسة"),
            actions: [
              IconButton(
                icon: const Icon(Icons.meeting_room_outlined),
                tooltip: "فصل جديد",
                onPressed: () => _classroomDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _studentDialog(context),
            icon: const Icon(Icons.person_add_alt),
            label: const Text("طالب جديد"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.school_outlined),
                selectedIcon: Icon(Icons.school),
                label: "الطلاب",
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check),
                label: "حضور اليوم",
              ),
            ],
          ),
          body: _tab == 0 ? _studentsTab(context) : _attendanceTab(context),
        );
      },
    );
  }

  Widget _studentsTab(BuildContext context) {
    final now = DateTime.now();
    var list = searchStudents(state.students, _query);
    if (_classFilter != null) {
      list = list.where((s) => s.classroomId == _classFilter).toList();
    }
    final top = topStudents(state.students, state.grades);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2110),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF6B5518)),
          ),
          child: const Text(
            "نموذج محلي للتنظيم والتجربة، البيانات أمثلة موسومة ومحفوظة "
            "على الجهاز بس. اضغط مطولًا على طالب لحذفه.",
            style: TextStyle(color: Color(0xFFE8C98A)),
          ),
        ),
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
              label: "طلاب",
              value: "${state.students.length}",
              icon: Icons.school_outlined,
              color: _accent,
            ),
            StatCard(
              label: "حضور اليوم",
              value:
                  "${attendanceRateOn(state.attendance, state.students, now).toStringAsFixed(0)}%",
              icon: Icons.fact_check_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label:
                  "محصّل (${collectionRate(state.students, state.payments).toStringAsFixed(0)}%)",
              value: "${money(totalCollected(state.payments))} ج",
              icon: Icons.payments_outlined,
              color: Colors.lightBlueAccent,
            ),
            StatCard(
              label: "أقساط متأخرة",
              value:
                  "${money(totalOverdue(state.students, state.installments, state.payments, now))} ج",
              icon: Icons.warning_amber_outlined,
              color: Colors.redAccent,
            ),
          ],
        ),
        if (top.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            "الأوائل: ${top.map((s) => "${s.name} (${averagePercent(state.grades, s.id)!.toStringAsFixed(0)}%)").join(" · ")}",
            style: const TextStyle(color: _accent),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث باسم الطالب أو رقم ولي الأمر",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text("كل الفصول"),
              selected: _classFilter == null,
              onSelected: (_) => setState(() => _classFilter = null),
            ),
            for (final c in state.classrooms)
              ChoiceChip(
                label: Text(
                    "${c.name} (${classSize(state.students, c.id)}/${c.capacity})"),
                selected: _classFilter == c.id,
                onSelected: (_) => setState(() => _classFilter = c.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش طلاب مطابقين", icon: Icons.school_outlined),
        for (final s in list) _studentCard(context, s, now),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _studentCard(BuildContext context, Student s, DateTime now) {
    final classroom = state.classroomById(s.classroomId);
    final balance = studentBalance(s, state.payments);
    final overdue =
        overdueAmount(state.installments, state.payments, s.id, now);
    final avg = averagePercent(state.grades, s.id);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.person, color: _accent),
        ),
        title: Text(s.name),
        subtitle: Text(
          "${classroom?.name ?? ""} · متبقي ${money(balance)} ج"
          "${overdue > 0 ? " · متأخر ${money(overdue)} ج" : ""}\n"
          "${avg != null ? "متوسط ${avg.toStringAsFixed(0)}% (${gradeLetter(avg)}) · " : ""}"
          "حضور ${studentAttendanceRate(state.attendance, s.id).toStringAsFixed(0)}%",
          style: overdue > 0 ? const TextStyle(color: Colors.redAccent) : null,
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "إجراءات",
          onSelected: (action) {
            if (action == "pay") _payDialog(context, s);
            if (action == "grade") _gradeDialog(context, s);
            if (action == "delete") state.deleteStudent(s.id);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: "pay", child: Text("تسجيل دفعة")),
            PopupMenuItem(value: "grade", child: Text("إضافة درجة")),
            PopupMenuItem(value: "delete", child: Text("حذف الطالب")),
          ],
        ),
        onLongPress: () => state.deleteStudent(s.id),
      ),
    );
  }

  Widget _attendanceTab(BuildContext context) {
    final today = DateTime.now();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          "حضور ${dateLabel(today)} — "
          "${attendanceRateOn(state.attendance, state.students, today).toStringAsFixed(0)}%",
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (state.students.isEmpty)
          const EmptyState(message: "مفيش طلاب", icon: Icons.school_outlined),
        for (final s in state.students)
          Card(
            child: SwitchListTile(
              title: Text(s.name),
              subtitle: Text(state.classroomById(s.classroomId)?.name ?? ""),
              value: attendanceOn(state.attendance, s.id, today) ?? false,
              onChanged: (v) => state.setAttendance(s.id, today, v),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }

  Future<void> _payDialog(BuildContext context, Student s) async {
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("دفعة: ${s.name}"),
        content: TextField(
          controller: amount,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText:
                  "المبلغ (المتبقي ${money(studentBalance(s, state.payments))} ج)"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("حفظ")),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final err = state.pay(s.id, double.tryParse(amount.text.trim()) ?? 0);
      snack(context, err ?? "اتسجلت الدفعة");
    }
  }

  Future<void> _gradeDialog(BuildContext context, Student s) async {
    final subject = TextEditingController();
    final score = TextEditingController();
    final maxScore = TextEditingController(text: "100");
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("درجة: ${s.name}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: subject,
                decoration: const InputDecoration(labelText: "المادة")),
            const SizedBox(height: 10),
            TextField(
                controller: score,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "الدرجة")),
            const SizedBox(height: 10),
            TextField(
                controller: maxScore,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: "الدرجة النهائية")),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("حفظ")),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final err = state.addGrade(Grade(
        id: newId(),
        studentId: s.id,
        subject: subject.text.trim(),
        score: double.tryParse(score.text.trim()) ?? -1,
        maxScore: double.tryParse(maxScore.text.trim()) ?? 100,
      ));
      snack(context, err ?? "اتسجلت الدرجة");
    }
  }

  Future<void> _classroomDialog(BuildContext context) async {
    final name = TextEditingController();
    final capacity = TextEditingController(text: "40");
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("فصل جديد"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: "اسم الفصل")),
            const SizedBox(height: 10),
            TextField(
                controller: capacity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "السعة القصوى")),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("إلغاء")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("حفظ")),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addClassroom(Classroom(
        id: newId(),
        name: name.text.trim(),
        capacity: int.tryParse(capacity.text.trim()) ?? 40,
      ));
    }
  }

  Future<void> _studentDialog(BuildContext context) async {
    if (state.classrooms.isEmpty) {
      snack(context, "ضيف فصل الأول");
      return;
    }
    final name = TextEditingController();
    final phone = TextEditingController();
    final fees = TextEditingController(text: "12000");
    final installments = TextEditingController(text: "4");
    var classroomId = state.classrooms.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("طالب جديد"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: "اسم الطالب")),
                const SizedBox(height: 10),
                TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: "رقم ولي الأمر")),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: classroomId,
                  decoration: const InputDecoration(labelText: "الفصل"),
                  items: [
                    for (final c in state.classrooms)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(
                            "${c.name} (${classSize(state.students, c.id)}/${c.capacity})"),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => classroomId = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: fees,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: "إجمالي المصروفات (ج)")),
                const SizedBox(height: 10),
                TextField(
                    controller: installments,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: "عدد الأقساط الشهرية")),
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
    final err = state.addStudent(
      Student(
        id: newId(),
        name: name.text.trim(),
        classroomId: classroomId,
        guardianPhone: phone.text.trim(),
        totalFees: double.tryParse(fees.text.trim()) ?? 0,
      ),
      installmentCount: int.tryParse(installments.text.trim()) ?? 1,
      firstDue: DateTime.now(),
    );
    snack(context, err ?? "اتسجل الطالب واتقسمت مصروفاته أقساط");
  }
}
