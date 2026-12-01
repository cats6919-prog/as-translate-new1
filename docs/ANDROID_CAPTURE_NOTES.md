# Android Capture and Caption OCR Notes

## Implemented foundations
- Flutter requests Android's official MediaProjection consent dialog.
- The consent result remains native; Android Intent objects are never sent through Flutter's StandardMessageCodec.
- A non-exported Android foreground service owns the MediaProjection session and shows an ongoing notification.
- Projection revocation, explicit stop, and service destruction trigger cleanup.
- Flutter must provide a valid normalized video rectangle before capture can start.
- Android converts each captured frame to a bitmap, crops it to the selected rectangle, and passes only that crop to on-device ML Kit text recognition.
- The service does not run OCR on the full screen and does not persist raw frames.
- Recognized text is sent to Flutter through an EventChannel.
- Dart provides a region model, duplicate suppression, an OCR interface, and a bounded OCR-to-Sinhala-translation pipeline contract.
- Unit tests cover normalized crop validation, deduplication, and Dart pipeline orchestration.

## Not yet implemented or verified
- There is not yet a visual crop-selection/adjustment screen. A valid region must currently be supplied by the Flutter caller.
- The native OCR stream is not yet wired into the translation pipeline and no translated subtitle overlay is implemented.
- OCR quality and subtitle-only filtering have not yet been validated across YouTube, Facebook, TikTok, or other apps. The selected rectangle may still include video imagery other than subtitles; crop selection must be precise.
- No voice capture or internal playback audio capture is implemented.
- The app has not been built or tested on a physical Android device. Gradle/ML Kit integration and Android API-level behavior remain unverified.

## Next implementation
1. Build an on-screen crop selector with a preview and manual adjustment handles; do not start OCR without a valid selected region.
2. Connect the native caption EventChannel to the Dart deduplicator and Sinhala translation pipeline.
3. Add translated subtitle overlay controls, pause/resume/stop, and error/retry states.
4. Test against video frames containing app controls, comments, notifications, subtitles at different positions, rotation, and changing aspect ratios.
5. Run Flutter analysis and unit tests, then one coherent Android build and physical-device test.

## Platform and privacy limits
- Capture starts only after Android's explicit user consent.
- A visible ongoing notification identifies active capture.
- Some apps, secure windows, DRM-protected content, or source-app policy may block capture.
- The app does not silently fall back to full-screen OCR.
- OCR runs on-device; captured frames are not saved by this implementation.
- Internal playback audio capture is separate and depends on source-app audio policy and Android version. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.
