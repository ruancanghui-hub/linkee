import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/core/services/feedback_local_store.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:uuid/uuid.dart';

/// 「我的」- 意见反馈：分类 + 正文，保存到本机（分类存英文 key，便于跨语言）
class FeedbackSubmitPage extends StatefulWidget {
  const FeedbackSubmitPage({super.key});

  @override
  State<FeedbackSubmitPage> createState() => _FeedbackSubmitPageState();
}

class _FeedbackSubmitPageState extends State<FeedbackSubmitPage> {
  static const _keys = ['feature', 'bug', 'account', 'other'];
  String _categoryKey = _keys.first;
  final _contentCtrl = TextEditingController();
  static const _contentMax = 2000;
  bool _submitting = false;

  @override
  void dispose() {
    _contentCtrl.dispose();
    super.dispose();
  }

  String _labelFor(AppLocalizations l10n, String key) {
    switch (key) {
      case 'feature':
        return l10n.feedbackTypeFeature;
      case 'bug':
        return l10n.feedbackTypeBug;
      case 'account':
        return l10n.feedbackTypeAccount;
      case 'other':
        return l10n.feedbackTypeOther;
      default:
        return key;
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    _submitting = true;
    HapticFeedback.mediumImpact();
    final text = _contentCtrl.text.trim();
    final l10n = AppLocalizations.of(context);
    if (text.isEmpty) {
      TDToast.showText(l10n.toastFeedbackEmpty, context: context);
      _submitting = false;
      return;
    }
    if (text.length > _contentMax) {
      TDToast.showText(
        l10n.toastFeedbackTooLong(_contentMax),
        context: context,
      );
      _submitting = false;
      return;
    }
    try {
      await FeedbackLocalStore.append(
        id: const Uuid().v4(),
        category: _categoryKey,
        content: text,
        createdAt: DateTime.now(),
      );
      if (mounted) {
        TDToast.showText(l10n.toastFeedbackSavedLocal, context: context);
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) _submitting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: TDNavBar(
        useDefaultBack: false,
        leftBarItems: fdNavBarBackItems(context),
        title: l10n.feedbackTitle,
        titleColor: td.textColorPrimary,
        backgroundColor: td.bgColorPage,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TDText(
            l10n.feedbackIntro,
            font: td.fontBodyLarge,
            textColor: td.textColorPrimary,
          ),
          const SizedBox(height: 20),
          TDText(
            l10n.feedbackTypeLabel,
            font: td.fontBodyMedium,
            textColor: td.textColorPrimary,
          ),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderSide: BorderSide(color: td.componentStrokeColor),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _categoryKey,
                isExpanded: true,
                dropdownColor: td.bgColorContainer,
                style: TextStyle(color: td.textColorPrimary),
                items: _keys
                    .map(
                      (k) => DropdownMenuItem(
                        value: k,
                        child: Text(_labelFor(l10n, k)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _categoryKey = v);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          TDTextarea(
            label: l10n.feedbackContentLabel,
            controller: _contentCtrl,
            hintText: l10n.feedbackContentHint,
            maxLines: 10,
            minLines: 6,
            maxLength: _contentMax,
            layout: TDTextareaLayout.vertical,
          ),
          const SizedBox(height: 24),
          TDButton(
            text: l10n.commonSubmit,
            type: TDButtonType.fill,
            theme: TDButtonTheme.primary,
            isBlock: true,
            size: TDButtonSize.large,
            disabled: _submitting,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}
