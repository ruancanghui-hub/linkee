import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/services/collector_progress_service.dart';
import '../../core/services/default_chain_service.dart';
import '../../core/services/local_profile_service.dart';
import '../../domain/models/fragment_save_context.dart';
import '../../domain/models/learn_status.dart';
import '../../domain/models/save_reward_result.dart';
import '../../core/services/image_ocr_service.dart';
import '../../core/services/incoming_share_coordinator.dart';
import '../../core/services/link_metadata_service.dart';
import '../../core/services/share_image_store.dart';
import '../../domain/models/chain.dart';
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
    ImageOcrService? imageOcrService,
    ShareImageStore? shareImageStore,
  }) : _fragmentRepo = fragmentRepo ?? Get.find<FragmentRepository>(),
       _chainRepo = chainRepo ?? Get.find<ChainRepository>(),
       _metadata = metadataService ?? LinkMetadataService(),
       _defaultChain = defaultChainService ?? DefaultChainService(),
       _imageOcr = imageOcrService ?? ImageOcrService(),
       _shareImageStore = shareImageStore ?? ShareImageStore();

  final FragmentRepository _fragmentRepo;
  final ChainRepository _chainRepo;
  final LinkMetadataService _metadata;
  final DefaultChainService _defaultChain;
  final ImageOcrService _imageOcr;
  final ShareImageStore _shareImageStore;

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
  final chains = <Chain>[].obs;
  final selectedChainId = ''.obs;
  final selectedChainTitle = ''.obs;
  final sourceTitle = ''.obs;
  final sourceText = ''.obs;
  final sourceImagePath = ''.obs;
  final ocrPreview = ''.obs;
  final lastSaveReward = Rxn<SaveRewardResult>();
  final fromExternalShare = false.obs;
  final metadataConfidence = 0.0.obs;
  final metadataNeedsReview = true.obs;
  final metadataParseSource = ''.obs;

  void initWithUrl(
    String inputUrl, {
    String? incomingTitle,
    String? incomingText,
    String? incomingImagePath,
  }) {
    sourceTitle.value = incomingTitle?.trim() ?? '';
    sourceText.value = incomingText?.trim() ?? '';
    sourceImagePath.value = incomingImagePath?.trim() ?? '';
    ocrPreview.value = '';
    if (url.value == inputUrl &&
        parseState.value != ParseState.loading &&
        parseState.value != ParseState.saved) {
      return;
    }
    fromExternalShare.value = false;
    url.value = inputUrl;
    parse();
  }

  Future<void> initWithPayload(ShareImportPayload payload) async {
    fromExternalShare.value = true;
    final payloadUrl = payload.url?.trim() ?? '';
    if (payloadUrl.isNotEmpty) {
      initWithUrl(
        payloadUrl,
        incomingTitle: payload.title,
        incomingText: payload.text,
        incomingImagePath: payload.imagePath,
      );
      fromExternalShare.value = true;
      return;
    }
    sourceTitle.value = payload.title?.trim() ?? '';
    sourceText.value = payload.text?.trim() ?? '';
    sourceImagePath.value = payload.imagePath?.trim() ?? '';
    ocrPreview.value = '';
    await parseFromTextOrImage();
  }

  Future<void> parse() async {
    parseState.value = ParseState.loading;
    errorMessage.value = '';
    existingFragment.value = null;
    parsedFragment.value = null;

    try {
      await _loadChains();

      final existing = await _fragmentRepo.findByUrl(url.value);
      if (existing != null) {
        existingFragment.value = existing;
        parseState.value = ParseState.alreadyExists;
        return;
      }

      String? ocrText;
      if (sourceImagePath.value.trim().isNotEmpty) {
        final result = await _imageOcr.recognize(sourceImagePath.value.trim());
        if (result.lines.isNotEmpty) {
          ocrPreview.value = result.lines.take(8).join('\n');
        }
        ocrText = result.fullText.trim().isNotEmpty
            ? result.fullText.trim()
            : null;
      }

      final meta = await _metadata.resolve(
        url.value,
        shareText: [
          sourceTitle.value.trim(),
          sourceText.value.trim(),
        ].where((e) => e.isNotEmpty).join('\n'),
      );
      metadataConfidence.value = meta.confidence;
      metadataNeedsReview.value = meta.needsReview;
      metadataParseSource.value = meta.source.name;
      debugPrint(
        'ShareSaveController: meta resolved - title=${meta.title}, '
        'coverUrl=${meta.coverUrl}, confidence=${meta.confidence}, '
        'needsReview=${meta.needsReview}, source=${meta.source}',
      );

      String? localCoverPath;
      final coverUrl = meta.coverUrl?.trim();
      if (coverUrl != null && coverUrl.isNotEmpty) {
        localCoverPath = await _shareImageStore.cacheRemoteCover(
          coverUrl,
          refererUrl: url.value,
        );
      }

      final mergedDescription = [
        meta.description?.trim() ?? '',
        sourceText.value.trim(),
        ocrText ?? '',
      ].where((e) => e.isNotEmpty).join('\n');
      final sharedTitle = sourceTitle.value.trim();
      final fragment = Fragment.create(
        url: url.value,
        title: sharedTitle.isNotEmpty ? sharedTitle : meta.title,
        description: mergedDescription.isEmpty ? null : mergedDescription,
        coverUrl: meta.coverUrl,
        localCoverPath: localCoverPath,
        platform: meta.platform,
        tags: [_inferTag(url.value, meta.platform)],
      );
      debugPrint(
        'ShareSaveController: fragment created - coverUrl=${fragment.coverUrl}, sourceImagePath=${sourceImagePath.value}',
      );

      parsedFragment.value = fragment;
      editTitle.value = fragment.title;
      editDescription.value = fragment.description ?? '';
      parseState.value = ParseState.success;

      final chain = await _defaultChain.ensureDefaultChain();
      defaultChainTitle.value = chain.title;
      _setSelectedChain(chain.id, chain.title);
    } catch (e) {
      errorMessage.value = e.toString();
      parseState.value = ParseState.failed;
      editTitle.value = sourceTitle.value.trim().isNotEmpty
          ? sourceTitle.value.trim()
          : LinkMetadataService.fallbackTitleFor(url.value);
      editDescription.value = sourceText.value.trim();
    }
  }

  Future<void> parseFromTextOrImage() async {
    parseState.value = ParseState.loading;
    errorMessage.value = '';
    existingFragment.value = null;
    parsedFragment.value = null;
    editTitle.value = '';
    editDescription.value = '';

    try {
      await _loadChains();
      final sharedTitle = sourceTitle.value.trim();
      final text = sourceText.value.trim();
      final imagePath = sourceImagePath.value.trim();
      var ocrText = '';
      if (imagePath.isNotEmpty) {
        final result = await _imageOcr.recognize(imagePath);
        ocrText = result.fullText;
        ocrPreview.value = result.lines.take(8).join('\n');
      }

      final merged = [
        text,
        ocrText,
      ].where((e) => e.trim().isNotEmpty).join('\n');
      if (merged.trim().isEmpty && sharedTitle.isEmpty && imagePath.isEmpty) {
        errorMessage.value = '未识别到可用文本，请手动填写标题';
        parseState.value = ParseState.failed;
        editTitle.value = '来自分享的内容';
        return;
      }

      final lines = merged
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final title = sharedTitle.isNotEmpty
          ? sharedTitle
          : (lines.isEmpty ? '来自分享的图片' : lines.first);
      final desc = sharedTitle.isNotEmpty
          ? merged
          : (lines.length <= 1 ? '' : lines.skip(1).join('\n'));
      final normalizedTitle = title.length > 60
          ? title.substring(0, 60)
          : title;
      final descText = desc.trim();

      final fragment = Fragment.create(
        url: '',
        title: normalizedTitle,
        description: descText.isEmpty ? null : descText,
        platform: Platform.other,
        tags: const ['图片识别'],
      );
      parsedFragment.value = fragment;
      editTitle.value = normalizedTitle;
      editDescription.value = descText;
      showEditForm.value = true;
      parseState.value = ParseState.success;
    } catch (e) {
      errorMessage.value = '识别失败：$e';
      parseState.value = ParseState.failed;
      editTitle.value = sourceTitle.value.trim().isNotEmpty
          ? sourceTitle.value.trim()
          : '来自分享的内容';
    }
  }

  String _inferTag(String url, Platform platform) {
    if (url.contains('bilibili')) return '视频';
    if (url.contains('kuaishou')) return '视频';
    if (url.contains('zhihu') || url.contains('weixin')) return '知识';
    if (url.contains('weibo')) return '资讯';
    return platform.displayName;
  }

  Future<Fragment> _buildFragmentForSave() async {
    final base = parsedFragment.value;
    final title = editTitle.value.trim().isNotEmpty
        ? editTitle.value.trim()
        : (base?.title ?? LinkMetadataService.fallbackTitleFor(url.value));
    final desc = editDescription.value.trim();
    final localCover = await _shareImageStore.persistIfNeeded(
      sourceImagePath.value.trim().isNotEmpty ? sourceImagePath.value : null,
    );
    return Fragment.create(
      url: url.value.trim().isEmpty
          ? 'local://share/${DateTime.now().millisecondsSinceEpoch}'
          : url.value,
      title: title,
      description: desc.isEmpty ? base?.description : desc,
      coverUrl: base?.coverUrl,
      localCoverPath: localCover,
      platform: url.value.trim().isEmpty
          ? Platform.other
          : Platform.fromUrl(url.value),
      tags: tags.isNotEmpty ? tags.toList() : base?.tags ?? [],
    );
  }

  Future<void> _loadChains() async {
    final list = await _chainRepo.getAllChains();
    chains.assignAll(list);
    final defaultChain = await _defaultChain.ensureDefaultChain();
    defaultChainTitle.value = defaultChain.title;
    if (selectedChainId.value.isEmpty) {
      _setSelectedChain(defaultChain.id, defaultChain.title);
      return;
    }
    final exists = list.any((e) => e.id == selectedChainId.value);
    if (!exists) _setSelectedChain(defaultChain.id, defaultChain.title);
  }

  void _setSelectedChain(String id, String title) {
    selectedChainId.value = id;
    selectedChainTitle.value = title;
  }

  void selectChain(Chain chain) {
    _setSelectedChain(chain.id, chain.title);
  }

  /// 审核确认：保存碎片并挂到目标链路末尾。
  Future<bool> confirmSave() async {
    if (isSaving.value) return false;
    isSaving.value = true;
    errorMessage.value = '';

    try {
      final currentChainId = selectedChainId.value.isNotEmpty
          ? selectedChainId.value
          : await _defaultChain.defaultChainId();

      Fragment fragment;
      var isNewFragment = false;
      if (parseState.value == ParseState.alreadyExists &&
          existingFragment.value != null) {
        fragment = existingFragment.value!;
      } else {
        fragment = await _buildFragmentForSave();
        if (fragment.title.isEmpty) {
          errorMessage.value = '标题不能为空';
          return false;
        }
        await _fragmentRepo.create(fragment);
        isNewFragment = true;
      }

      final nodes = await _chainRepo.getNodesByChainId(currentChainId);
      final alreadyInChain = nodes.any((e) => e.fragmentId == fragment.id);
      if (alreadyInChain) {
        errorMessage.value = '该内容已在当前链路中';
        return false;
      }
      await _chainRepo.addNode(
        ChainNode.create(
          chainId: currentChainId,
          fragmentId: fragment.id,
          order: nodes.length + 1,
        ),
      );

      if (isNewFragment && Get.isRegistered<CollectorProgressService>()) {
        final chainFragmentCount = nodes.length + 1;
        var masteredCount = 0;
        try {
          final mastered = await _fragmentRepo.getByLearnStatus(
            LearnStatus.mastered,
          );
          masteredCount = mastered.length;
        } catch (_) {}
        final joinDays = Get.isRegistered<LocalProfileService>()
            ? Get.find<LocalProfileService>().joinDays
            : 1;
        final saveCtx = FragmentSaveContext(
          chainFragmentCount: chainFragmentCount,
          hasShareImage:
              sourceImagePath.value.isNotEmpty ||
              (fragment.localCoverPath?.isNotEmpty ?? false),
          masteredFragmentCount: masteredCount,
          joinDays: joinDays,
        );
        lastSaveReward.value = await Get.find<CollectorProgressService>()
            .onFragmentSaved(
              fragment,
              isNew: true,
              fromShareExtension: fromExternalShare.value,
              ctx: saveCtx,
            );
      } else {
        lastSaveReward.value = null;
      }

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

enum ParseState { loading, success, failed, alreadyExists, saved }
