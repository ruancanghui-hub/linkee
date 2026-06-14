import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// UMP GDPR consent flow for overseas users (EEA/UK).
class AdConsentService {
  Future<void> requestIfNeeded() async {
    try {
      await _updateConsentInfo();
      await _loadAndShowFormIfRequired();
    } catch (e, st) {
      debugPrint('AdConsentService.requestIfNeeded failed: $e\n$st');
    }
  }

  Future<void> _updateConsentInfo() {
    final completer = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: false),
      completer.complete,
      (FormError error) =>
          completer.completeError(Exception('${error.errorCode}: ${error.message}')),
    );
    return completer.future;
  }

  Future<void> _loadAndShowFormIfRequired() async {
    final completer = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
      if (error != null) {
        completer.completeError(
          Exception('${error.errorCode}: ${error.message}'),
        );
      } else {
        completer.complete();
      }
    });
    return completer.future;
  }
}
