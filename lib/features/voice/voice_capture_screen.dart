import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../platform/screen_capture_permission.dart';
import '../../services/speech/groq_whisper_service.dart';
import '../../services/speech/offline_whisper_service.dart';
import '../../services/translation/mymemory_translation_service.dart';

class VoiceCaptureScreen extends StatefulWidget {
  const VoiceCaptureScreen({super.key});

  @override
  State<VoiceCaptureScreen> createState() => _VoiceCaptureScreenState();
}

class _VoiceCaptureScreenState extends State<VoiceCaptureScreen> {
  final ScreenCapturePermission _capture = ScreenCapturePermission();
  final GroqWhisperService _whisper = GroqWhisperService();
  final OfflineWhisperService _offline = OfflineWhisperService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  bool _offlineMode = false;
  final MyMemoryTranslationService _translator = MyMemoryTranslationService();
  StreamSubscription<Uint8List>? _audioSubscription;
  final Queue<Uint8List> _pendingAudio = Queue<Uint8List>();
  bool _processingAudio = false;
  bool _running = false;
  bool _busy = false;
  bool _overlayGranted = false;
  bool _overlayEnabled = false;
  String _status = 'Allow audio and screen capture permissions to begin.';
  String _transcript = 'Recognized speech will appear here.';
  String _translation = 'Sinhala translation will appear here.';
  int _chunkNumber = 0;

  @override
  void initState() {
    super.initState();
    _refreshOverlayPermission();
  }

  Future<void> _refreshOverlayPermission() async {
    try {
      final value = await _capture.hasOverlayPermission();
      if (mounted) setState(() => _overlayGranted = value);
    } catch (_) {}
  }

