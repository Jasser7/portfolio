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
  int _tab = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("مكتب محاماة"),
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add_alt),
                tooltip: "عميل جديد",
                onPressed: () => _clientDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.gavel_outlined),
                tooltip: "جلسة جديدة",
                onPressed: () => _hearingDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.payments_outlined),
                tooltip: "دفعة أتعاب",
                onPressed: () => _paymentDialog(context),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _caseDialog(context),
            icon: const Icon(Icons.add),
            label: const Text("قضية جديدة"),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder),
                  label: "القضايا"),
              NavigationDestination(
                  icon: Icon(Icons.gavel_outlined),
                  selectedIcon: Icon(Icons.gavel),
                  label: "الجلسات"),
            ],
          ),
          body: _tab == 0 ? _casesTab(context) : _hearingsTab(context),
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
        "ده نموذج تنظيم محلي، مش بديل عن ملفات القضايا الرسمية.",
        style: TextStyle(color: Color(0xFFE8C98A)),
      ),
    );
  }

  Color _urgencyColor(Urgency u) => switch (u) {
        Urgency.overdue => Colors.redAccent,
        Urgency.today => Colors.orangeAccent,
        Urgency.soon => Colors.amber,
        Urgency.later => Colors.greenAccent,
      };

  Widget _casesTab(BuildContext context) {
    final today = DateTime.now();
    final list = searchCases(state.cases, state.clients, _query);
    final attention = hearingsNeedingAttention(state.hearings, today);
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
              label: "قضايا نشطة",
              value: "${state.cases.where((c) => c.isActive).length}",
              icon: Icons.folder_outlined,
              color: _accent,
            ),
            StatCard(
              label: "جلسات قريبة (3 أيام)",
              value: "${attention.length}",
              icon: Icons.gavel_outlined,
              color: Colors.orangeAccent,
            ),
            StatCard(
              label: "أتعاب اتحصّلت",
              value: "${money(totalCollected(state.payments))} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "متأخرات أتعاب",
              value:
                  "${money(totalOverdue(state.cases, state.payments, today))} ج",
              icon: Icons.warning_amber_outlined,
              color: Colors.redAccent,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            labelText: "بحث برقم القضية أو العميل أو العنوان",
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyState(
              message: "مفيش قضايا مطابقة", icon: Icons.folder_off_outlined),
        for (final c in list) _caseCard(context, c, today),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _caseCard(BuildContext context, LegalCase c, DateTime today) {
    final client = state.clientById(c.clientId);
    final balance = caseBalance(c, state.payments);
    final overdue = caseOverdue(c, state.payments, today);
    final next = nextHearingOf(c.id, state.hearings, today);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _accent.withValues(alpha: 0.18),
          child: const Icon(Icons.balance, color: _accent),
        ),
        title: Text(c.title),
        subtitle: Text(
          "${client?.name ?? ""} · ${c.caseNumber} · ${c.court}\n"
          "أتعاب ${money(c.fee)} ج · مدفوع ${money(casePaid(c.id, state.payments))} ج · باقي ${money(balance)} ج"
          "${overdue > 0 ? " · متأخر ${money(overdue)} ج" : ""}"
          "${next == null ? "" : "\nأقرب جلسة: ${dateLabel(next.date)} ${timeLabel(next.startMinutes)} (${urgencyOf(next.date, today).label})"}",
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: "حالة القضية",
          child: Chip(label: Text(c.status.label)),
          onSelected: (v) {
            if (v == "delete") {
              state.deleteCase(c.id);
            } else {
              state.setCaseStatus(
                  c.id, CaseStatus.values.firstWhere((s) => s.name == v));
            }
          },
          itemBuilder: (_) => [
            for (final s in CaseStatus.values)
              PopupMenuItem(value: s.name, child: Text(s.label)),
            const PopupMenuItem(value: "delete", child: Text("حذف القضية")),
          ],
        ),
      ),
    );
  }

  Widget _hearingsTab(BuildContext context) {
    final today = DateTime.now();
    final upcoming = upcomingHearings(state.hearings, today);
    final past = state.hearings.where((h) => !upcoming.contains(h)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text("الجلسات القادمة",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          const EmptyState(
              message: "مفيش جلسات قادمة", icon: Icons.gavel_outlined),
        for (final h in upcoming) _hearingCard(context, h, today),
        if (past.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text("جلسات سابقة / ملغية",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final h in past) _hearingCard(context, h, today),
        ],
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _hearingCard(BuildContext context, Hearing h, DateTime today) {
    final c = state.caseById(h.caseId);
    final urgency = urgencyOf(h.date, today);
    final days = daysUntil(h.date, today);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _urgencyColor(urgency).withValues(alpha: 0.18),
          child: Icon(Icons.gavel, color: _urgencyColor(urgency)),
        ),
        title: Text(c?.title ?? "قضية محذوفة"),
        subtitle: Text(
          "${dateLabel(h.date)} · ${timeLabel(h.startMinutes)} – "
          "${timeLabel(h.endMinutes)} · ${h.location} · ${c?.lawyer ?? ""}",
        ),
        trailing: PopupMenuButton<String>(
          tooltip: "حالة الجلسة",
          child: Chip(
            label: Text(
              h.isActive
                  ? (days == 0
                      ? "النهاردة"
                      : days > 0
                          ? "بعد $days يوم"
                          : urgency.label)
                  : h.status.label,
              style: TextStyle(color: _urgencyColor(urgency), fontSize: 12),
            ),
            side: BorderSide(color: _urgencyColor(urgency)),
          ),
          onSelected: (v) {
            if (v == "delete") {
              state.deleteHearing(h.id);
            } else {
              state.setHearingStatus(
                  h.id, HearingStatus.values.firstWhere((s) => s.name == v));
            }
          },
          itemBuilder: (_) => [
            for (final s in HearingStatus.values)
              PopupMenuItem(value: s.name, child: Text(s.label)),
            const PopupMenuItem(value: "delete", child: Text("حذف")),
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

  Future<void> _clientDialog(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await _dialog(
        context,
        "عميل جديد",
        [
          _field(name, "الاسم"),
          _field(phone, "رقم الموبايل"),
        ],
        "حفظ");
    if (ok == true && name.text.trim().isNotEmpty) {
      state.addClient(Client(
          id: newId(), name: name.text.trim(), phone: phone.text.trim()));
    }
  }

  Future<void> _caseDialog(BuildContext context) async {
    if (state.clients.isEmpty) {
      snack(context, "ضيف عميل الأول");
      return;
    }
    final title = TextEditingController();
    final number = TextEditingController();
    final court = TextEditingController();
    final lawyer = TextEditingController();
    final fee = TextEditingController();
    var clientId = state.clients.first.id;
    var due = DateTime.now().add(const Duration(days: 30));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("قضية جديدة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(title, "عنوان القضية"),
                DropdownButtonFormField<String>(
                  initialValue: clientId,
                  decoration: const InputDecoration(labelText: "العميل"),
                  items: [
                    for (final c in state.clients)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setLocal(() => clientId = v!),
                ),
                const SizedBox(height: 10),
                _field(number, "رقم القضية"),
                _field(court, "المحكمة"),
                _field(lawyer, "المحامي المسؤول"),
                _field(fee, "إجمالي الأتعاب (جنيه)", number: true),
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
                child: const Text("حفظ القضية")),
          ],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    state.addCase(LegalCase(
      id: newId(),
      clientId: clientId,
      title: title.text.trim(),
      caseNumber: number.text.trim(),
      court: court.text.trim(),
      lawyer: lawyer.text.trim(),
      fee: double.tryParse(fee.text.trim()) ?? 0,
      feeDueDate: due,
    ));
  }

  Future<void> _hearingDialog(BuildContext context) async {
    if (state.cases.isEmpty) {
      snack(context, "ضيف قضية الأول");
      return;
    }
    final location = TextEditingController();
    final duration = TextEditingController(text: "60");
    var caseId = state.cases.first.id;
    var date = DateTime.now().add(const Duration(days: 1));
    var start = 10 * 60;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("جلسة جديدة"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: caseId,
                  decoration: const InputDecoration(labelText: "القضية"),
                  items: [
                    for (final c in state.cases)
                      DropdownMenuItem(value: c.id, child: Text(c.title)),
                  ],
                  onChanged: (v) => setLocal(() => caseId = v!),
                ),
                const SizedBox(height: 10),
                _field(location, "القاعة / المكان"),
                _field(duration, "المدة المتوقعة (دقيقة)", number: true),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(dateLabel(date)),
                  onTap: () async {
                    final picked = await pickDate(context, date);
                    if (picked != null) setLocal(() => date = picked);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(timeLabel(start)),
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
                child: const Text("حفظ الجلسة")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final conflict = state.addHearing(Hearing(
      id: newId(),
      caseId: caseId,
      date: date,
      startMinutes: start,
      durationMinutes: int.tryParse(duration.text.trim()) ?? 60,
      location: location.text.trim(),
    ));
    if (conflict != null) {
      final other = state.caseById(conflict.caseId)?.title ?? "";
      snack(
        context,
        "تعارض: المحامي عنده جلسة ${timeLabel(conflict.startMinutes)} – "
        "${timeLabel(conflict.endMinutes)} في «$other»",
      );
    } else {
      snack(context, "اتضافت الجلسة");
    }
  }

  Future<void> _paymentDialog(BuildContext context) async {
    if (state.cases.isEmpty) {
      snack(context, "ضيف قضية الأول");
      return;
    }
    final amount = TextEditingController();
    final note = TextEditingController();
    var caseId = state.cases.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text("دفعة أتعاب"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: caseId,
                  decoration: const InputDecoration(labelText: "القضية"),
                  items: [
                    for (final c in state.cases)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(
                            "${c.title} — باقي ${money(caseBalance(c, state.payments))} ج"),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => caseId = v!),
                ),
                const SizedBox(height: 10),
                _field(amount, "المبلغ (جنيه)", number: true),
                _field(note, "ملحوظة (اختياري)"),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("إلغاء")),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("تسجيل الدفعة")),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = state.addPayment(FeePayment(
      id: newId(),
      caseId: caseId,
      amount: double.tryParse(amount.text.trim()) ?? 0,
      date: DateTime.now(),
      note: note.text.trim(),
    ));
    snack(context, error ?? "اتسجلت الدفعة");
  }
}
