import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/voice/voice_capture_screen.dart';
import 'features/editor/video_subtitle_editor_screen.dart';
import 'features/settings/offline_model_screen.dart';

import 'platform/screen_capture_permission.dart';
import 'services/captions/video_region.dart';
import 'services/captions/caption_deduplicator.dart';
import 'services/translation/mymemory_translation_service.dart';
import 'features/settings/translation_settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AsTranslateNew1App());
}

class AsTranslateNew1App extends StatelessWidget {
  const AsTranslateNew1App({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0B1110);
    const surface = Color(0xFF14201D);
    const accent = Color(0xFF19C37D);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AS LIVE TRANSLATOR',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          secondary: Color(0xFFFFC857),
          surface: surface,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: Colors.white,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AS LIVE TRANSLATOR',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Video subtitles to Sinhala',
                style: TextStyle(fontSize: 11, color: Colors.white60)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Translation settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TranslationSettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: 'About',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'AS LIVE TRANSLATOR',
              applicationVersion: 'Development build',
              children: const [
                Text('Live Sinhala voice and video-caption translation is being built in stages.'),
              ],
            ),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xFF183B30), Color(0xFF10231E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0xFF285442)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.translate_rounded,
                      color: Color(0xFF19C37D), size: 34),
                  SizedBox(height: 18),
                  Text('Understand every video',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    'Read subtitles from a selected video area and prepare Sinhala translation.',
                    style: TextStyle(color: Colors.white70, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text('CHOOSE TRANSLATION MODE',
                style: TextStyle(
                  color: Color(0xFF9BAAA4),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                )),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.graphic_eq_rounded,
              title: 'Voice Mode',
              subtitle: 'Listen to video speech and translate it into Sinhala.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VoiceCaptureScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.offline_bolt_outlined,
              title: 'Offline English Model',
              subtitle: 'Download the on-device speech recognition model.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OfflineModelScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.subtitles_rounded,
              title: 'Caption Mode',
              subtitle: 'Select the subtitle area and read text with on-device OCR.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CaptureSetupScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.video_library_outlined,
              title: 'Video Subtitle Editor',
              subtitle: 'Edit and export Sinhala subtitles for saved videos.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VideoSubtitleEditorScreen()),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Some apps may block screen capture. Caption Mode can translate recognized video subtitles and optionally show them in a floating panel after Android overlay permission is granted.',
              style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

}

class CaptureSetupScreen extends StatefulWidget {
  const CaptureSetupScreen({super.key});
  @override
  State<CaptureSetupScreen> createState() => _CaptureSetupScreenState();
}

class _CaptureSetupScreenState extends State<CaptureSetupScreen> with WidgetsBindingObserver {
  final ScreenCapturePermission _capture = ScreenCapturePermission();
  StreamSubscription<String>? _captionSubscription;
  StreamSubscription<VideoRegion>? _detectedRegionSubscription;
  final MyMemoryTranslationService _translator = MyMemoryTranslationService();
  final CaptionDeduplicator _deduplicator = CaptionDeduplicator();
  bool _translationBusy = false;
  bool _overlayPermissionGranted = false;
  bool _overlayEnabled = false;
  final Queue<String> _pendingCaptions = Queue<String>();
  bool _isDisposed = false;
  String _latestTranslation = 'Sinhala translation will appear here.';
  bool _permissionGranted = false, _captureStarted = false, _busy = false, _paused = false;
  String _status = 'Select the video frame area, then allow screen capture.';
  String _latestCaption = 'Recognized captions will appear here.';
  double _left = 0.15, _top = 0.22, _width = 0.70, _height = 0.12;
  bool _autoSelectRegion = true;
  bool _regionWasAutoDetected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshOverlayPermission());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshOverlayPermission());
  }

  Future<void> _refreshOverlayPermission() async {
    try {
      final granted = await _capture.hasOverlayPermission();
      if (mounted) setState(() => _overlayPermissionGranted = granted);
    } catch (_) {
      // Overlay permission is optional; keep the in-app translation available.
    }
  }

  Future<void> _requestOverlayPermission() async {
    try {
      await _capture.openOverlaySettings();
      if (mounted) setState(() => _status = 'Allow Display over other apps, then return here.');
    } catch (e) {
      if (mounted) setState(() => _status = 'Could not open overlay settings: $e');
    }
  }

  Future<void> _setOverlayEnabled(bool enabled) async {
    if (enabled && !_overlayPermissionGranted) {
      setState(() => _status = 'Please grant Display over other apps permission first.');
      return;
    }
    setState(() => _overlayEnabled = enabled);
    if (!enabled) {
      try { await _capture.hideSubtitleOverlay(); } catch (_) {}
      return;
    }
    final text = _latestTranslation;
    if (text.trim().isNotEmpty && text != 'Sinhala translation will appear here.' && text != 'Translating…') {
      try { await _capture.showSubtitleOverlay(text); }
      catch (e) { if (mounted) setState(() => _status = 'Overlay error: $e'); }
    }
  }

  Future<void> _showLatestTranslationInOverlay(String text) async {
    if (!_overlayEnabled || !_overlayPermissionGranted || text.trim().isEmpty) return;
    try { await _capture.showSubtitleOverlay(text); }
    catch (e) { if (mounted) setState(() => _status = 'Overlay error: $e'); }
  }

  VideoRegion get _region => VideoRegion(
    left: _left, top: _top, width: _width, height: _height);

  Future<void> _requestPermission() async {
    setState(() { _busy = true; _status = 'Waiting for Android permission…'; });
    try {
      final permission = await _capture.request();
      if (!mounted) return;
      setState(() {
        _permissionGranted = permission.granted;
        _status = permission.granted
            ? 'Permission granted. Start capture when ready.'
            : 'Permission was not granted.';
      });
    } on PlatformException catch (e) {
      if (mounted) setState(() => _status = 'Permission error: ${e.message ?? e.code}');
    } catch (e) {
      if (mounted) setState(() => _status = 'Unable to request permission: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _handleCaption(String caption) {
    if (!mounted || !_deduplicator.shouldEmit(caption, DateTime.now())) return;
    setState(() {
      _latestCaption = caption;
      _latestTranslation = 'Translating…';
    });
    // Keep a small bounded queue so a slow network does not create an
    // unbounded backlog of old subtitle lines.
    if (_pendingCaptions.length >= 5) _pendingCaptions.removeFirst();
    _pendingCaptions.addLast(caption);
    unawaited(_drainTranslationQueue());
  }

  Future<void> _drainTranslationQueue() async {
    if (_translationBusy || _isDisposed || _pendingCaptions.isEmpty) return;
    _translationBusy = true;
    if (mounted) setState(() {});
    try {
      while (_pendingCaptions.isNotEmpty && !_isDisposed) {
        final caption = _pendingCaptions.removeFirst();
        try {
          final translated = await _translator.translateToSinhala(text: caption);
          if (mounted && !_isDisposed) {
            setState(() => _latestTranslation = translated);
            await _showLatestTranslationInOverlay(translated);
          }
        } catch (e) {
          if (mounted && !_isDisposed) {
            setState(() => _status = 'Translation error: $e');
          }
        }
      }
    } finally {
      _translationBusy = false;
      if (mounted && !_isDisposed) setState(() {});
    }
  }

  Future<void> _startCapture() async {
    if (!_region.isValid) {
      setState(() => _status = 'Please select a valid video area.');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Starting capture and subtitle recognition…';
      _latestCaption = 'Waiting for text in the selected area…';
    });
    try {
      await _captionSubscription?.cancel();
      await _detectedRegionSubscription?.cancel();
      _deduplicator.reset();
      _captionSubscription = _capture.captions.listen((caption) {
        _handleCaption(caption);
      }, onError: (Object error) {
        if (mounted) setState(() => _status = 'Caption stream error: $error');
      });
      _detectedRegionSubscription = _capture.detectedRegions.listen((detected) {
        if (!mounted || !_autoSelectRegion) return;
        setState(() {
          _left = detected.left;
          _top = detected.top;
          _width = detected.width;
          _height = detected.height;
          _regionWasAutoDetected = true;
          _status = 'Subtitle area found automatically. You can fine-tune it below.';
        });
      });
      _regionWasAutoDetected = false;
      await _capture.start(region: _region, autoDetect: _autoSelectRegion);
      if (!mounted) return;
      setState(() {
        _captureStarted = true;
        _permissionGranted = false;
        _status = _autoSelectRegion
            ? 'Searching the lower video area for subtitles…'
            : 'Capture is active. OCR reads only the selected rectangle.';
      });
    } on PlatformException catch (e) {
      await _captionSubscription?.cancel();
      _captionSubscription = null;
      if (mounted) setState(() => _status = 'Could not start: ${e.message ?? e.code}');
    } catch (e) {
      await _captionSubscription?.cancel();
      _captionSubscription = null;
      if (mounted) setState(() => _status = 'Could not start capture: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pauseCapture() async {
    setState(() { _busy = true; _status = 'Pausing subtitle recognition…'; });
    try {
      await _capture.pause();
      if (!mounted) return;
      setState(() { _paused = true; _status = 'Paused. Screen capture remains active; OCR is stopped.'; });
    } catch (e) {
      if (mounted) setState(() => _status = 'Could not pause: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resumeCapture() async {
    setState(() { _busy = true; _status = 'Resuming subtitle recognition…'; });
    try {
      await _capture.resume();
      if (!mounted) return;
      setState(() { _paused = false; _status = 'Capture is active. OCR reads only the selected rectangle.'; });
    } catch (e) {
      if (mounted) setState(() => _status = 'Could not resume: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopCapture() async {
    setState(() { _busy = true; _status = 'Stopping capture…'; });
    try {
      await _capture.stop();
      await _capture.hideSubtitleOverlay();
      await _captionSubscription?.cancel();
      _captionSubscription = null;
      if (!mounted) return;
      setState(() {
        _captureStarted = false;
        _permissionGranted = false;
        _paused = false;
        _overlayEnabled = false;
        _status = 'Capture stopped.';
      });
    } on PlatformException catch (e) {
      if (mounted) setState(() => _status = 'Could not stop: ${e.message ?? e.code}');
    } catch (e) {
      if (mounted) setState(() => _status = 'Could not stop capture: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _regionSlider({
    required String label, required double value, required double max,
    required ValueChanged<double> onChanged,
  }) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Expanded(child: Text(label)),
      Text('${(value * 100).round()}%',
          style: const TextStyle(color: Color(0xFFFFC857))),
    ]),
    Slider(value: value.clamp(0, max).toDouble(), min: 0, max: max,
      onChanged: _captureStarted || _busy ? null : onChanged),
  ]);

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _pendingCaptions.clear();
    if (_captionSubscription != null) unawaited(_captionSubscription!.cancel());
    if (_detectedRegionSubscription != null) unawaited(_detectedRegionSubscription!.cancel());
    if (_captureStarted) unawaited(_capture.stop().catchError((_) {}));
    unawaited(_capture.hideSubtitleOverlay().catchError((_) {}));
    _translator.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = 1.0 - _left;
    final maxHeight = 1.0 - _top;
    return Scaffold(
      appBar: AppBar(title: const Text('Caption Mode setup')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.subtitles_rounded, size: 48, color: Color(0xFF19C37D)),
        const SizedBox(height: 16),
        const Text('Select the video frame area',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'Adjust these percentage controls to cover only the visible video picture, excluding titles, comments and page text around it. Auto Select then searches only the lower part of this video area for subtitles. Coordinates are relative to the full captured screen.',
          style: TextStyle(color: Colors.white70, height: 1.5)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF14201D),
            borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('VIDEO FRAME AREA', style: TextStyle(
              color: Color(0xFFFFC857), fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _autoSelectRegion,
              onChanged: _captureStarted || _busy ? null : (value) => setState(() {
                _autoSelectRegion = value;
                _regionWasAutoDetected = false;
                _status = value
                    ? 'Automatic subtitle-area detection is enabled.'
                    : 'Manual subtitle-area selection is enabled.';
              }),
              title: const Text('Auto Select subtitle area'),
              subtitle: Text(_regionWasAutoDetected
                  ? 'Subtitle area found inside the selected video frame.'
                  : 'Searches for subtitles only inside the selected video frame.'),
            ),
            _regionSlider(label: 'Left edge', value: _left, max: 0.95,
              onChanged: (v) => setState(() {
                _left = v; _width = _width.clamp(0.05, 1 - v).toDouble();
              })),
            _regionSlider(label: 'Top edge', value: _top, max: 0.95,
              onChanged: (v) => setState(() {
                _top = v; _height = _height.clamp(0.05, 1 - v).toDouble();
              })),
            _regionSlider(label: 'Region width', value: _width, max: maxWidth,
              onChanged: (v) => setState(() => _width = v)),
            _regionSlider(label: 'Region height', value: _height, max: maxHeight,
              onChanged: (v) => setState(() => _height = v)),
            Text('Selected: left ${(100 * _left).round()}%, top ${(100 * _top).round()}%, width ${(100 * _width).round()}%, height ${(100 * _height).round()}%',
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF14201D),
            borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(_captureStarted ? Icons.sensors : Icons.info_outline,
                color: const Color(0xFFFFC857)),
              const SizedBox(width: 10), Expanded(child: Text(_status)),
            ]),
            const Divider(height: 24),
            const Text('OCR TEXT PREVIEW', style: TextStyle(
              color: Color(0xFFFFC857), fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 8),
            SelectableText(_latestCaption,
              style: const TextStyle(fontSize: 16, height: 1.4)),
            const Divider(height: 24),
            const Text('SINHALA TRANSLATION', style: TextStyle(
              color: Color(0xFF19C37D), fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 8),
            SelectableText(_latestTranslation,
              style: const TextStyle(fontSize: 18, height: 1.5)),
            if (_translationBusy)
              const Padding(padding: EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(minHeight: 2)),
            const Divider(height: 24),
            const Text('FLOATING SUBTITLE OVERLAY', style: TextStyle(
              color: Color(0xFFFFC857), fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 8),
            Text(
              _overlayPermissionGranted
                  ? 'Permission granted. Sinhala subtitles can appear above other apps.'
                  : 'Android requires separate permission to display subtitles above video apps.',
              style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _requestOverlayPermission,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Allow Display over other apps')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _overlayEnabled,
              onChanged: _busy ? null : _setOverlayEnabled,
              title: const Text('Show Sinhala subtitles over video'),
              subtitle: const Text('Floating subtitle appears near the bottom of the screen.'),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _busy || _captureStarted ? null : _requestPermission,
          icon: const Icon(Icons.verified_user_outlined),
          label: const Text('1. Allow screen capture')),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _busy || !_permissionGranted || _captureStarted
            ? null : _startCapture,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('2. Start OCR capture')),
        const SizedBox(height: 10),
        if (_captureStarted)
          OutlinedButton.icon(
            onPressed: _busy ? null : (_paused ? _resumeCapture : _pauseCapture),
            icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
            label: Text(_paused ? 'Resume OCR' : 'Pause OCR')),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _busy || !_captureStarted ? null : _stopCapture,
          icon: const Icon(Icons.stop_rounded), label: const Text('Stop capture')),
        const SizedBox(height: 18),
        const Text(
          'Privacy: Android asks for permission and shows an ongoing notification. OCR runs on-device on the selected crop; screenshots are not saved. Translation sends recognized subtitle text to the free MyMemory service over the internet. Some apps may block capture. Floating subtitle display is not connected yet.',
          style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
      ]),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF14201D),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B3B30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: const Color(0xFF19C37D), size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4)),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white54,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
