# Android Capture Implementation Notes

## Implemented in this milestone
- Flutter requests Android's official MediaProjection consent dialog.
- The consent result is kept in native memory; Android Intent objects are never sent through Flutter's StandardMessageCodec.
- Caption Mode exposes explicit allow, start, and stop controls.
- A non-exported Android foreground service owns the MediaProjection session.
- The service creates a VirtualDisplay and ImageReader only after user consent.
- A visible ongoing notification identifies the active capture session.
- Projection revocation, explicit stop, and service destruction trigger cleanup.
- Frames are drained and immediately closed. They are not saved, shown, or analyzed.

## Important current limitations
- This is capture-service plumbing, not subtitle translation.
- OCR is not implemented.
- Video-area selection/cropping is not implemented. The app must not OCR the full screen as a fallback.
- No overlay is implemented.
- Voice capture and internal playback audio capture are not implemented.
- The app has not yet been built or tested on a physical Android device.

## Next implementation
1. Add a user-controlled normalized video rectangle and on-screen adjustment UI.
2. Crop each captured frame to that rectangle before any image recognition.
3. Add OCR only for the selected video region, subtitle-position filtering, and deduplication.
4. Add tests for permission denial, revocation, app backgrounding, rotation, and repeated start/stop.
5. Add the subtitle translation pipeline and overlay only after the OCR path is validated.

## Audio capture
Internal playback capture is a separate Android feature and requires compatible source-app audio usage attributes, user consent, and Android version support. DRM or source-app policy may prevent capture. Microphone capture must be an explicit fallback with a clear recording indicator and runtime permission.
