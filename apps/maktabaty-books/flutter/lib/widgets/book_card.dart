import 'package:flutter/material.dart';
import '../models/models.dart';

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.onRate});
  final int rating;
  final ValueChanged<int>? onRate;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            icon: Icon(i <= rating ? Icons.star : Icons.star_border,
                color: Colors.amber.shade700, size: 22),
            onPressed: onRate == null ? null : () => onRate!(i),
          ),
      ]);
}

class BookCard extends StatelessWidget {
  const BookCard({super.key, required this.book, required this.onTap});
  final Book book;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.menu_book, size: 32),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(book.title,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      Text(
                          '${book.author} · ${book.genre} · ${book.pages} صفحة'),
                    ])),
                Chip(label: Text(book.status.label)),
              ]),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: book.progress, minHeight: 8),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(
                    'صفحة ${book.currentPage} من ${book.pages} (${book.progressPercent}٪)'),
                StarRating(rating: book.rating),
              ]),
            ]),
          ),
        ),
      );
}
