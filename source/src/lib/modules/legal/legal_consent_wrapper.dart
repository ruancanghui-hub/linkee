import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'legal_consent_gate.dart';

const _kLegalConsentAccepted = 'prefs_legal_consent_accepted';

/// 首次使用时先展示协议。独立导航栈保证两份协议可在欢迎页上方阅读。
class LegalConsentWrapper extends StatefulWidget {
  const LegalConsentWrapper({super.key, required this.child, this.onReady});

  final Widget child;
  final VoidCallback? onReady;

  @override
  State<LegalConsentWrapper> createState() => _LegalConsentWrapperState();
}

class _LegalConsentWrapperState extends State<LegalConsentWrapper> {
  bool? _accepted;

  @override
  void initState() {
    super.initState();
    _loadConsent();
  }

  Future<void> _loadConsent() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _accepted = prefs.getBool(_kLegalConsentAccepted) ?? false;
    });
    if (_accepted!) _notifyReady();
  }

  Future<void> _onAgreed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLegalConsentAccepted, true);
    if (!mounted) return;
    setState(() => _accepted = true);
    _notifyReady();
  }

  void _notifyReady() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted == null) {
      return const ColoredBox(
        color: Colors.white,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_accepted!) return widget.child;
    return Navigator(
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => LegalConsentGate(onAgreed: _onAgreed),
      ),
    );
  }
}
