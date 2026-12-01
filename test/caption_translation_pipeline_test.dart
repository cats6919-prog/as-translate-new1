import 'package:flutter_test/flutter_test.dart';
import 'package:as_translate_new1/services/captions/caption_translation_pipeline.dart';
import 'package:as_translate_new1/services/captions/caption_ocr_service.dart';
import 'package:as_translate_new1/services/captions/video_region.dart';
import 'package:as_translate_new1/services/translation/translation_service.dart';

class FakeOcr implements CaptionOcrService {
  FakeOcr(this.lines);

  final List<String> lines;
  int calls = 0;
  bool closed = false;

  @override
  Future<List<String>> recognizeVideoRegion({
    required List<int> imageBytes,
    required int frameWidth,
    required int frameHeight,
    required VideoRegion region,
  }) async {
    calls++;
    return lines;
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

class FakeTranslator implements TranslationService {
  int calls = 0;

  @override
  Future<String> translateToSinhala({
    required String text,
    String? sourceLanguage,
  }) async {
    calls++;
    return 'සිංහල: $text';
  }
}

void main() {
  test('pipeline translates recognized text from selected region', () async {
    final ocr = FakeOcr(['Hello', 'world']);
    final translator = FakeTranslator();
    final subtitles = <dynamic>[];
    final pipeline = CaptionTranslationPipeline(
      ocr: ocr,
      translator: translator,
      region: const VideoRegion(
        left: 0.1,
        top: 0.5,
        width: 0.8,
        height: 0.4,
      ),
      onSubtitle: subtitles.add,
      onError: (error) => fail('Unexpected pipeline error: $error'),
    );

    await pipeline.processFrame(
      imageBytes: [1, 2, 3],
      frameWidth: 100,
      frameHeight: 100,
    );

    expect(ocr.calls, 1);
    expect(translator.calls, 1);
    expect(subtitles, hasLength(1));
    expect(subtitles.single.sourceText, 'Hello world');
    expect(subtitles.single.translatedText, 'සිංහල: Hello world');
    await pipeline.close();
    expect(ocr.closed, isTrue);
  });

  test('pipeline ignores invalid crop and empty frames', () async {
    final ocr = FakeOcr(['Should not run']);
    final translator = FakeTranslator();
    final pipeline = CaptionTranslationPipeline(
      ocr: ocr,
      translator: translator,
      region: const VideoRegion(left: 0.9, top: 0, width: 0.2, height: 1),
      onSubtitle: (_) {},
      onError: (_) {},
    );

    await pipeline.processFrame(
      imageBytes: [1],
      frameWidth: 100,
      frameHeight: 100,
    );
    await pipeline.processFrame(
      imageBytes: [],
      frameWidth: 100,
      frameHeight: 100,
    );

    expect(ocr.calls, 0);
    expect(translator.calls, 0);
    await pipeline.close();
  });
}
