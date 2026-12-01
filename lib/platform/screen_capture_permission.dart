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
  ///
  /// This only requests permission. It does not start recording or OCR.
  /// Actual capture must be implemented in a foreground service and stopped
  /// when the user ends the translation session.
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
}
