import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// File-based Groq Whisper adapter.
///
/// Audio must be captured or selected by the app before calling this service.
/// Groq's speech-to-text endpoint is not a continuous streaming endpoint.
class GroqTranscript {
  const GroqTranscript({required this.text, this.language});
  final String text;
  final String? language;
}

class GroqWhisperService {
  GroqWhisperService({
    FlutterSecureStorage? storage,
    http.Client? client,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _client = client ?? http.Client();

  static const String _apiKeyStorageKey = 'groq_api_key';
  static const String _endpoint =
      'https://api.groq.com/openai/v1/audio/transcriptions';

  final FlutterSecureStorage _storage;
  final http.Client _client;

  Future<GroqTranscript> transcribe({
    required Uint8List audioBytes,
    required String fileName,
    String model = 'whisper-large-v3-turbo',
    String? language,
  }) async {
    if (audioBytes.isEmpty) {
      throw ArgumentError('Audio data is empty.');
    }
    if (audioBytes.length > 25 * 1024 * 1024) {
      throw ArgumentError('Audio file exceeds the 25 MB upload limit.');
    }

    final apiKey = (await _storage.read(key: _apiKeyStorageKey))?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      throw StateError('Add your Groq API key in Translation Settings first.');
    }

    final request = http.MultipartRequest('POST', Uri.parse(_endpoint))
      ..headers['Authorization'] = 'Bearer $apiKey'
      ..fields['model'] = model
      ..fields['response_format'] = 'verbose_json'
      ..fields['temperature'] = '0'
      ..files.add(http.MultipartFile.fromBytes(
        'file',
        audioBytes,
        filename: fileName,
      ));

    if (language != null && language.trim().isNotEmpty &&
        language.toLowerCase() != 'auto') {
      request.fields['language'] = language.trim().toLowerCase();
    }

    final streamed = await _client.send(request).timeout(
          const Duration(minutes: 2),
        );
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = 'Groq transcription failed (HTTP ${response.statusCode}).';
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final error = body['error'];
        if (error is Map && error['message'] is String) {
          detail = error['message'] as String;
        }
      } catch (_) {
        // Keep the safe generic error if the response is not JSON.
      }
      throw Exception(detail);
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final transcript = decoded['text'];
    if (transcript is! String || transcript.trim().isEmpty) {
      throw const FormatException('Groq returned an empty transcript.');
    }
    final detected = decoded['language']?.toString().toLowerCase();
    return GroqTranscript(
      text: transcript.trim(),
      language: _languageCode(detected),
    );
  }

  String? _languageCode(String? language) {
    if (language == null || language.isEmpty) return null;
    const codes = <String, String>{
      'english': 'en', 'sinhala': 'si', 'tamil': 'ta', 'hindi': 'hi',
      'japanese': 'ja', 'korean': 'ko', 'chinese': 'zh', 'spanish': 'es',
      'french': 'fr', 'german': 'de', 'italian': 'it', 'portuguese': 'pt',
      'russian': 'ru', 'arabic': 'ar', 'dutch': 'nl', 'thai': 'th',
      'turkish': 'tr', 'vietnamese': 'vi', 'indonesian': 'id',
      'malay': 'ms', 'bengali': 'bn', 'urdu': 'ur', 'polish': 'pl',
      'ukrainian': 'uk', 'swedish': 'sv', 'norwegian': 'no',
      'danish': 'da', 'greek': 'el', 'hebrew': 'he', 'persian': 'fa',
    };
    return codes[language] ?? (language.length == 2 ? language : null);
  }

  void close() => _client.close();
}
