# Android Capture and Caption OCR Notes

## Implemented foundations
- Flutter requests Android's official MediaProjection consent dialog.
- The consent result remains native; Android Intent objects are never sent through Flutter's StandardMessageCodec.
- A non-exported Android foreground service owns the MediaProjection session and shows an ongoing notification.
- Projection revocation, explicit stop, and service destruction trigger cleanup.
- Caption Mode now has manual percentage controls for the selected video rectangle (left, top, width, height).
- Flutter validates the normalized rectangle and passes it to Android before capture starts.
- Android converts each captured frame to a bitmap, crops it to the selected rectangle, and passes only that crop to on-device ML Kit text recognition.
- The service does not run OCR on the full screen and does not persist raw frames.
- Recognized text is sent to Flutter through an EventChannel; the setup screen subscribes and displays the latest OCR text.
- Caption Mode can pause and resume OCR processing while retaining the user-approved screen-capture session; stop ends the session.
- Dart provides a region model, duplicate suppression, an OCR interface, and a bounded OCR-to-Sinhala-translation pipeline contract.
- Unit tests cover normalized crop validation, deduplication, and Dart pipeline orchestration.

## Not yet implemented or verified
- The region selector currently uses manual percentage sliders; it does not show a live screenshot preview or draggable crop handles.
- The native OCR stream is displayed as source text only. It is not yet wired into the Sinhala translation pipeline and no translated subtitle overlay is implemented.
- Pause/resume controls are implemented for OCR processing; while paused, MediaProjection remains active and frames are discarded without OCR.
- OCR quality and subtitle-only filtering have not yet been validated across YouTube, Facebook, TikTok, or other apps. The selected rectangle may still include video imagery other than subtitles; crop selection must be precise.
- The current Android ML Kit recognizer uses its Latin script model; other scripts need additional OCR support.
- No voice capture or internal playback audio capture is implemented.
- The app has not been built or tested on a physical Android device. Gradle/ML Kit integration and Android API-level behavior remain unverified.

## Next implementation
1. Add a live preview-based crop selector and draggable adjustment handles.
2. Connect the native caption EventChannel to duplicate suppression and a real Sinhala translation provider.
3. Add translated subtitle overlay controls and robust error/retry states.
4. Add OCR support for the source scripts the user needs.
5. Test against video frames containing app controls, comments, notifications, subtitles at different positions, rotation, and changing aspect ratios.
6. Run Flutter analysis and unit tests, then one coherent Android build and physical-device test.

## Platform and privacy limits
- Capture starts only after Android's explicit user consent.
- A visible ongoing notification identifies active capture.
- The app does not silently fall back to full-screen OCR.
- Some apps, secure windows, DRM-protected content, or source-app policy may block capture.
- OCR runs on-device; captured frames are not saved by this implementation.
- Internal playback audio capture is separate and depends on source-app audio policy and Android version. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.