  Future<void> _start() async {
    if (_running || _busy) return;
    setState(() { _busy = true; _status = 'Checking Android audio permission…'; });
    try {
      _offlineMode = (await _storage.read(key: 'speech_mode')) == 'offline';
      if (_offlineMode) {
        setState(() => _status = 'Loading offline English speech model…');
        await _offline.loadModel();
      }
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        throw Exception('Allow microphone/audio permission in Android settings.');
      }
      setState(() => _status = 'Requesting Android playback capture permission…');
      final consent = await _capture.request();
      if (!consent.granted) throw Exception('Screen/audio capture permission was not granted.');
      if ((consent.androidVersion ?? 0) < 29) {
        throw Exception('Internal playback audio capture requires Android 10 or later.');
      }

      await _audioSubscription?.cancel();
      _audioSubscription = _capture.audioChunks.listen(
        (chunk) => _enqueueAudioChunk(chunk),
        onError: (Object error) {
          if (mounted) setState(() => _status = 'Audio stream error: $error');
        },
      );
      await _capture.startAudioCapture();
      if (!mounted) return;
      setState(() {
        _running = true;
        _status = 'Listening to permitted video audio. Keep the video playing.';
        _transcript = 'Waiting for speech…';
      });
    } catch (error) {
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      if (mounted) setState(() => _status = 'Could not start: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _enqueueAudioChunk(Uint8List chunk) {
    if (!mounted || !_running && _audioSubscription == null) return;
    // Keep the newest few segments if the network/model is slower than playback.
    if (_pendingAudio.length >= 3) _pendingAudio.removeFirst();
    _pendingAudio.addLast(chunk);
    unawaited(_drainAudioQueue());
  }

  Future<void> _drainAudioQueue() async {
    if (_processingAudio) return;
    _processingAudio = true;
    try {
      while (mounted && _pendingAudio.isNotEmpty) {
        final chunk = _pendingAudio.removeFirst();
        await _processChunk(chunk);
      }
    } finally {
      _processingAudio = false;
      if (mounted && _pendingAudio.isNotEmpty) unawaited(_drainAudioQueue());
    }
  }

  Future<void> _processChunk(Uint8List chunk) async {
    if (!mounted) return;
    final current = ++_chunkNumber;
    setState(() => _status = 'Transcribing audio segment $current…');
    try {
      final String text;
      final String? sourceLanguage;
      if (_offlineMode) {
        text = await _offline.transcribeWav(chunk);
        sourceLanguage = 'en';
      } else {
        final result = await _whisper.transcribe(
          audioBytes: chunk,
          fileName: 'video-audio-$current.wav',
        );
        text = result.text;
        sourceLanguage = result.language;
      }
      if (!mounted || text.trim().isEmpty) return;
      setState(() {
        _transcript = text;
        _status = 'Translating segment $current into Sinhala…';
      });
      final translated = await _translator.translateToSinhala(
        text: text,
        sourceLanguage: sourceLanguage,
      );
      if (!mounted) return;
      setState(() {
        _translation = translated;
        _status = 'Live translation active.';
      });
      if (_overlayEnabled && _overlayGranted) {
        await _capture.showSubtitleOverlay(translated);
      }
    } catch (error) {
      if (mounted) setState(() => _status = 'Transcription/translation error: $error');
    }
  }

  Future<void> _stop() async {
    setState(() { _busy = true; _status = 'Stopping audio capture…'; });
    try {
      await _capture.stopAudioCapture();
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      _pendingAudio.clear();
      if (_overlayEnabled) await _capture.hideSubtitleOverlay();
      if (mounted) setState(() {
        _running = false;
        _overlayEnabled = false;
        _status = 'Audio capture stopped.';
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'Stop error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleOverlay(bool enabled) async {
    if (enabled && !_overlayGranted) {
      await _capture.openOverlaySettings();
      setState(() => _status = 'Allow Display over other apps, then return here.');
      return;
    }
    setState(() => _overlayEnabled = enabled);
    if (!enabled) await _capture.hideSubtitleOverlay();
    if (enabled && _translation.isNotEmpty) {
      await _capture.showSubtitleOverlay(_translation);
    }
  }

  @override
  void dispose() {
    _audioSubscription?.cancel();
    if (_running) _capture.stopAudioCapture();
    if (_overlayEnabled) _capture.hideSubtitleOverlay();
    _whisper.close();
    _offline.dispose();
    _translator.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Voice Translator')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.graphic_eq, color: Color(0xFF19C37D)),
                  SizedBox(width: 8),
                  Text('Online / Offline Speech Recognition',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 8),
                const Text(
                  'Audio-only mode: speech is recognized from video sound even when the video has no captions. Open the video in Chrome, start playback, then return here and tap Start. Online uses Groq Whisper; Offline uses the downloaded English-only model. Sinhala translation still needs internet. Android and the source app must allow playback capture.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Recognized speech',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SelectableText(_transcript),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFF183B30),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Sinhala translation',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF19C37D))),
                const SizedBox(height: 10),
                SelectableText(_translation,
                    style: const TextStyle(fontSize: 20, height: 1.5)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: _overlayEnabled,
            onChanged: _running ? _toggleOverlay : null,
            title: const Text('Show floating subtitles'),
            subtitle: Text(_overlayGranted
                ? 'Display Sinhala translation above other apps.'
                : 'Requires Android Display over other apps permission.'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : (_running ? _stop : _start),
            icon: Icon(_running ? Icons.stop : Icons.play_arrow),
            label: Text(_busy ? 'Please wait…' : (_running ? 'Stop translation' : 'Start live translation')),
          ),
          const SizedBox(height: 12),
          Text(_status,
              style: const TextStyle(color: Colors.white60, height: 1.4)),
          const SizedBox(height: 16),
          const Text(
            'Chrome support: Chrome video sound can be captured when Android permits playback capture; keep the video playing. Limitations: Android 10+ is required. DRM/protected streams, muted tabs, Bluetooth/device routing, or apps that block capture may provide silence. Translation is processed in short audio segments, so a small delay is normal. Online mode needs internet and a Groq API key; Offline mode recognizes English only and Sinhala translation still needs internet.',
            style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}
