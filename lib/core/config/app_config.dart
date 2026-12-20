import 'package:flutter/services.dart';

class AppConfig {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nuvjugabiuyybonliwob.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_Rbv3leUU2-YBoIXPxTEvYw_nI2ZtPsw',
  );
  static const _definedKey = String.fromEnvironment(
    'GOOGLE_BOOKS_API_KEY',
    defaultValue: '',
  );

  static final Future<String> googleBooksApiKey = _loadGoogleBooksKey();

  static Future<String> _loadGoogleBooksKey() async {
    if (_definedKey.trim().isNotEmpty) return _definedKey.trim();
    const path = 'assets/config/google_books.key';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (!manifest.listAssets().contains(path)) return '';
    return (await rootBundle.loadString(path)).trim();
  }

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
