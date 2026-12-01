# Android Capture and Caption Pipeline Notes

## Implemented foundations
- Flutter requests Android's official MediaProjection consent dialog.
- The consent result is kept in native memory; Android Intent objects are never sent through Flutter's StandardMessageCodec.
- Caption Mode exposes explicit allow, start, and stop controls.
- A non-exported Android foreground service owns the MediaProjection session.
- The service creates a VirtualDisplay and ImageReader only after user consent.
- A visible ongoing notification identifies the active capture session.
- Projection revocation, explicit stop, and service destruction trigger cleanup.
- Captured frames are drained and immediately closed by the Android service. They are not saved.
- Dart has a normalized, user-selected video-region model with pixel-bound conversion.
- Dart has a caption deduplicator and a bounded OCR-to-Sinhala-translation pipeline contract.
- Unit tests cover region validation, duplicate suppression, and the Dart pipeline's orchestration.

## Not yet implemented or verified
- The Android service currently does not deliver frame bytes to Flutter or an OCR engine.
- The OCR interface is a contract only; there is no concrete OCR adapter yet.
- The video-region model is not yet connected to a crop-selection UI or native frame cropping.
- No subtitle overlay is implemented.
- Voice capture and internal playback audio capture are not implemented.
- The project has not yet been built or tested on a physical Android device.

## Required next implementation
1. Add a visible crop-selection UI over a captured preview and persist the normalized rectangle for the session.
2. Send bounded frame data from the Android service to the processing layer, with backpressure and lifecycle cancellation.
3. Crop frames to the selected rectangle before OCR. Never run OCR over the full screen.
4. Add a concrete OCR adapter and filter likely subtitle lines by position/size; test against app UI, comments, buttons, and notifications.
5. Add translation-provider configuration, error handling, rate limits, and caching.
6. Add the translated subtitle overlay with user controls and pause/resume/stop.
7. Test permission denial, revocation, app backgrounding, rotation, repeated start/stop, and low-memory conditions.
8. Run Flutter analysis and tests, then one coherent Android build and physical-device test.

## Audio capture
Internal playback capture is a separate Android feature and requires compatible source-app audio usage attributes, user consent, and Android version support. DRM or source-app policy may prevent capture. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.

## Privacy and safety
- Capture must begin only after Android's explicit user consent.
- Show an ongoing notification while capture is active.
- Do not save captured frames by default.
- Do not process notifications, comments, app controls, or other screen UI as subtitle text.
- Never silently fall back to whole-screen OCR when crop selection is missing or invalid.
