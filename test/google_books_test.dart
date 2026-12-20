import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/core/config/app_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Google Books uses the build override or bundled local key', () async {
    const override = String.fromEnvironment('GOOGLE_BOOKS_API_KEY');
    final file = File('assets/config/google_books.key');
    var expected = override.trim();
    if (expected.isEmpty && file.existsSync()) {
      expected = file.readAsStringSync().trim();
    }
    // Keep credentials out of failure messages.
    expect(await AppConfig.googleBooksApiKey == expected, isTrue);
  });
}
