import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrResultData {
  final String fullText;
  final List<String> extractedWords;

  OcrResultData({
    required this.fullText,
    required this.extractedWords,
  });
}

class OcrService {
  // 한글 + 라틴(영어) 텍스트 인식기
  final TextRecognizer _koreanRecognizer =
      TextRecognizer(script: TextRecognitionScript.korean);

  Future<OcrResultData> extractWordsFromImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText =
        await _koreanRecognizer.processImage(inputImage);

    final fullText = recognizedText.text;
    final Set<String> uniqueWords = {};

    // 한글, 영문 알파벳 조합의 단어 추출 (특수문자 제거)
    final wordRegex = RegExp(r'[가-힣a-zA-Z]{2,}');

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final matches = wordRegex.allMatches(line.text);
        for (final match in matches) {
          final token = match.group(0);
          if (token != null && token.length >= 2) {
            uniqueWords.add(token);
          }
        }
      }
    }

    return OcrResultData(
      fullText: fullText,
      extractedWords: uniqueWords.toList(),
    );
  }

  void dispose() {
    _koreanRecognizer.close();
  }
}
