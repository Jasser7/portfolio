import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.state});
  final AppState state;

  Widget _tile(
          BuildContext context, IconData icon, String value, String label) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(label),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = state.stats;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const SectionTitle('إحصائيات القراءة'),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.15,
        children: [
          _tile(context, Icons.library_books, '${s.total}', 'كتاب في المكتبة'),
          _tile(context, Icons.check_circle, '${s.finished}', 'كتاب منتهٍ'),
          _tile(context, Icons.menu_book, '${s.reading}', 'أقرأه الآن'),
          _tile(context, Icons.bookmark, '${s.want}', 'أريد قراءته'),
          _tile(context, Icons.description, '${s.pagesRead}', 'صفحة مقروءة'),
          _tile(context, Icons.star, s.averageRating.toStringAsFixed(1),
              'متوسط التقييم'),
        ],
      ),
      const SectionTitle('نسبة الإنهاء'),
      LinearProgressIndicator(
          value: s.total == 0 ? 0 : s.finished / s.total, minHeight: 12),
      const SizedBox(height: 8),
      Text(s.total == 0
          ? 'لا توجد كتب بعد.'
          : 'أنهيت ${s.finished} من ${s.total} كتاب (${(s.finished / s.total * 100).round()}٪)'),
    ]);
  }
}
