import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ImageOcrResult {
  const ImageOcrResult({
    required this.fullText,
    required this.lines,
  });

  final String fullText;
  final List<String> lines;

  bool get isEmpty => fullText.trim().isEmpty;
}

/// 图片 OCR（本地端上识别）
class ImageOcrService {
  Future<ImageOcrResult> recognize(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      return const ImageOcrResult(fullText: '', lines: []);
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.chinese);
    try {
      final input = InputImage.fromFilePath(imagePath);
      final text = await recognizer.processImage(input);
      final lines = <String>[];
      for (final block in text.blocks) {
        for (final line in block.lines) {
          final value = line.text.trim();
          if (value.isNotEmpty) lines.add(value);
        }
      }
      return ImageOcrResult(
        fullText: text.text.trim(),
        lines: lines,
      );
    } catch (_) {
      return const ImageOcrResult(fullText: '', lines: []);
    } finally {
      recognizer.close();
    }
  }
}
