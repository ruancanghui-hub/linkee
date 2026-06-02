import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'legal_consent_gate.dart';

const _kLegalConsentAccepted = 'prefs_legal_consent_accepted';

/// 首次启动未同意协议时，在 [child] 之上全屏展示 [LegalConsentGate]。
class LegalConsentWrapper extends StatefulWidget {
  const LegalConsentWrapper({super.key, required this.child});

  final Widget child;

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
  }

  Future<void> _onAgreed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLegalConsentAccepted, true);
    if (!mounted) return;
    setState(() => _accepted = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted == null) {
      return const ColoredBox(
        color: Colors.white,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_accepted!)
          Positioned.fill(
            child: LegalConsentGate(onAgreed: _onAgreed),
          ),
      ],
    );
  }
}
