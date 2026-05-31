enum Flavor { dev, staging, prod }

/// `--dart-define=SUPABASE_URL=...` / `SUPABASE_ANON_KEY=...`
class EnvConfig {
  static late Flavor flavor;
  static late String baseUrl;
  static bool _loaded = false;

  /// Supabase project URL (no trailing slash).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  /// Supabase anon (public) key.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isProd => flavor == Flavor.prod;

  static void load(Flavor value) {
    if (_loaded) return;
    flavor = value;
    switch (flavor) {
      case Flavor.dev:
        baseUrl = 'https://api-dev.example.com/';
        break;
      case Flavor.staging:
        baseUrl = 'https://api-staging.example.com/';
        break;
      case Flavor.prod:
        baseUrl = 'https://api.example.com/';
        break;
    }
    _loaded = true;
  }
}
