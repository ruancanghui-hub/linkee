export 'image_ocr_types.dart';

import 'image_ocr_types.dart';

/// 模拟器专用 OCR stub（无 MLKit 依赖）。
class ImageOcrService {
  Future<ImageOcrResult> recognize(String imagePath) async {
    return const ImageOcrResult(fullText: '', lines: []);
  }
}
