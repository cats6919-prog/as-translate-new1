abstract interface class TranslationService {
  /// Translates recognized source text into Sinhala.
  ///
  /// Implementations must report network/provider failures to the caller and
  /// must not silently return the original text as a successful translation.
  Future<String> translateToSinhala({
    required String text,
    String? sourceLanguage,
  });
}
