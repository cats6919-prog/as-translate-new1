/// Prevents the same subtitle from being emitted on every captured frame.
class CaptionDeduplicator {
  CaptionDeduplicator({
    this.repeatWindow = const Duration(seconds: 3),
  });

  final Duration repeatWindow;
  String? _lastText;
  DateTime? _lastEmittedAt;

  /// Returns true when [caption] should be sent to translation.
  bool shouldEmit(String caption, DateTime now) {
    final normalized = normalize(caption);
    if (normalized.isEmpty) return false;

    final previous = _lastText;
    final previousAt = _lastEmittedAt;
    if (previous == normalized &&
        previousAt != null &&
        now.difference(previousAt) < repeatWindow) {
      return false;
    }

    _lastText = normalized;
    _lastEmittedAt = now;
    return true;
  }

  static String normalize(String text) =>
      text.replaceAll(RegExp(r'\\s+'), ' ').trim();

  void reset() {
    _lastText = null;
    _lastEmittedAt = null;
  }
}
