import "package:flutter/material.dart";

import "../models/models.dart";
import "../state/app_state.dart";
import "../widgets/common.dart";

const _accent = Color(0xFF22D3EE);

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _tab = 0;

  AppState get state => widget.state;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty) return;
    state.send(text);
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("مساعد ذكي"),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: "مسح المحادثة",
                onPressed: state.clearChat,
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble),
                label: "المحادثة",
              ),
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: "مهامي ومصروفاتي",
              ),
            ],
          ),
          body: _tab == 0 ? _chatTab(context) : _listsTab(context),
        );
      },
    );
  }

  Widget _statsRow(DateTime now) {
    final data = state.data;
    final chips = [
      ("مهام النهارده", "${tasksDueOn(data.tasks, now).length}"),
      ("متأخرة", "${overdueTasks(data.tasks, now).length}"),
      ("صرفت النهارده", "${money(expensesOn(data.expenses, now))} ج"),
      ("الشهر ده", "${money(expensesInMonth(data.expenses, now))} ج"),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (label, value) in chips)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Chip(
                avatar: const Icon(Icons.bolt, size: 16, color: _accent),
                label: Text("$label: $value"),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chatTab(BuildContext context) {
    final now = DateTime.now();
    final messages = state.data.messages;
    return Column(
      children: [
        const SizedBox(height: 12),
        _statsRow(now),
        const SizedBox(height: 8),
        Expanded(
          child: messages.isEmpty
              ? const EmptyState(
                  message: "اكتب طلبك بلغة عادية، مثال: «لخّص يومي»",
                  icon: Icons.smart_toy_outlined,
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) => _bubble(messages[i]),
                ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final preset in const [
                "لخّص يومي",
                "مهامي",
                "كم صرفت الشهر ده؟",
                "اقتراحات",
                "مساعدة",
              ])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ActionChip(
                    label: Text(preset),
                    onPressed: () => _send(preset),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  decoration: const InputDecoration(
                    hintText: "اكتب طلبك… مثال: أضف مهمة شراء لبن بكره عاجل",
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _send,
                child: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bubble(ChatMessage m) {
    final align = m.fromUser ? Alignment.centerLeft : Alignment.centerRight;
    final color =
        m.fromUser ? _accent.withValues(alpha: 0.22) : const Color(0xFF171C24);
    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2A323F)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!m.fromUser)
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.smart_toy_outlined, size: 16, color: _accent),
                  SizedBox(width: 6),
                  Text("المساعد",
                      style: TextStyle(color: _accent, fontSize: 12)),
                ],
              ),
            Text(m.text),
          ],
        ),
      ),
    );
  }

  Widget _listsTab(BuildContext context) {
    final now = DateTime.now();
    final data = state.data;
    final tasks = [...data.tasks]..sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        return a.priority.rank.compareTo(b.priority.rank);
      });
    final expenses = [...data.expenses]
      ..sort((a, b) => b.date.compareTo(a.date));
    final byCat = expensesByCategory(data.expenses, now);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0F2229),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF155E6B)),
          ),
          child: const Text(
            "التحليل كله محلي على جهازك بقواعد نصية عربية — مفيش أي API "
            "خارجي ولا مفاتيح ولا بيانات بتطلع بره. بيانات المثال موسومة.",
            style: TextStyle(color: Color(0xFFA5E8F5)),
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
              label: "مهام مفتوحة",
              value: "${openTasks(data.tasks).length}",
              icon: Icons.checklist_outlined,
              color: _accent,
            ),
            StatCard(
              label: "مهام متأخرة",
              value: "${overdueTasks(data.tasks, now).length}",
              icon: Icons.timer_off_outlined,
              color: Colors.redAccent,
            ),
            StatCard(
              label: "مصروفات النهارده",
              value: "${money(expensesOn(data.expenses, now))} ج",
              icon: Icons.payments_outlined,
              color: Colors.greenAccent,
            ),
            StatCard(
              label: "مصروفات الشهر",
              value: "${money(expensesInMonth(data.expenses, now))} ج",
              icon: Icons.calendar_month_outlined,
              color: Colors.lightBlueAccent,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text("اقتراحات ذكية", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final s in buildSuggestions(data, now))
          Card(
            child: ListTile(
              leading: const Icon(Icons.lightbulb_outline, color: _accent),
              title: Text(s),
            ),
          ),
        const SizedBox(height: 20),
        Text("المهام", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (tasks.isEmpty)
          const EmptyState(
              message: "مفيش مهام — اكتب في المحادثة «أضف مهمة ...»",
              icon: Icons.checklist_outlined),
        for (final t in tasks)
          Card(
            child: CheckboxListTile(
              value: t.done,
              onChanged: (_) => state.toggleTask(t.id),
              title: Text(
                t.title,
                style: TextStyle(
                  decoration: t.done ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text(
                "${t.priority.label}"
                "${t.dueAt != null ? " · ${dayLabel(t.dueAt!, now)}" : ""}"
                "${t.isOverdue(now) ? " · متأخرة" : ""}",
                style: t.isOverdue(now)
                    ? const TextStyle(color: Colors.redAccent)
                    : null,
              ),
              secondary: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: "حذف المهمة",
                onPressed: () => state.deleteTask(t.id),
              ),
            ),
          ),
        const SizedBox(height: 20),
        Text("التذكيرات والمواعيد",
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final r in data.reminders)
          Card(
            child: ListTile(
              leading: const Icon(Icons.alarm_outlined, color: _accent),
              title: Text(r.text),
              subtitle: Text(dayLabel(r.at, now)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: "حذف التذكير",
                onPressed: () => state.deleteReminder(r.id),
              ),
            ),
          ),
        for (final e in data.events)
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_outlined, color: _accent),
              title: Text(e.title),
              subtitle: Text(dayLabel(e.at, now)),
            ),
          ),
        const SizedBox(height: 20),
        Text("المصروفات", style: Theme.of(context).textTheme.titleMedium),
        if (byCat.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(byCat.entries
              .map((e) => "${e.key}: ${money(e.value)} ج")
              .join(" · ")),
        ],
        const SizedBox(height: 8),
        if (expenses.isEmpty)
          const EmptyState(
              message: "مفيش مصروفات — اكتب «صرفت 150 أكل»",
              icon: Icons.payments_outlined),
        for (final e in expenses)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.payments_outlined)),
              title: Text(e.title),
              subtitle: Text("${e.category} · ${dateLabel(e.date)}"),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("${money(e.amount)} ج"),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: "حذف المصروف",
                    onPressed: () => state.deleteExpense(e.id),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 72),
      ],
    );
  }
}
