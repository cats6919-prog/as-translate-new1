class VideoRegion {
  const VideoRegion({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;

  bool get isValid =>
      left >= 0 &&
      top >= 0 &&
      width > 0 &&
      height > 0 &&
      left + width <= 1 &&
      top + height <= 1;
}

abstract interface class VideoCaptionCaptureService {
  /// Requests Android's visible screen-capture consent and starts capture.
  /// OCR implementations must process only the selected video region.
  Future<void> start({
    required VideoRegion region,
    required void Function(String captionText) onCaption,
    required void Function(Object error) onError,
  });

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();
}
