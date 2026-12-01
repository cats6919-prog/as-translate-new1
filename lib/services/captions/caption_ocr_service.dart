import 'video_region.dart';

/// OCR adapters must crop the captured image to [region] before recognition.
/// Whole-screen OCR is intentionally not part of this interface.
abstract interface class CaptionOcrService {
  Future<List<String>> recognizeVideoRegion({
    required List<int> imageBytes,
    required int frameWidth,
    required int frameHeight,
    required VideoRegion region,
  });

  Future<void> close();
}
