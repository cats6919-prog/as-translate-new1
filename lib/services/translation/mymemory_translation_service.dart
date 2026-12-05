import 'dart:convert';

import 'package:http/http.dart' as http;

import 'translation_service.dart';

/// Keyless MyMemory translation adapter.
/// The current live-caption workflow defaults to English -> Sinhala.
class MyMemoryTranslationService implements TranslationService {
  MyMemoryTranslationService({http.Client? client}) : _client = client ?? http.Client();

  static const int _maxChunkBytes = 450;
  static final Uri _baseUri = Uri.https('api.mymemory.translated.net', '/get');
  final http.Client _client;

  @override
  Future<String> translateToSinhala({
    required String text,
    String? sourceLanguage,
  }) async {
    final input = text.trim();
    if (input.isEmpty) return '';

    final source = (sourceLanguage == null ||
            sourceLanguage.trim().isEmpty ||
            sourceLanguage.toLowerCase() == 'auto')
        ? 'en'
        : sourceLanguage.trim().toLowerCase();
    final chunks = _splitUtf8(input, _maxChunkBytes);
    final translated = <String>[];

    for (final chunk in chunks) {
      final uri = _baseUri.replace(queryParameters: {
        'q': chunk,
        'langpair': '$source|si-LK',
        'mt': '1',
      });
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Free translation request failed (HTTP ${response.statusCode}).');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final status = decoded['responseStatus'];
      if (status != 200) {
        final details = decoded['responseDetails']?.toString();
        throw Exception(details == null || details.isEmpty
            ? 'Free translation service could not translate this text.'
            : details);
      }
      final data = decoded['responseData'] as Map<String, dynamic>?;
      final value = data?['translatedText'];
      if (value is! String || value.trim().isEmpty) {
        throw const FormatException('Free translation service returned empty text.');
      }
      translated.add(_decodeHtmlEntities(value).trim());
    }
    return translated.join(' ');
  }

  List<String> _splitUtf8(String input, int maxBytes) {
    final words = input.split(RegExp(r'\s+'));
    final chunks = <String>[];
    var current = '';

    for (final word in words) {
      if (word.isEmpty) continue;
      final candidate = current.isEmpty ? word : '$current $word';
      if (utf8.encode(candidate).length <= maxBytes) {
        current = candidate;
      } else {
        if (current.isNotEmpty) chunks.add(current);
        if (utf8.encode(word).length <= maxBytes) {
          current = word;
        } else {
          // Split unusually long unbroken tokens without cutting UTF-8 bytes.
          var part = '';
          for (final rune in word.runes) {
            final next = '$part${String.fromCharCode(rune)}';
            if (utf8.encode(next).length > maxBytes && part.isNotEmpty) {
              chunks.add(part);
              part = String.fromCharCode(rune);
            } else {
              part = next;
            }
          }
          current = part;
        }
      }
    }
    if (current.isNotEmpty) chunks.add(current);
    return chunks;
  }

  String _decodeHtmlEntities(String value) => value
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  void close() => _client.close();
}
