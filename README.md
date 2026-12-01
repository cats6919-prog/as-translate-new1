# AS TRANSLATE NEW1

A fresh Flutter Android app project for translating video speech or on-video captions into Sinhala.

## Planned first release
- Voice mode: capture speech where Android and the source app allow audio capture, then transcribe and translate to Sinhala.
- Caption mode: detect subtitle text inside the video area only, not surrounding app controls, comments, notifications, or status text.
- Pause-aware overlay behavior where the source app exposes playback state; otherwise provide a manual pause/stop control.
- Dark, simple Sinhala/English interface.

## Important Android limitations
Some video apps block audio or screen capture because of DRM or app security settings. In those cases, live capture may not work; microphone input or a user-selected video may be needed. Compatibility must be tested on the target Android device and apps. The project will not claim universal support until verified.

## Development order
1. Flutter app foundation and home screen.
2. Voice translation prototype.
3. Video-region-only caption OCR prototype.
4. Android overlay and permissions flow.
5. Saved-video subtitle editor and export in a later phase.

The original AS LIVE TRANSLATOR repository is separate and is not modified by this project.
