import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'platform/screen_capture_permission.dart';
import 'services/captions/video_region.dart';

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
      title: 'AS TRANSLATE NEW1',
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
            Text('AS TRANSLATE NEW1',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Video subtitles to Sinhala',
                style: TextStyle(fontSize: 11, color: Colors.white60)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'About',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'AS TRANSLATE NEW1',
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
              comingSoon: true,
              onTap: () => _showComingSoon(context),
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
              comingSoon: true,
              onTap: () => _showComingSoon(context),
            ),
            const SizedBox(height: 22),
            const Text(
              'Some apps may block screen capture. This development version reads text only; Sinhala translation and a floating subtitle overlay are not connected yet.',
              style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  static void _showComingSoon(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF18231F),
        title: const Text('Under development'),
        content: const Text('This feature is not active yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class CaptureSetupScreen extends StatefulWidget {
  const CaptureSetupScreen({super.key});

  @override
  State<CaptureSetupScreen> createState() => _CaptureSetupScreenState();
}

class _CaptureSetupScreenState extends State<CaptureSetupScreen> {
  final ScreenCapturePermission _capture = ScreenCapturePermission();
  StreamSubscription<String>? _captionSubscription;

  // Initial guide area is near the bottom where subtitles commonly appear.
  double _left = 0.08;
  double _top = 0.68;
  double _width = 0.84;
  double _height = 0.22;

  bool _permissionGranted = false;
  bool _captureStarted = false;
  bool _busy = false;
  String _status = 'Select the subtitle area before starting capture.';
  String _latestCaption = '';
  final List<String> _recentCaptions = [];

  VideoRegion get _selectedRegion => VideoRegion(
        left: _left,
        top: _top,
        width: _width,
        height: _height,
      );

  Future<void> _requestPermission() async {
    setState(() {
      _busy = true;
      _status = 'Waiting for Android screen-capture permission…';
    });
    try {
      final permission = await _capture.request();
      if (!mounted) return;
      setState(() {
        _permissionGranted = permission.granted;
        _status = permission.granted
            ? 'Permission granted. Start capture when the video is ready.'
            : 'Permission was not granted.';
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Permission error: ${error.message ?? error.code}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Unable to request permission: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startCapture() async {
    if (!_selectedRegion.isValid) {
      setState(() => _status = 'Please select a valid video subtitle area.');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Starting capture and on-device text recognition…';
      _recentCaptions.clear();
      _latestCaption = '';
    });
    try {
      await _capture.start(region: _selectedRegion);
      if (!mounted) return;
      _captionSubscription = _capture.captions.listen(
        _onCaption,
        onError: (Object error) {
          if (mounted) setState(() => _status = 'Caption stream error: $error');
        },
      );
      setState(() {
        _captureStarted = true;
        _permissionGranted = false;
        _status = 'Capture is active. Reading only the selected rectangle.';
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Could not start: ${error.message ?? error.code}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Could not start capture: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onCaption(String caption) {
    if (!mounted || !_captureStarted) return;
    setState(() {
      _latestCaption = caption;
      if (_recentCaptions.isEmpty || _recentCaptions.first != caption) {
        _recentCaptions.insert(0, caption);
        if (_recentCaptions.length > 8) _recentCaptions.removeLast();
      }
      _status = 'Subtitle text detected.';
    });
  }

  Future<void> _stopCapture() async {
    setState(() {
      _busy = true;
      _status = 'Stopping capture…';
    });
    try {
      await _capture.stop();
      await _captionSubscription?.cancel();
      _captionSubscription = null;
      if (!mounted) return;
      setState(() {
        _captureStarted = false;
        _permissionGranted = false;
        _status = 'Capture stopped.';
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Could not stop: ${error.message ?? error.code}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Could not stop capture: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _regionSlider({
    required String label,
    required double value,
    required String valueText,
    required ValueChanged<double> onChanged,
    double min = 0,
    double max = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(valueText, style: const TextStyle(color: Color(0xFFFFC857))),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          onChanged: _captureStarted || _busy ? null : onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final regionValid = _selectedRegion.isValid;
    return Scaffold(
      appBar: AppBar(title: const Text('Caption Mode setup')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.subtitles_rounded, size: 46, color: Color(0xFF19C37D)),
          const SizedBox(height: 12),
          const Text('Select video subtitle area',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
            'Play the video in the other app, then adjust these controls to match the subtitle area on your screen. Only this rectangle is sent to OCR.',
            style: TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF14201D),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF285442)),
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 9 / 16,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: const Color(0xFF26332F),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: Icon(Icons.ondemand_video,
                                    size: 54, color: Colors.white24),
                              ),
                            ),
                          ),
                          Positioned(
                            left: _left * constraints.maxWidth,
                            top: _top * constraints.maxHeight,
                            width: _width * constraints.maxWidth,
                            height: _height * constraints.maxHeight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: const Color(0x3319C37D),
                                border: Border.all(
                                    color: const Color(0xFF19C37D), width: 2),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Center(
                                child: Text(
                                  'SUBTITLE AREA',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    shadows: [Shadow(blurRadius: 4)],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Guide preview only — it is not a live screenshot. Match the rectangle to the video on your phone.',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _regionSlider(
            label: 'Left position',
            value: _left,
            valueText: '${(_left * 100).round()}%',
            onChanged: (v) => setState(() => _left = v.clamp(0, 1 - _width).toDouble()),
          ),
          _regionSlider(
            label: 'Top position',
            value: _top,
            valueText: '${(_top * 100).round()}%',
            onChanged: (v) => setState(() => _top = v.clamp(0, 1 - _height).toDouble()),
          ),
          _regionSlider(
            label: 'Area width',
            value: _width,
            valueText: '${(_width * 100).round()}%',
            min: 0.10,
            max: 1 - _left,
            onChanged: (v) => setState(() => _width = v.clamp(0.10, 1 - _left).toDouble()),
          ),
          _regionSlider(
            label: 'Area height',
            value: _height,
            valueText: '${(_height * 100).round()}%',
            min: 0.05,
            max: 1 - _top,
            onChanged: (v) => setState(() => _height = v.clamp(0.05, 1 - _top).toDouble()),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF14201D),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Color(0xFFFFC857)),
                const SizedBox(width: 10),
                Expanded(child: Text(_status, style: const TextStyle(height: 1.45))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _busy || _captureStarted || !regionValid ? null : _requestPermission,
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('1. Allow screen capture'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy || !_permissionGranted || _captureStarted || !regionValid
                ? null
                : _startCapture,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('2. Start subtitle reading'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy || !_captureStarted ? null : _stopCapture,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop capture'),
          ),
          const SizedBox(height: 20),
          const Text('LATEST RECOGNIZED TEXT',
              style: TextStyle(
                color: Color(0xFF9BAAA4),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
              )),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF14201D),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _latestCaption.isEmpty ? 'Waiting for subtitle text…' : _latestCaption,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ),
          if (_recentCaptions.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('RECENT DETECTIONS',
                style: TextStyle(
                  color: Color(0xFF9BAAA4),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                )),
            const SizedBox(height: 8),
            for (final caption in _recentCaptions)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFF111A17),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(caption, style: const TextStyle(color: Colors.white70)),
              ),
          ],
          const SizedBox(height: 16),
          const Text(
            'This version recognizes text only inside the selected rectangle. It does not yet translate that text into Sinhala or display a floating subtitle overlay. Some apps may block screen capture.',
            style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _captionSubscription?.cancel();
    if (_captureStarted) _capture.stop();
    super.dispose();
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.comingSoon = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool comingSoon;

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
                comingSoon ? Icons.lock_clock_outlined : Icons.chevron_right_rounded,
                color: Colors.white54,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
