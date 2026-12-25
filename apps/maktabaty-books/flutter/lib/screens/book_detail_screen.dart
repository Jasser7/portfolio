import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/book_card.dart';
import '../widgets/common.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.state, required this.book});
  final AppState state;
  final Book book;
  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  late final TextEditingController _notes =
      TextEditingController(text: widget.book.notes);
  late final TextEditingController _page =
      TextEditingController(text: widget.book.currentPage.toString());

  @override
  void dispose() {
    _notes.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(book.title), actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (await confirmDelete(context, book.title)) {
                widget.state.deleteBook(book);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(book.title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          Text('${book.author} · ${book.genre} · ${book.pages} صفحة',
              style: Theme.of(context).textTheme.titleMedium),
          const SectionTitle('حالة القراءة'),
          Wrap(spacing: 8, children: [
            for (final s in ReadingStatus.values)
              ChoiceChip(
                  label: Text(s.label),
                  selected: book.status == s,
                  onSelected: (_) => widget.state.updateBook(book, status: s)),
          ]),
          const SectionTitle('تقدم القراءة'),
          LinearProgressIndicator(value: book.progress, minHeight: 12),
          const SizedBox(height: 8),
          Text(
              'وصلت لصفحة ${book.currentPage} من ${book.pages} (${book.progressPercent}٪) — تبقى ${book.pagesLeft} صفحة'),
          if (book.pages > 0)
            Slider(
              value: book.currentPage.toDouble(),
              min: 0,
              max: book.pages.toDouble(),
              divisions: book.pages,
              label: '${book.currentPage}',
              onChanged: (v) =>
                  widget.state.updateBook(book, currentPage: v.round()),
            ),
          Row(children: [
            Expanded(
                child: TextField(
              controller: _page,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'الصفحة الحالية', border: OutlineInputBorder()),
            )),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: () {
                final page = int.tryParse(_page.text.trim());
                if (page != null)
                  widget.state.updateBook(book, currentPage: page);
              },
              child: const Text('تحديث'),
            ),
          ]),
          const SectionTitle('تقييمي'),
          StarRating(
              rating: book.rating,
              onRate: (r) => widget.state.updateBook(book, rating: r)),
          const SectionTitle('ملاحظاتي'),
          TextField(
            controller: _notes,
            maxLines: 5,
            decoration: const InputDecoration(
                hintText: 'اكتب انطباعاتك واقتباساتك هنا...',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              widget.state.updateBook(book, notes: _notes.text.trim());
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حفظ الملاحظات')));
            },
            icon: const Icon(Icons.save),
            label: const Text('حفظ الملاحظات'),
          ),
        ]),
      ),
    );
  }
}
