abstract interface class SpeechCaptureService {
  /// Starts speech capture. The platform implementation must request and
  /// explain the required Android permission before recording.
  Future<void> start({
    required void Function(String text, {String? language}) onRecognized,
    required void Function(Object error) onError,
  });

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();
}
