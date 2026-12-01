class SubtitleLine {
  const SubtitleLine({
    required this.id,
    required this.sourceText,
    required this.translatedText,
    required this.start,
    this.end,
    this.sourceLanguage,
  });

  final String id;
  final String sourceText;
  final String translatedText;
  final Duration start;
  final Duration? end;
  final String? sourceLanguage;

  SubtitleLine copyWith({
    String? translatedText,
    Duration? end,
    String? sourceLanguage,
  }) {
    return SubtitleLine(
      id: id,
      sourceText: sourceText,
      translatedText: translatedText ?? this.translatedText,
      start: start,
      end: end ?? this.end,
      sourceLanguage: sourceLanguage ?? this.sourceLanguage,
    );
  }
}
