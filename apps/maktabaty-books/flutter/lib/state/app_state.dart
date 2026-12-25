import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/seed.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  List<Book> books = [];
  bool darkMode = false;
  bool loaded = false;

  ReadingStats get stats => computeStats(books);
  List<String> get genres {
    final set = books.map((b) => b.genre).toSet().toList()..sort();
    return ['الكل', ...set];
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool('darkMode') ?? false;
    final raw = prefs.getString('books');
    if (raw == null) {
      books = seedBooks();
      await _save();
    } else {
      books = (jsonDecode(raw) as List<dynamic>)
          .map((e) => Book.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', darkMode);
    await prefs.setString(
        'books', jsonEncode(books.map((b) => b.toJson()).toList()));
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void toggleDark() {
    darkMode = !darkMode;
    _changed();
  }

  Book addBook(
      {required String title,
      required String author,
      required int pages,
      required String genre}) {
    final book = Book(
        id: _newId(),
        title: title,
        author: author,
        pages: pages,
        genre: genre.isEmpty ? 'عام' : genre);
    books.insert(0, book);
    _changed();
    return book;
  }

  void updateBook(Book book,
      {String? title,
      String? author,
      int? pages,
      String? genre,
      ReadingStatus? status,
      int? rating,
      String? notes,
      int? currentPage}) {
    if (title != null) book.title = title;
    if (author != null) book.author = author;
    if (pages != null) book.pages = pages;
    if (genre != null) book.genre = genre;
    if (status != null) {
      book.status = status;
      if (status == ReadingStatus.finished) book.currentPage = book.pages;
      if (status == ReadingStatus.want) book.currentPage = 0;
    }
    if (rating != null) book.rating = rating.clamp(0, 5);
    if (notes != null) book.notes = notes;
    if (currentPage != null) book.setCurrentPage(currentPage);
    _changed();
  }

  void deleteBook(Book book) {
    books.remove(book);
    _changed();
  }
}
