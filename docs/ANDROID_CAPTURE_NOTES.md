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
- Flutter now provides a guide preview and percentage sliders for left/top/width/height. This is a manual region guide, not a live screenshot or automatic video-boundary detector; the user must match it to the video on their device.
- The native OCR EventChannel is now subscribed to by the Caption Mode screen and recognized text is shown in a recent-detections list. It is not yet connected to the Sinhala translation pipeline, and no translated subtitle overlay is implemented.
- OCR quality and subtitle-only filtering have not yet been validated across YouTube, Facebook, TikTok, or other apps. The selected rectangle may still include video imagery other than subtitles; crop selection must be precise.
- No voice capture or internal playback audio capture is implemented.
- The app has not been built or tested on a physical Android device. Gradle/ML Kit integration and Android API-level behavior remain unverified.

## Next implementation
1. Improve the manual crop selector with a true captured-frame preview or draggable crop handles; current preview is only a guide.
2. Connect the native caption EventChannel to a concrete Sinhala translation provider and deduplicate translated lines.
3. Add translated subtitle overlay controls, pause/resume, and robust lifecycle/error handling.
4. Test against video frames containing app controls, comments, notifications, subtitles at different positions, rotation, and changing aspect ratios.
5. Run Flutter analysis and unit tests, then one coherent Android build and physical-device test.

## Platform and privacy limits
- Capture starts only after Android's explicit user consent.
- A visible ongoing notification identifies active capture.
- Some apps, secure windows, DRM-protected content, or source-app policy may block capture.
- The app does not silently fall back to full-screen OCR.
- OCR runs on-device; captured frames are not saved by this implementation.
- Internal playback audio capture is separate and depends on source-app audio policy and Android version. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.
