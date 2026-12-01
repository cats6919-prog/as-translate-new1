import 'dart:async';

import '../../features/live_translation/models/subtitle_line.dart';
import 'caption_deduplicator.dart';
import 'caption_ocr_service.dart';
import 'video_region.dart';
import '../translation/translation_service.dart';

/// Coordinates cropped-video OCR, duplicate suppression and Sinhala translation.
///
/// The OCR adapter is responsible for cropping the frame to [region] before
/// recognition. Frames are processed one at a time so slow OCR/translation
/// calls cannot create an unbounded queue.
class CaptionTranslationPipeline {
  CaptionTranslationPipeline({
    required this.ocr,
    required this.translator,
    required this.region,
    required this.onSubtitle,
    required this.onError,
    CaptionDeduplicator? deduplicator,
  }) : _deduplicator = deduplicator ?? CaptionDeduplicator();

  final CaptionOcrService ocr;
  final TranslationService translator;
  final VideoRegion region;
  final void Function(SubtitleLine subtitle) onSubtitle;
  final void Function(Object error) onError;
  final CaptionDeduplicator _deduplicator;

  bool _isProcessing = false;
  bool _isClosed = false;
  int _nextId = 0;
  DateTime? _startedAt;

  bool get isProcessing => _isProcessing;

  Future<void> processFrame({
    required List<int> imageBytes,
    required int frameWidth,
    required int frameHeight,
    String? sourceLanguage,
  }) async {
    if (_isClosed || _isProcessing) return;
    if (imageBytes.isEmpty || region.toPixels(
      frameWidth: frameWidth,
      frameHeight: frameHeight,
    ) == null) {
      return;
    }

    _isProcessing = true;
    try {
      final recognized = await ocr.recognizeVideoRegion(
        imageBytes: imageBytes,
        frameWidth: frameWidth,
        frameHeight: frameHeight,
        region: region,
      );
      if (_isClosed) return;

      final text = CaptionDeduplicator.normalize(recognized.join(' '));
      final now = DateTime.now();
      if (!_deduplicator.shouldEmit(text, now)) return;

      final translated = await translator.translateToSinhala(
        text: text,
        sourceLanguage: sourceLanguage,
      );
      if (_isClosed) return;

      final start = _startedAt ??= now;
      onSubtitle(SubtitleLine(
        id: 'caption-${_nextId++}',
        sourceText: text,
        translatedText: translated,
        start: now.difference(start),
        sourceLanguage: sourceLanguage,
      ));
    } catch (error) {
      if (!_isClosed) onError(error);
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    await ocr.close();
  }
}
