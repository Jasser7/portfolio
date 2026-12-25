import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/book_card.dart';
import '../widgets/common.dart';
import 'book_detail_screen.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key, required this.state});
  final AppState state;
  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  String _query = '';
  ReadingStatus? _status;
  String _genre = 'الكل';

  Future<void> _addBook() async {
    final values = await showFormDialog(context, 'كتاب جديد',
        ['عنوان الكتاب', 'المؤلف', 'عدد الصفحات', 'التصنيف']);
    if (values == null) return;
    widget.state.addBook(
      title: values[0],
      author: values[1],
      pages: int.tryParse(values[2]) ?? 0,
      genre: values[3],
    );
  }

  @override
  Widget build(BuildContext context) {
    final books = filterBooks(widget.state.books,
        query: _query, status: _status, genre: _genre);
    return Scaffold(
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          decoration: const InputDecoration(
            hintText: 'ابحث بالعنوان أو المؤلف...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          ChoiceChip(
              label: const Text('الكل'),
              selected: _status == null,
              onSelected: (_) => setState(() => _status = null)),
          for (final s in ReadingStatus.values)
            ChoiceChip(
                label: Text(s.label),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          const Text('التصنيف: '),
          DropdownButton<String>(
            value: widget.state.genres.contains(_genre) ? _genre : 'الكل',
            items: widget.state.genres
                .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) => setState(() => _genre = v ?? 'الكل'),
          ),
        ]),
        if (books.isEmpty)
          const EmptyState(
              icon: Icons.library_books_outlined,
              message: 'لا توجد كتب مطابقة لبحثك.')
        else
          for (final book in books)
            BookCard(
              book: book,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        BookDetailScreen(state: widget.state, book: book),
                  )),
            ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBook,
        icon: const Icon(Icons.add),
        label: const Text('كتاب جديد'),
      ),
    );
  }
}
