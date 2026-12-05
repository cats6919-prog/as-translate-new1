/// A normalized rectangle describing only the video picture area.
///
/// Coordinates are fractions of the captured frame (0.0 to 1.0), not screen
/// pixels. The rectangle must be selected by the user before OCR is enabled.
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
      left.isFinite &&
      top.isFinite &&
      width.isFinite &&
      height.isFinite &&
      left >= 0 &&
      top >= 0 &&
      width > 0 &&
      height > 0 &&
      left + width <= 1 &&
      top + height <= 1;

  /// Converts this normalized region to a pixel rectangle.
  /// Returns null for invalid dimensions or a region outside the frame.
  PixelRegion? toPixels({required int frameWidth, required int frameHeight}) {
    if (!isValid || frameWidth <= 0 || frameHeight <= 0) return null;

    final x = (left * frameWidth).round().clamp(0, frameWidth - 1);
    final y = (top * frameHeight).round().clamp(0, frameHeight - 1);
    final right = ((left + width) * frameWidth).round().clamp(x + 1, frameWidth);
    final bottom = ((top + height) * frameHeight).round().clamp(y + 1, frameHeight);

    return PixelRegion(
      left: x,
      top: y,
      width: right - x,
      height: bottom - y,
    );
  }
}

class PixelRegion {
  const PixelRegion({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final int left;
  final int top;
  final int width;
  final int height;
}
