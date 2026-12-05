# AS TRANSLATE NEW1 — Implementation Plan

## Product goal
Build a new Android-first Flutter application that translates video speech and subtitles into Sinhala. This is a fresh implementation; do not copy source code from the older AS LIVE TRANSLATOR project.

## User-facing features

### 1. Live Voice Mode
- Capture speech from the video when Android and the source app permit playback capture.
- Use microphone capture as an explicitly selected fallback when internal playback audio is unavailable.
- Transcribe the detected language and translate the text into Sinhala.
- Show translated subtitle lines in a readable floating overlay.
- Provide Start, Pause, Resume, and Stop controls.
- Clear or freeze displayed subtitles consistently when paused/stopped.

### 2. Live Caption Mode
- Capture the screen only after the user grants Android MediaProjection permission.
- Identify the video playback rectangle and crop OCR processing to that region.
- Ignore app chrome, buttons, comments, notification shade, status bar, and unrelated text.
- Detect subtitle-like text near the video subtitle area, deduplicate repeated frames, and translate only changed lines.
- Provide manual crop adjustment if automatic video-region detection is unreliable.
- Stop capture immediately when the user stops the session or revokes permission.

### 3. Saved Video Subtitle Editor (later milestone)
- Pick a local video using Android's system picker.
- Preview and seek through the video.
- Generate a transcript from speech or extract visible subtitle text.
- Translate and allow line-by-line text/timing edits.
- Customize font, size, color, outline/background, and position.
- Export SRT and a new MP4 with burned-in subtitles; never overwrite the original video.

## Engineering constraints
- Android-first. Keep platform-specific capture code behind Flutter platform channels.
- Internal audio capture uses Android AudioPlaybackCapture where supported and permitted. Some apps, DRM-protected content, and device configurations block capture; never promise universal compatibility.
- Microphone fallback requires runtime permission and must clearly tell the user it records nearby sound.
- Screen capture requires the system MediaProjection consent flow. Do not attempt hidden or persistent capture.
- OCR must operate on the detected/cropped video region, not the full screen. If a safe crop cannot be established, ask the user to adjust it rather than translating surrounding UI.
- Translation service/provider must be isolated behind an interface so the provider can be changed without rewriting UI or capture logic.
- Handle network loss, denied permissions, empty audio, repeated OCR frames, and app lifecycle changes.
- Do not add API keys or secrets to the repository.

## Planned architecture
- lib/app/: app theme, routing, shared UI.
- lib/features/home/: home screen and mode selection.
- lib/features/live_translation/: session state, subtitle model, translation orchestration.
- lib/features/voice_mode/: voice mode screens and Dart service interfaces.
- lib/features/caption_mode/: capture controls, crop settings, OCR orchestration.
- lib/features/video_editor/: later saved-video editing workflow.
- lib/platform/: method-channel interfaces and permission state.
- lib/services/: speech recognition, translation provider, subtitle storage/export.
- android/: native Kotlin implementation for supported audio/screen capture and overlay integration.

## Milestones
1. Project foundation, app structure, theme, and error/permission states.
2. Voice transcription prototype and Sinhala translation adapter.
3. Caption capture prototype with video-region cropping and OCR filtering.
4. Overlay lifecycle and pause/resume/stop behavior.
5. Device testing across supported apps and Android versions.
6. Saved-video editor and SRT/MP4 export.

## Build-credit policy
Do not trigger an APK/release build for every small change. Complete a coherent milestone, inspect all changed files, run static checks where available, and only then perform a build. A final device test is still required; static checks cannot prove live capture compatibility.
