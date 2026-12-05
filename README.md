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

## Sinhala translation setup (Caption Mode)
Caption Mode can send recognized subtitle text to Google Cloud Translation Basic (v2), with Sinhala target code `si`. The translation API supports Sinhala, but it is an online, usage-based service; the on-device ML Kit Translation API does not list Sinhala as a supported target.

1. Create a Google Cloud project.
2. Enable the Cloud Translation API and configure billing.
3. Create an API key for testing.
4. Restrict the key to the Cloud Translation API and, where possible, to this Android app identity (`lk.as.translatenew1` plus the signing-certificate SHA-1).
5. In AS TRANSLATE NEW1, open Translation Settings and save the key on the device.
6. Set quotas and billing alerts before using live video captions.

**Security note:** Encrypted local storage prevents casual disclosure, but an API key embedded in a mobile app can still be extracted. This direct-key integration is for controlled personal testing only. A public release should send requests through a secured backend using server-side credentials. Never commit or send the API key to GitHub or chat.

See [Google Cloud Translation language support](https://docs.cloud.google.com/translate/docs/languages) and [Google Cloud Translation setup](https://cloud.google.com/translate/docs/setup).

## Floating Sinhala subtitle overlay
- Caption Mode can optionally show translated Sinhala text in a small bottom-centred floating panel above other apps.
- The user must explicitly grant Android's **Display over other apps** permission from the overlay section in Caption Mode.
- An ongoing Android notification is shown while the floating overlay is active. Turning the switch off or stopping capture removes it.
- The current overlay is fixed-position and has no drag/appearance controls yet. Android version and device behavior still require testing.
