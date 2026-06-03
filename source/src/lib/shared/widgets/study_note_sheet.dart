import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/fragment_learn_service.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_pressable.dart';

/// 记录学习心得 Bottom Sheet
Future<bool> showStudyNoteSheet(
  BuildContext context, {
  required Fragment fragment,
  String? chainId,
  String? nodeId,
  String? sectionLabel,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _StudyNoteSheetBody(
      fragment: fragment,
      chainId: chainId,
      nodeId: nodeId,
      sectionLabel: sectionLabel,
    ),
  );
  return result ?? false;
}

class _StudyNoteSheetBody extends StatefulWidget {
  const _StudyNoteSheetBody({
    required this.fragment,
    this.chainId,
    this.nodeId,
    this.sectionLabel,
  });

  final Fragment fragment;
  final String? chainId;
  final String? nodeId;
  final String? sectionLabel;

  @override
  State<_StudyNoteSheetBody> createState() => _StudyNoteSheetBodyState();
}

class _StudyNoteSheetBodyState extends State<_StudyNoteSheetBody> {
  final _noteCtrl = TextEditingController();
  var _markMastered = false;
  var _saving = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save({required bool skipNote}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final learn = Get.find<FragmentLearnService>();
      await learn.recordSession(
        fragment: widget.fragment,
        chainId: widget.chainId,
        nodeId: widget.nodeId,
        note: skipNote ? null : _noteCtrl.text.trim(),
        markMastered: _markMastered,
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final label = widget.sectionLabel ?? widget.fragment.title;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFFAFD),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: LianjiTokens.mutedLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '记录学习心得',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteCtrl,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: '写下本次收获…',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('标记本节为已掌握'),
              value: _markMastered,
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return LianjiTokens.pinkDeep;
                }
                return null;
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return LianjiTokens.pinkDeep.withValues(alpha: 0.4);
                }
                return null;
              }),
              onChanged: (v) => setState(() => _markMastered = v),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: LianjiPressable(
                    onTap: _saving ? null : () => _save(skipNote: true),
                    borderRadius: 14,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LianjiTokens.stroke),
                      ),
                      child: Text(
                        '跳过',
                        style: TextStyle(
                          color: LianjiTokens.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: LianjiPressable(
                    onTap: _saving ? null : () => _save(skipNote: false),
                    borderRadius: 14,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: LianjiTokens.pinkDeep,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              '保存',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 掌握度 Segmented（链路学习 / 详情共用）
class LearnStatusSegmented extends StatelessWidget {
  const LearnStatusSegmented({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final LearnStatus value;
  final ValueChanged<LearnStatus> onChanged;

  static const _options = [
    LearnStatus.unlearned,
    LearnStatus.learning,
    LearnStatus.reviewing,
    LearnStatus.mastered,
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _options.map((s) {
          final active = s == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onChanged(s),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? LianjiTokens.pinkSoft : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? LianjiTokens.pinkDeep : LianjiTokens.stroke,
                    ),
                  ),
                  child: Text(
                    s.displayName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: active ? LianjiTokens.pinkDeep : LianjiTokens.muted,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
