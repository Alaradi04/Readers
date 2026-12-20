import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../models/book.dart';
import '../../../models/library_entry.dart';
import '../../../models/profile.dart';
import '../../../services/book_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.profile});

  final Profile profile;

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  final search = TextEditingController();
  List<Book> books = const [];
  String? genre;
  bool loading = true;
  Timer? _debounce;
  int _searchRequest = 0;
  String? searchError;

  static const genres = [
    'All genres',
    'Action & Adventure',
    'Biography & Memoir',
    'Business & Economics',
    "Children's / Picture Books",
    'Contemporary Fiction',
    'Cookbooks & Food',
    'Dystopian & Post-Apocalyptic',
    'Essays & Poetry',
    'Fantasy',
    'Fiction',
    'Historical Fiction',
    'History',
    'Horror & Paranormal',
    'Literary Fiction',
    'Mystery & Thriller',
    'Philosophy',
    'Religion & Spirituality',
    'Romance',
    'Science Fiction',
    'Science & Technology',
    'Self-Help & Psychology',
    'Travel',
    'True Crime',
  ];

  @override
  void initState() {
    super.initState();
    loadBooks();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> loadBooks() async {
    _debounce?.cancel();
    final request = ++_searchRequest;
    final query = search.text.trim();
    final selectedGenre = genre;
    setState(() {
      loading = true;
      books = const [];
      searchError = null;
    });
    final service = BookService.instance;
    List<Book> local = const [];
    List<Book> online = const [];
    var failed = false;
    Future<void> fetch(bool external) async {
      try {
        if (external) {
          online = await service.searchExternalBooks(query);
        } else {
          local = await service.searchBooks(query: query, genre: selectedGenre);
        }
      } catch (_) {
        failed = true;
      }
      if (!mounted || request != _searchRequest) return;
      setState(() {
        books = mergeBookResults(local, online, genre: selectedGenre);
      });
    }

    await Future.wait([fetch(false), if (query.isNotEmpty) fetch(true)]);
    if (!mounted || request != _searchRequest) return;
    setState(() {
      loading = false;
      if (failed) {
        searchError = books.isEmpty
            ? 'Could not finish searching. Please try again.'
            : 'Some results could not be loaded.';
      }
    });
  }

  void onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      loadBooks();
      return;
    }
    _searchRequest++;
    setState(() {
      books = const [];
      loading = true;
      searchError = null;
    });
    _debounce = Timer(const Duration(milliseconds: 450), loadBooks);
  }

  bool saving = false;

  Future<void> showBook(Book book) async {
    if (saving) return;
    FocusScope.of(context).unfocus();
    final status = await showModalBottomSheet<ReadingStatus>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BookCover(picture: book.picture, width: 80, height: 120),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(book.author),
                        const SizedBox(height: 8),
                        Text(
                          book.genre,
                          style: const TextStyle(color: AppTheme.forest),
                        ),
                        if (book.isbn != null) Text('ISBN ${book.isbn}'),
                        if (book.rate > 0) Text('${book.rate}/10'),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              Text(
                'Choose a reading status',
                style: Theme.of(sheet).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final option in ReadingStatus.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.mint,
                    foregroundColor: AppTheme.forest,
                    child: Icon(switch (option) {
                      ReadingStatus.wantToRead => Icons.bookmark_border_rounded,
                      ReadingStatus.currentlyReading => Icons.menu_book_rounded,
                      ReadingStatus.read => Icons.check_rounded,
                    }),
                  ),
                  title: Text(option.label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(sheet, option),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || status == null) return;
    setState(() => saving = true);
    try {
      final service = BookService.instance;
      final local = book.isExternal
          ? await service.getOrCreateBookFromExternal(book)
          : book;
      await service.updateStatus(widget.profile.id, local.id!, status);
      if (!mounted) return;
      books = [
        for (final item in books)
          if (item == book) local else item,
      ];
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved to ${status.label}')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this book. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void resetFilters() {
    search.clear();
    genre = null;
    loadBooks();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: RefreshIndicator(
          onRefresh: loadBooks,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.forest,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hello, ${widget.profile.username.split(' ').first}',
                                style: const TextStyle(
                                  color: AppTheme.mint,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Find your next read',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (MediaQuery.sizeOf(context).width >= 500)
                          const Icon(
                            Icons.auto_stories_rounded,
                            color: AppTheme.mint,
                            size: 64,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: search,
                            onChanged: onSearchChanged,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => loadBooks(),
                            decoration: InputDecoration(
                              hintText: 'Title or author',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: search.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        search.clear();
                                        loadBooks();
                                      },
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<String>(
                          tooltip: 'Filter by genre',
                          initialValue: genre ?? genres.first,
                          position: PopupMenuPosition.under,
                          onSelected: (value) {
                            genre = value == genres.first ? null : value;
                            loadBooks();
                          },
                          itemBuilder: (_) => [
                            for (final value in genres)
                              CheckedPopupMenuItem(
                                value: value,
                                checked: value == (genre ?? genres.first),
                                child: Text(value),
                              ),
                          ],
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.mint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.tune_rounded,
                                  color: AppTheme.forest,
                                ),
                                if (MediaQuery.sizeOf(context).width >= 600)
                                  const Text(
                                    '  Genre',
                                    style: TextStyle(
                                      color: AppTheme.forest,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (genre != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: Text(genre!),
                    onDeleted: () {
                      genre = null;
                      loadBooks();
                    },
                  ),
                ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      search.text.trim().isEmpty
                          ? 'Discover books'
                          : 'Search results',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (!loading)
                    Text(
                      '${books.length} ${books.length == 1 ? 'book' : 'books'}',
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (loading || saving) const LinearProgressIndicator(),
              if (searchError != null)
                Row(
                  children: [
                    Expanded(child: Text(searchError!)),
                    TextButton(
                      onPressed: loadBooks,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              if (!loading && searchError == null && books.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.search_off_rounded,
                        size: 48,
                        color: AppTheme.forest,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No books found',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Try a different title, author or genre.',
                        textAlign: TextAlign.center,
                      ),
                      if (genre != null || search.text.isNotEmpty)
                        TextButton(
                          onPressed: resetFilters,
                          child: const Text('Clear search and filters'),
                        ),
                    ],
                  ),
                ),
              if (books.isNotEmpty)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 1100
                        ? 3
                        : constraints.maxWidth >= 680
                        ? 2
                        : 1;
                    const spacing = 14.0;
                    final cardWidth =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: books
                          .map(
                            (book) => SizedBox(
                              width: cardWidth,
                              child: _BookTile(
                                book: book,
                                onTap: () => showBook(book),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: Colors.black.withValues(alpha: 0.07)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.mint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: BookCover(picture: book.picture, width: 84, height: 126),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.genre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.forest,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [
                      if (book.rate > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: AppTheme.coral,
                              size: 19,
                            ),
                            Text(book.rate.toStringAsFixed(1)),
                          ],
                        ),
                      FilledButton.tonalIcon(
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.mint,
                          foregroundColor: AppTheme.forest,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text('Set status'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
