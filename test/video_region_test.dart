import 'package:flutter_test/flutter_test.dart';
import 'package:as_translate_new1/services/captions/video_region.dart';

void main() {
  group('VideoRegion', () {
    test('accepts a normalized in-frame rectangle', () {
      const region = VideoRegion(
        left: 0.1,
        top: 0.2,
        width: 0.8,
        height: 0.6,
      );
      expect(region.isValid, isTrue);
    });

    test('rejects rectangles outside the frame and non-finite values', () {
      expect(
        const VideoRegion(left: 0.8, top: 0, width: 0.3, height: 1).isValid,
        isFalse,
      );
      expect(
        const VideoRegion(left: double.nan, top: 0, width: 1, height: 1)
            .isValid,
        isFalse,
      );
    });

    test('converts normalized coordinates to pixel bounds', () {
      const region = VideoRegion(
        left: 0.25,
        top: 0.5,
        width: 0.5,
        height: 0.25,
      );
      final pixels = region.toPixels(frameWidth: 1000, frameHeight: 800);
      expect(pixels?.left, 250);
      expect(pixels?.top, 400);
      expect(pixels?.width, 500);
      expect(pixels?.height, 200);
    });

    test('returns null for invalid frame dimensions', () {
      const region = VideoRegion(left: 0, top: 0, width: 1, height: 1);
      expect(region.toPixels(frameWidth: 0, frameHeight: 100), isNull);
    });
  });
}
