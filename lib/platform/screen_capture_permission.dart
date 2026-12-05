import 'package:flutter/services.dart';

import '../services/captions/video_region.dart';

class ScreenCapturePermissionResult {
  const ScreenCapturePermissionResult({
    required this.granted,
    this.androidVersion,
  });

  final bool granted;
  final int? androidVersion;
}

class ScreenCapturePermission {
  static const MethodChannel _channel =
      MethodChannel('lk.as.translatenew1/capture');
  static const EventChannel _captionEvents =
      EventChannel('lk.as.translatenew1/captions');
  static const EventChannel _audioEvents =
      EventChannel('lk.as.translatenew1/audio');
  late final Stream<Map<dynamic, dynamic>> _captionEventStream =
      _captionEvents.receiveBroadcastStream().where((event) => event is Map).cast<Map<dynamic, dynamic>>().asBroadcastStream();

  /// Shows Android's official MediaProjection consent dialog.
  Future<ScreenCapturePermissionResult> request() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'requestScreenCapturePermission',
    );
    final version = await _channel.invokeMethod<int>('getAndroidVersion');

    return ScreenCapturePermissionResult(
      granted: result?['granted'] == true,
      androidVersion: version,
    );
  }

  /// Emits OCR text recognized only inside the selected video rectangle.
  Stream<String> get captions => _captionEventStream
      .map((event) => event['text'] as String? ?? '')
      .where((text) => text.trim().isNotEmpty);

  /// Emits the automatically detected subtitle crop, if auto-detection succeeds.
  Stream<VideoRegion> get detectedRegions => _captionEventStream
      .where((event) => event['type'] == 'region')
      .map((event) => VideoRegion(
            left: (event['left'] as num).toDouble(),
            top: (event['top'] as num).toDouble(),
            width: (event['width'] as num).toDouble(),
            height: (event['height'] as num).toDouble(),
          ));

  /// Starts capture after explicit consent and a valid user-selected region.
  Future<void> start({required VideoRegion region, bool autoDetect = false}) async {
    if (!region.isValid) {
      throw ArgumentError.value(region, 'region', 'Invalid video rectangle');
    }
    await _channel.invokeMethod<bool>('startScreenCapture', {
      'left': region.left,
      'top': region.top,
      'width': region.width,
      'height': region.height,
      'autoDetect': autoDetect,
    });
  }

  /// Pauses OCR while keeping the Android capture session active.
  Future<void> pause() async {
    await _channel.invokeMethod<bool>('pauseScreenCapture');
  }

  /// Resumes OCR within the already selected video region.
  Future<void> resume() async {
    await _channel.invokeMethod<bool>('resumeScreenCapture');
  }

  Future<bool> hasOverlayPermission() async =>
      await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;

  Future<void> openOverlaySettings() async {
    await _channel.invokeMethod<bool>('openOverlaySettings');
  }

  Future<void> showSubtitleOverlay(String text) async {
    await _channel.invokeMethod<bool>('showSubtitleOverlay', text);
  }

  Future<void> hideSubtitleOverlay() async {
    await _channel.invokeMethod<bool>('hideSubtitleOverlay');
  }

  /// Emits WAV audio chunks from Android playback capture.
  Stream<Uint8List> get audioChunks => _audioEvents
      .receiveBroadcastStream()
      .where((event) => event is Uint8List)
      .cast<Uint8List>();

  Future<void> startAudioCapture() async {
    await _channel.invokeMethod<bool>('startAudioCapture');
  }

  Future<void> stopAudioCapture() async {
    await _channel.invokeMethod<bool>('stopAudioCapture');
  }

  /// Stops the active screen capture session.
  Future<void> stop() async {
    await _channel.invokeMethod<bool>('stopScreenCapture');
  }
}
