import 'package:google_mobile_ads/google_mobile_ads.dart';

/// v1 always requests non-personalized ads (no ATT).
AdRequest createAdRequest() => const AdRequest(nonPersonalizedAds: true);
