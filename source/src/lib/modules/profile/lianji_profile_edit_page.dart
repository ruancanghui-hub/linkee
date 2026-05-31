import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/local_profile_service.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/utils/my_utils.dart';

/// 本地资料编辑（无需登录）
class LianjiProfileEditPage extends StatefulWidget {
  const LianjiProfileEditPage({super.key});

  @override
  State<LianjiProfileEditPage> createState() => _LianjiProfileEditPageState();
}

class _LianjiProfileEditPageState extends State<LianjiProfileEditPage> {
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  var _saving = false;

  LocalProfileService get _profile => Get.find<LocalProfileService>();

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _profile.nickname;
    _bioCtrl.text = _profile.bio;
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nicknameCtrl.text.trim();
    if (name.isEmpty) {
      MyUtils.showToast('昵称不能为空');
      return;
    }
    setState(() => _saving = true);
    try {
      await _profile.saveProfile(nickname: name, bio: _bioCtrl.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: LianjiTokens.ink,
        title: const Text('编辑资料'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _nicknameCtrl,
            maxLength: 20,
            decoration: const InputDecoration(
              labelText: '昵称',
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: '个性签名',
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
