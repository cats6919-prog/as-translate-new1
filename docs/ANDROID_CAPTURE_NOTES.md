# Android Capture Implementation Notes

## Current code in this milestone
- A Flutter method-channel wrapper asks Android for the official MediaProjection consent dialog.
- The Kotlin activity returns whether the user granted or denied consent.
- Consent is not stored persistently.
- This is permission plumbing only; it does not yet capture frames, perform OCR, or display an overlay.

## Required next implementation
1. Move MediaProjection ownership into a foreground service with a visible notification.
2. Respect Android's current MediaProjection lifecycle rules and stop projection on session end, service shutdown, or revocation.
3. Capture frames only after the user has granted consent.
4. Let the user select/adjust a normalized video rectangle and crop frames to that rectangle before OCR.
5. Never OCR the entire screen as a fallback when the video rectangle is unknown.
6. Add OCR deduplication and subtitle-position filtering.
7. Add tests for permission denial, revocation, app backgrounding, rotation, and repeated start/stop.

## Audio capture
Internal playback capture is a separate Android feature and requires compatible source-app audio usage attributes, user consent, and Android version support. DRM or source-app policy may prevent capture. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.
