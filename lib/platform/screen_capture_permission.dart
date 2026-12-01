import 'package:flutter/services.dart';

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

  /// Starts the visible Android foreground capture service after consent.
  /// This milestone drains frames only; it does not run OCR or save images.
  Future<void> start() async {
    await _channel.invokeMethod<bool>('startScreenCapture');
  }

  /// Stops the active capture session.
  Future<void> stop() async {
    await _channel.invokeMethod<bool>('stopScreenCapture');
  }
}
