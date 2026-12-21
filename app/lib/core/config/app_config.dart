class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static const String gramediaBaseUrl = 'https://www.gramedia.com';
  static const String googleBooksBaseUrl = 'https://www.googleapis.com/books/v1';
  static const String openLibraryBaseUrl = 'https://openlibrary.org';
  static const String anilistGraphqlUrl = 'https://graphql.anilist.co';

  /// True only when both SUPABASE_URL and SUPABASE_ANON_KEY were passed via
  /// `--dart-define`. When false, My-Lib gracefully defaults to Local-Only mode.
  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static const int defaultCacheMaxMb = 100;
  static const int defaultAnnualReadingGoal = 100;
}
