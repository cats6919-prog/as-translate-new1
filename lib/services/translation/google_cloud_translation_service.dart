import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'translation_service.dart';

/// Google Cloud Translation Basic (v2) implementation.
/// The API key is read from encrypted platform storage and is never hardcoded.
class GoogleCloudTranslationService implements TranslationService {
  GoogleCloudTranslationService({
    FlutterSecureStorage? storage,
    http.Client? client,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _client = client ?? http.Client();

  static const String apiKeyStorageName = 'google_cloud_translation_api_key';
  static final Uri _endpoint =
      Uri.https('translation.googleapis.com', '/language/translate/v2');

  final FlutterSecureStorage _storage;
  final http.Client _client;

  Future<void> saveApiKey(String apiKey) async {
    final value = apiKey.trim();
    if (value.isEmpty) {
      await _storage.delete(key: apiKeyStorageName);
      return;
    }
    await _storage.write(key: apiKeyStorageName, value: value);
  }

  Future<bool> hasApiKey() async {
    final value = await _storage.read(key: apiKeyStorageName);
    return value != null && value.trim().isNotEmpty;
  }

  @override
  Future<String> translateToSinhala({
    required String text,
    String? sourceLanguage,
  }) async {
    final input = text.trim();
    if (input.isEmpty) return '';

    final apiKey = await _storage.read(key: apiKeyStorageName);
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw StateError('Google Cloud Translation API key is not configured.');
    }

    final response = await _client
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'X-Goog-Api-Key': apiKey.trim(),
          },
          body: jsonEncode({
            'q': input,
            if (sourceLanguage != null &&
                sourceLanguage.trim().isNotEmpty &&
                sourceLanguage.toLowerCase() != 'auto')
              'source': sourceLanguage.trim(),
            'target': 'si',
            'format': 'text',
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      String message = 'Translation request failed (HTTP ${response.statusCode}).';
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final error = body['error'] as Map<String, dynamic>?;
        final apiMessage = error?['message'] as String?;
        if (apiMessage != null && apiMessage.isNotEmpty) message = apiMessage;
      } catch (_) {
        // Keep the safe status message if the provider response is not JSON.
      }
      throw Exception(message);
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final data = decoded['data'] as Map<String, dynamic>?;
    final translations = data?['translations'] as List<dynamic>?;
    if (translations == null || translations.isEmpty) {
      throw const FormatException('Translation provider returned no translation.');
    }
    final translated = (translations.first as Map<String, dynamic>)['translatedText'];
    if (translated is! String || translated.trim().isEmpty) {
      throw const FormatException('Translation provider returned empty text.');
    }
    return _decodeBasicHtmlEntities(translated).trim();
  }

  String _decodeBasicHtmlEntities(String value) => value
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  void close() => _client.close();
}
