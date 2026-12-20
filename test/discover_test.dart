import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/models/book.dart';
import 'package:iqra/services/book_service.dart';

void main() {
  Book book({
    int? id,
    String? google,
    String? isbn,
    String genre = 'Fiction',
  }) => Book(
    id: id,
    googleBooksId: google,
    isbn: isbn,
    title: 'Book',
    author: 'Author',
    genre: genre,
    rate: 0,
  );

  test('catalog wins matching IDs and ISBNs while other editions remain', () {
    final local = book(id: 1, google: 'a', isbn: '123-456');
    final edition = book(isbn: '789');
    expect(
      mergeBookResults(
        [local],
        [book(google: 'a'), book(isbn: '123456'), edition],
      ),
      [local, edition],
    );
  });

  test('genre applies to both sources without merging missing IDs', () {
    final a = book();
    final b = book();
    expect(
      mergeBookResults(
        [a, book(genre: 'History')],
        [b, book(genre: 'Fantasy')],
        genre: 'Fiction',
      ),
      [a, b],
    );
  });
}
