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
- Caption Mode passes recognized text through duplicate suppression and a Google Cloud Translation Basic (v2) adapter targeting Sinhala (`si`).
- A Translation Settings screen stores the Google Cloud API key using encrypted platform storage; the key is not committed to the repository.
- Translated Sinhala text is displayed in the in-app Caption Mode preview.
- Optional floating subtitle overlay uses a dedicated Android WindowManager service after the user grants Display over other apps permission.
- The overlay service shows an ongoing foreground notification while floating subtitles are active and removes the window when the user disables the overlay or stops capture.
- Caption Mode can pause and resume OCR processing while retaining the user-approved screen-capture session; stop ends the session.
- Dart provides a region model, duplicate suppression, an OCR interface, and a bounded OCR-to-Sinhala-translation pipeline contract.
- Unit tests cover normalized crop validation, deduplication, and Dart pipeline orchestration.

## Not yet implemented or verified
- The region selector currently uses manual percentage sliders; it does not show a live screenshot preview or draggable crop handles.
- Sinhala translation requires the user to configure a Google Cloud project, enable Cloud Translation API, and save an API key. No API key is included in the repository. The translation provider has not been tested with a real account.
- The floating overlay is a fixed, bottom-centred text panel; drag positioning, font controls, background opacity controls, and overlay close action are not yet implemented.
- Android 14+ special-use foreground service declarations and runtime behavior need device testing; Play Store distribution may require a qualifying special-use declaration.
- Pause/resume controls are implemented for OCR processing; while paused, MediaProjection remains active and frames are discarded without OCR.
- OCR quality and subtitle-only filtering have not yet been validated across YouTube, Facebook, TikTok, or other apps. The selected rectangle may still include video imagery other than subtitles; crop selection must be precise.
- The current Android ML Kit recognizer uses its Latin script model; other scripts need additional OCR support.
- No voice capture or internal playback audio capture is implemented.
- The app has not been built or tested on a physical Android device. Gradle/ML Kit integration and Android API-level behavior remain unverified.

## Next implementation
1. Add a live preview-based crop selector and draggable adjustment handles.
2. Add draggable overlay positioning, font/size/color controls, and robust error/retry states.
3. Add OCR support for the source scripts the user needs; current ML Kit OCR uses Latin only.
4. Test translation with a restricted API key and quota limits, then test OCR/translation latency on device.
5. Test against video frames containing app controls, comments, notifications, subtitles at different positions, rotation, and changing aspect ratios.
6. Run Flutter analysis and unit tests, then one coherent Android build and physical-device test.

## Platform and privacy limits
- Capture starts only after Android's explicit user consent.
- A visible ongoing notification identifies active capture.
- The app does not silently fall back to full-screen OCR.
- Some apps, secure windows, DRM-protected content, or source-app policy may block capture.
- OCR runs on-device; captured frames are not saved by this implementation.
- Google Cloud Translation is an online, usage-based service; billing and quota limits must be configured by the user. A client-side API key can be extracted from a modified app, so restrict it to the API and app identity where possible; production distribution should move calls behind a secured backend.
- Internal playback audio capture is separate and depends on source-app audio policy and Android version. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.
