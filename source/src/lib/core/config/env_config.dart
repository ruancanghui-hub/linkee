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

  /// AdMob application ID (`ca-app-pub-...~...`).
  static const productionAdmobAppId =
      'ca-app-pub-1210970407399902~6285404990';

  /// AdMob App Open ad unit ID（链记 iOS · open launch）。
  static const productionAdmobAppOpenUnitId =
      'ca-app-pub-1210970407399902/5084003969';

  /// AdMob Rewarded ad unit ID（链记 iOS · 激励视频）。
  static const productionAdmobRewardedUnitId =
      'ca-app-pub-1210970407399902/9454535371';

  static const String admobAppId = String.fromEnvironment(
    'ADMOB_APP_ID',
    defaultValue: productionAdmobAppId,
  );

  /// AdMob App Open ad unit ID.
  static const String admobAppOpenUnitId = String.fromEnvironment(
    'ADMOB_APP_OPEN_UNIT_ID',
    defaultValue: productionAdmobAppOpenUnitId,
  );

  /// AdMob Rewarded ad unit ID.
  static const String admobRewardedUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_UNIT_ID',
    defaultValue: productionAdmobRewardedUnitId,
  );

  /// Google official test IDs (used in debug when dart-define is empty).
  static const testAppOpenAndroid =
      'ca-app-pub-3940256099942544/9257395921';
  static const testAppOpenIos = 'ca-app-pub-3940256099942544/5575463023';
  static const testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';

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
