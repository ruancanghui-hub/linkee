import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../legal/legal_asset_paths.dart';

/// 链记 · 隐私政策（Markdown 正文）
class LianjiPrivacyPolicyPage extends StatefulWidget {
  const LianjiPrivacyPolicyPage({super.key});

  @override
  State<LianjiPrivacyPolicyPage> createState() => _LianjiPrivacyPolicyPageState();
}

class _LianjiPrivacyPolicyPageState extends State<LianjiPrivacyPolicyPage> {
  late Future<String> _load;
  Locale? _loadedLocale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_loadedLocale != locale) {
      _loadedLocale = locale;
      _load = rootBundle.loadString(LegalAssetPaths.privacyPath(locale));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: LianjiTokens.ink,
        title: Text(
          LegalAssetPaths.useChineseMarkdown(Localizations.localeOf(context))
              ? '隐私政策'
              : 'Privacy Policy',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: FutureBuilder<String>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
            );
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '无法加载隐私政策，请稍后重试',
                  style: TextStyle(color: LianjiTokens.muted),
                ),
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            child: _MarkdownBody(data: snapshot.data!),
          );
        },
      ),
    );
  }
}

class _MarkdownBody extends StatelessWidget {
  const _MarkdownBody({required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final lines = data.split('\n');
    final children = <Widget>[];

    for (final line in lines) {
      if (line.startsWith('# ')) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Text(
            line.substring(2),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: LianjiTokens.ink,
              height: 1.3,
            ),
          ),
        ));
      } else if (line.startsWith('## ')) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(
            line.substring(3),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: LianjiTokens.ink,
            ),
          ),
        ));
      } else if (line.startsWith('### ')) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(
            line.substring(4),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.ink,
            ),
          ),
        ));
      } else if (line.startsWith('- ')) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• ', style: TextStyle(color: LianjiTokens.pinkDeep, fontSize: 16)),
              Expanded(
                child: Text(
                  line.substring(2),
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: LianjiTokens.ink.withValues(alpha: 0.88),
                  ),
                ),
              ),
            ],
          ),
        ));
      } else if (line.trim().isEmpty) {
        children.add(const SizedBox(height: 8));
      } else if (line.startsWith('**') && line.endsWith('**')) {
        children.add(Text(
          line.replaceAll('**', ''),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.muted,
          ),
        ));
      } else if (line.startsWith('---')) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Divider(color: LianjiTokens.stroke),
        ));
      } else {
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            line,
            style: TextStyle(
              fontSize: 15,
              height: 1.55,
              color: LianjiTokens.ink.withValues(alpha: 0.88),
            ),
          ),
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
