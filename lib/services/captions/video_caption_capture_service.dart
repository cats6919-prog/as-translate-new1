import 'video_region.dart';

export 'video_region.dart';

abstract interface class VideoCaptionCaptureService {
  /// Starts capture after explicit Android permission and a user-selected crop.
  /// Implementations must crop to [region] before OCR; full-screen OCR is banned.
  Future<void> start({
    required VideoRegion region,
    required void Function(String captionText) onCaption,
    required void Function(Object error) onError,
  });

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();
}
