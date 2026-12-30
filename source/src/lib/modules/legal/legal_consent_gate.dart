import 'dart:io' show exit;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import '../../features/weekend/kit.dart';
import 'legal_asset_paths.dart';
import 'legal_documents_pages.dart';

class LegalConsentGate extends StatelessWidget {
  const LegalConsentGate({super.key, required this.onAgreed});
  final VoidCallback onAgreed;

  static void _exitApp() {
    if (kIsWeb) {
      SystemNavigator.pop();
    } else {
      exit(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    void show(String title, String assetPath) {
      showLegalDocumentModal(
        context,
        title: title,
        assetPath: assetPath,
        loadErrorMessage: l10n.legalMdLoadError,
      );
    }

    return Scaffold(
      body: Paper(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (ctx, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Art(
                      'welcome',
                      height: (box.maxHeight * .39).clamp(118, 348),
                      width: box.maxWidth,
                    ),
                    Column(
                      children: [
                        Text(
                          l10n.legalConsentTitle,
                          style: serif(28),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          l10n.legalConsentMessage,
                          style: const TextStyle(
                            color: muted,
                            fontSize: 16,
                            height: 1.65,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () => show(
                                l10n.legalTermsTitle,
                                LegalAssetPaths.termsPath(locale),
                              ),
                              child: Text(l10n.legalConsentViewTerms),
                            ),
                            TextButton(
                              onPressed: () => show(
                                l10n.legalPrivacyTitle,
                                LegalAssetPaths.privacyPath(locale),
                              ),
                              child: Text(l10n.legalConsentViewPrivacy),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Column(
                        children: [
                          LetterButton(
                            l10n.legalConsentAgree,
                            onPressed: onAgreed,
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: _exitApp,
                            child: Text(l10n.legalConsentDisagree),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
