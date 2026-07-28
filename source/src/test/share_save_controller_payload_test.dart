import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/default_chain_service.dart';
import 'package:lianji/core/services/image_ocr_service.dart';
import 'package:lianji/core/services/incoming_share_coordinator.dart';
import 'package:lianji/core/services/link_metadata_service.dart';
import 'package:lianji/domain/models/chain.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/repositories/chain_repository.dart';
import 'package:lianji/domain/repositories/fragment_repository.dart';
import 'package:lianji/modules/share/share_save_controller.dart';

void main() {
  test('shared title and content populate separate review fields', () async {
    final chain = Chain.create(title: '我的收藏');
    final chainRepo = _ChainRepositoryFake(chain);
    final controller = ShareSaveController(
      fragmentRepo: _FragmentRepositoryFake(),
      chainRepo: chainRepo,
      defaultChainService: _DefaultChainServiceFake(chain),
    );

    await controller.initWithPayload(
      const ShareImportPayload(title: '分享标题', text: '分享正文'),
    );

    expect(controller.editTitle.value, '分享标题');
    expect(controller.editDescription.value, '分享正文');
  });

  test('shared title alone remains a valid review draft', () async {
    final chain = Chain.create(title: '我的收藏');
    final chainRepo = _ChainRepositoryFake(chain);
    final controller = ShareSaveController(
      fragmentRepo: _FragmentRepositoryFake(),
      chainRepo: chainRepo,
      defaultChainService: _DefaultChainServiceFake(chain),
    );

    await controller.initWithPayload(const ShareImportPayload(title: '只有标题'));

    expect(controller.parseState.value, ParseState.success);
    expect(controller.editTitle.value, '只有标题');
    expect(controller.editDescription.value, isEmpty);
  });

  test(
    'shared image remains a valid review draft when OCR finds no text',
    () async {
      final chain = Chain.create(title: '我的收藏');
      final chainRepo = _ChainRepositoryFake(chain);
      final controller = ShareSaveController(
        fragmentRepo: _FragmentRepositoryFake(),
        chainRepo: chainRepo,
        defaultChainService: _DefaultChainServiceFake(chain),
        imageOcrService: _EmptyImageOcrService(),
      );

      await controller.initWithPayload(
        const ShareImportPayload(imagePath: '/shared/share.jpg'),
      );

      expect(controller.parseState.value, ParseState.success);
      expect(controller.editTitle.value, '来自分享的图片');
      expect(controller.sourceImagePath.value, '/shared/share.jpg');
    },
  );

  test(
    'shared title and content remain editable when URL parsing fails',
    () async {
      final chain = Chain.create(title: '我的收藏');
      final chainRepo = _ChainRepositoryFake(chain);
      final controller = ShareSaveController(
        fragmentRepo: _FragmentRepositoryFake(),
        chainRepo: chainRepo,
        defaultChainService: _DefaultChainServiceFake(chain),
        metadataService: _ThrowingMetadataService(),
      );

      await controller.initWithPayload(
        const ShareImportPayload(
          url: 'https://example.com/article',
          title: '分享标题',
          text: '分享正文',
        ),
      );
      await pumpEventQueue();

      expect(controller.parseState.value, ParseState.failed);
      expect(controller.editTitle.value, '分享标题');
      expect(controller.editDescription.value, '分享正文');
    },
  );
}

class _FragmentRepositoryFake extends Fake implements FragmentRepository {
  @override
  Future<Fragment?> findByUrl(String url) async => null;
}

class _ChainRepositoryFake extends Fake implements ChainRepository {
  _ChainRepositoryFake(this.chain);

  final Chain chain;

  @override
  Future<List<Chain>> getAllChains() async => [chain];
}

class _DefaultChainServiceFake extends Fake implements DefaultChainService {
  _DefaultChainServiceFake(this.chain);

  final Chain chain;

  @override
  Future<Chain> ensureDefaultChain() async => chain;
}

class _ThrowingMetadataService extends LinkMetadataService {
  @override
  Future<LinkMetadata> resolve(String url, {String? shareText}) async {
    throw StateError('metadata unavailable');
  }
}

class _EmptyImageOcrService extends ImageOcrService {
  @override
  Future<ImageOcrResult> recognize(String imagePath) async {
    return const ImageOcrResult(fullText: '', lines: []);
  }
}
