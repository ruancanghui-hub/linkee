import 'package:get/get.dart';

import '../../core/services/default_chain_service.dart';
import '../../core/services/incoming_share_coordinator.dart';
import '../../core/services/link_metadata_service.dart';
import '../../domain/models/chain_node.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/platform.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../domain/repositories/fragment_repository.dart';

/// 分享审核页 Controller：解析 → 一键确认 → 碎片 + 默认链路。
class ShareSaveController extends GetxController {
  ShareSaveController({
    FragmentRepository? fragmentRepo,
    ChainRepository? chainRepo,
    LinkMetadataService? metadataService,
    DefaultChainService? defaultChainService,
  })  : _fragmentRepo = fragmentRepo ?? Get.find<FragmentRepository>(),
        _chainRepo = chainRepo ?? Get.find<ChainRepository>(),
        _metadata = metadataService ?? LinkMetadataService(),
        _defaultChain = defaultChainService ?? DefaultChainService();

  final FragmentRepository _fragmentRepo;
  final ChainRepository _chainRepo;
  final LinkMetadataService _metadata;
  final DefaultChainService _defaultChain;

  final url = ''.obs;
  final parseState = ParseState.loading.obs;
  final parsedFragment = Rxn<Fragment>();
  final existingFragment = Rxn<Fragment>();
  final editTitle = ''.obs;
  final editDescription = ''.obs;
  final tags = <String>[].obs;
  final showEditForm = false.obs;
  final isSaving = false.obs;
  final errorMessage = ''.obs;
  final defaultChainTitle = DefaultChainService.defaultTitle.obs;

  void initWithUrl(String inputUrl) {
    if (url.value == inputUrl &&
        parseState.value != ParseState.loading &&
        parseState.value != ParseState.saved) {
      return;
    }
    url.value = inputUrl;
    parse();
  }

  Future<void> parse() async {
    parseState.value = ParseState.loading;
    errorMessage.value = '';
    existingFragment.value = null;
    parsedFragment.value = null;

    try {
      final existing = await _fragmentRepo.findByUrl(url.value);
      if (existing != null) {
        existingFragment.value = existing;
        parseState.value = ParseState.alreadyExists;
        return;
      }

      final meta = await _metadata.resolve(url.value);
      final fragment = Fragment.create(
        url: url.value,
        title: meta.title,
        description: meta.description,
        coverUrl: meta.coverUrl,
        platform: meta.platform,
        tags: [_inferTag(url.value, meta.platform)],
      );

      parsedFragment.value = fragment;
      editTitle.value = fragment.title;
      editDescription.value = fragment.description ?? '';
      parseState.value = ParseState.success;

      final chain = await _defaultChain.ensureDefaultChain();
      defaultChainTitle.value = chain.title;
    } catch (e) {
      errorMessage.value = e.toString();
      parseState.value = ParseState.failed;
      editTitle.value = LinkMetadataService.fallbackTitleFor(url.value);
    }
  }

  String _inferTag(String url, Platform platform) {
    if (url.contains('bilibili')) return '视频';
    if (url.contains('zhihu') || url.contains('weixin')) return '知识';
    if (url.contains('weibo')) return '资讯';
    return platform.displayName;
  }

  Fragment _buildFragmentForSave() {
    final base = parsedFragment.value;
    final title = editTitle.value.trim().isNotEmpty
        ? editTitle.value.trim()
        : (base?.title ?? LinkMetadataService.fallbackTitleFor(url.value));
    final desc = editDescription.value.trim();
    return Fragment.create(
      url: url.value,
      title: title,
      description: desc.isEmpty ? base?.description : desc,
      coverUrl: base?.coverUrl,
      platform: Platform.fromUrl(url.value),
      tags: tags.isNotEmpty ? tags.toList() : base?.tags ?? [],
    );
  }

  /// 审核确认：保存碎片并挂到默认链路末尾。
  Future<bool> confirmSave() async {
    if (isSaving.value) return false;
    isSaving.value = true;
    errorMessage.value = '';

    try {
      final fragment = _buildFragmentForSave();
      if (fragment.title.isEmpty) {
        errorMessage.value = '标题不能为空';
        return false;
      }

      await _fragmentRepo.create(fragment);

      final chainId = await _defaultChain.defaultChainId();
      final nodes = await _chainRepo.getNodesByChainId(chainId);
      await _chainRepo.addNode(
        ChainNode.create(
          chainId: chainId,
          fragmentId: fragment.id,
          order: nodes.length + 1,
        ),
      );

      parseState.value = ParseState.saved;
      IncomingShareCoordinator.instance.notifyRefreshed();
      return true;
    } catch (e) {
      errorMessage.value = '保存失败：$e';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  void toggleEditForm() => showEditForm.toggle();

  void setEditTitle(String v) => editTitle.value = v;
  void setEditDescription(String v) => editDescription.value = v;

  void addTag(String tag) {
    if (tag.isNotEmpty && !tags.contains(tag)) tags.add(tag);
  }

  void removeTag(String tag) => tags.remove(tag);
}

enum ParseState {
  loading,
  success,
  failed,
  alreadyExists,
  saved,
}
