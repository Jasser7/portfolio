import 'package:flutter_test/flutter_test.dart';
import 'package:maktabaty_books/models/models.dart';

void main() {
  test('progress percent and finishing a book', () {
    final book = Book(
        id: '1', title: 'رواية', author: 'كاتب', pages: 200, genre: 'رواية');
    book.setCurrentPage(50);
    expect(book.progressPercent, 25);
    expect(book.status, ReadingStatus.reading);
    book.setCurrentPage(999);
    expect(book.currentPage, 200);
    expect(book.status, ReadingStatus.finished);
    expect(book.pagesLeft, 0);
  });

  test('stats and filtering', () {
    final books = [
      Book(
          id: '1',
          title: 'أ',
          author: 'محفوظ',
          pages: 100,
          currentPage: 100,
          genre: 'رواية',
          status: ReadingStatus.finished,
          rating: 5),
      Book(
          id: '2',
          title: 'ب',
          author: 'كنفاني',
          pages: 100,
          currentPage: 40,
          genre: 'رواية قصيرة',
          status: ReadingStatus.reading,
          rating: 3),
      Book(id: '3', title: 'ج', author: 'محفوظ', pages: 100, genre: 'رواية'),
    ];
    final stats = computeStats(books);
    expect(stats.total, 3);
    expect(stats.finished, 1);
    expect(stats.pagesRead, 140);
    expect(stats.averageRating, 4.0);
    expect(filterBooks(books, query: 'محفوظ').length, 2);
    expect(filterBooks(books, status: ReadingStatus.reading).single.title, 'ب');
    expect(filterBooks(books, genre: 'رواية').length, 2);
  });

  test('json round-trip', () {
    final book = Book(
        id: 'x',
        title: 'ميرامار',
        author: 'نجيب محفوظ',
        pages: 304,
        genre: 'رواية',
        rating: 4,
        notes: 'ملاحظة');
    final restored = Book.fromJson(book.toJson());
    expect(restored.title, 'ميرامار');
    expect(restored.rating, 4);
    expect(restored.notes, 'ملاحظة');
  });
}
