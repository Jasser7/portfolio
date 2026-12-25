/// Pure-Dart domain models for Maktabaty (no Flutter imports).

enum ReadingStatus { want, reading, finished }

extension ReadingStatusLabel on ReadingStatus {
  String get label => switch (this) {
        ReadingStatus.want => 'أريد قراءته',
        ReadingStatus.reading => 'أقرأه الآن',
        ReadingStatus.finished => 'انتهيت منه',
      };
  String get key => name;
  static ReadingStatus fromKey(String? k) => ReadingStatus.values
      .firstWhere((s) => s.name == k, orElse: () => ReadingStatus.want);
}

class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.pages,
    this.currentPage = 0,
    required this.genre,
    this.status = ReadingStatus.want,
    this.rating = 0,
    this.notes = '',
  });
  final String id;
  String title;
  String author;
  int pages;
  int currentPage;
  String genre;
  ReadingStatus status;
  int rating; // 0..5
  String notes;

  double get progress =>
      pages <= 0 ? 0 : (currentPage / pages).clamp(0.0, 1.0).toDouble();
  int get progressPercent => (progress * 100).round();
  int get pagesLeft => (pages - currentPage).clamp(0, pages);

  void setCurrentPage(int page) {
    currentPage = page.clamp(0, pages);
    if (currentPage >= pages && pages > 0) {
      status = ReadingStatus.finished;
    } else if (currentPage > 0 && status == ReadingStatus.want) {
      status = ReadingStatus.reading;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'pages': pages,
        'currentPage': currentPage,
        'genre': genre,
        'status': status.key,
        'rating': rating,
        'notes': notes,
      };
  factory Book.fromJson(Map<String, dynamic> j) => Book(
        id: j['id'] as String,
        title: j['title'] as String,
        author: (j['author'] as String?) ?? '',
        pages: (j['pages'] as num?)?.toInt() ?? 0,
        currentPage: (j['currentPage'] as num?)?.toInt() ?? 0,
        genre: (j['genre'] as String?) ?? 'عام',
        status: ReadingStatusLabel.fromKey(j['status'] as String?),
        rating: (j['rating'] as num?)?.toInt() ?? 0,
        notes: (j['notes'] as String?) ?? '',
      );
}

class ReadingStats {
  const ReadingStats(
      {required this.total,
      required this.finished,
      required this.reading,
      required this.want,
      required this.pagesRead,
      required this.averageRating});
  final int total;
  final int finished;
  final int reading;
  final int want;
  final int pagesRead;
  final double averageRating;
}

ReadingStats computeStats(List<Book> books) {
  final rated = books.where((b) => b.rating > 0).toList();
  return ReadingStats(
    total: books.length,
    finished: books.where((b) => b.status == ReadingStatus.finished).length,
    reading: books.where((b) => b.status == ReadingStatus.reading).length,
    want: books.where((b) => b.status == ReadingStatus.want).length,
    pagesRead: books.fold(0, (sum, b) => sum + b.currentPage),
    averageRating: rated.isEmpty
        ? 0
        : rated.fold(0, (s, b) => s + b.rating) / rated.length,
  );
}

List<Book> filterBooks(List<Book> books,
    {String query = '', ReadingStatus? status, String? genre}) {
  final q = query.trim();
  return books.where((b) {
    final matchesQuery =
        q.isEmpty || b.title.contains(q) || b.author.contains(q);
    final matchesStatus = status == null || b.status == status;
    final matchesGenre = genre == null || genre == 'الكل' || b.genre == genre;
    return matchesQuery && matchesStatus && matchesGenre;
  }).toList();
}
