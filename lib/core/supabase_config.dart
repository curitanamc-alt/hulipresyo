/// Supabase project credentials.
///
/// Option A: pass them at build/run time:
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=xxxx
///
/// Option B: replace the empty default values below with your project URL
/// and anon/publishable (public) key from
/// Supabase Dashboard > Project Settings > API.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rubkfqydjpjmmqemavlh.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_SsxsuBkHiLIRjB8eY5XEag__ElTzu5-',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
