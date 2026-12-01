import 'package:flutter_test/flutter_test.dart';
import 'package:as_translate_new1/services/captions/caption_deduplicator.dart';

void main() {
  group('CaptionDeduplicator', () {
    test('suppresses repeated caption text during repeat window', () {
      final deduplicator = CaptionDeduplicator();
      final start = DateTime.utc(2026, 1, 1);

      expect(deduplicator.shouldEmit('Hello world', start), isTrue);
      expect(
        deduplicator.shouldEmit('  Hello   world ', start.add(const Duration(seconds: 1))),
        isFalse,
      );
      expect(
        deduplicator.shouldEmit('Hello world', start.add(const Duration(seconds: 4))),
        isTrue,
      );
    });

    test('allows changed captions and ignores empty text', () {
      final deduplicator = CaptionDeduplicator();
      final start = DateTime.utc(2026, 1, 1);

      expect(deduplicator.shouldEmit('  ', start), isFalse);
      expect(deduplicator.shouldEmit('First line', start), isTrue);
      expect(deduplicator.shouldEmit('Second line', start), isTrue);
    });

    test('reset clears prior caption', () {
      final deduplicator = CaptionDeduplicator();
      final start = DateTime.utc(2026, 1, 1);

      expect(deduplicator.shouldEmit('Again', start), isTrue);
      deduplicator.reset();
      expect(deduplicator.shouldEmit('Again', start), isTrue);
    });
  });
}
