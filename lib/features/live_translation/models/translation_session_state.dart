enum TranslationMode { voice, captions }

enum TranslationSessionStatus {
  idle,
  requestingPermission,
  starting,
  running,
  paused,
  stopping,
  stopped,
  error,
}

class TranslationSessionState {
  const TranslationSessionState({
    this.mode,
    this.status = TranslationSessionStatus.idle,
    this.message,
  });

  final TranslationMode? mode;
  final TranslationSessionStatus status;
  final String? message;

  bool get isActive =>
      status == TranslationSessionStatus.running ||
      status == TranslationSessionStatus.paused;

  TranslationSessionState copyWith({
    TranslationMode? mode,
    TranslationSessionStatus? status,
    String? message,
    bool clearMessage = false,
  }) {
    return TranslationSessionState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}
