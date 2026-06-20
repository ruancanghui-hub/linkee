class ImageOcrResult {
  const ImageOcrResult({
    required this.fullText,
    required this.lines,
  });

  final String fullText;
  final List<String> lines;

  bool get isEmpty => fullText.trim().isEmpty;
}
