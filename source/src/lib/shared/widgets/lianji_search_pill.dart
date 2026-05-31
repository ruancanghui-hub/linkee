import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

class LianjiSearchPill extends StatelessWidget {
  const LianjiSearchPill({
    super.key,
    required this.placeholder,
    this.onTap,
  });

  final String placeholder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 12,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const LianjiHugeIcon('search', size: 20, color: Color(0xFF8F88AC)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: LianjiTypography.body,
                  color: LianjiTokens.mutedLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 可输入的搜索框（搜索 Tab）
class LianjiSearchField extends StatefulWidget {
  const LianjiSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  State<LianjiSearchField> createState() => _LianjiSearchFieldState();
}

class _LianjiSearchFieldState extends State<LianjiSearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.isNotEmpty;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const LianjiHugeIcon('search', size: 20, color: Color(0xFF8F88AC)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onSubmitted,
              style: TextStyle(
                fontSize: LianjiTypography.body,
                color: LianjiTokens.ink,
              ),
              decoration: InputDecoration(
                hintText: widget.placeholder,
                hintStyle: TextStyle(
                  fontSize: LianjiTypography.body,
                  color: LianjiTokens.mutedLight,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (hasText)
            LianjiPressable(
              onTap: widget.onClear,
              borderRadius: 12,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: LianjiHugeIcon('close', size: 18, color: LianjiTokens.muted),
              ),
            ),
        ],
      ),
    );
  }
}
