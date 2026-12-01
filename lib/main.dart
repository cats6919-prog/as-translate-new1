import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'platform/screen_capture_permission.dart';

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
          centerTitle: false,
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
            onPressed: () => _showAbout(context),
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
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    'Translate spoken words or subtitles into Sinhala while you watch.',
                    style: TextStyle(color: Colors.white70, height: 1.45),
                  ),
                  SizedBox(height: 18),
                  Row(
                    children: [
                      Icon(Icons.circle, color: Color(0xFFFFC857), size: 8),
                      SizedBox(width: 8),
                      Text('Sinhala translation',
                          style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text(
              'CHOOSE TRANSLATION MODE',
              style: TextStyle(
                color: Color(0xFF9BAAA4),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.graphic_eq_rounded,
              title: 'Voice Mode',
              subtitle:
                  'Listen to video speech and translate it into Sinhala.',
              onTap: () => _showComingSoon(context),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.subtitles_rounded,
              title: 'Caption Mode',
              subtitle:
                  'Prepare video-only screen capture with your permission.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const CaptureSetupScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.video_library_outlined,
              title: 'Video Subtitle Editor',
              subtitle:
                  'Add, edit and export Sinhala subtitles for saved videos. Coming later.',
              onTap: () => _showComingSoon(context),
              comingSoon: true,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF171D1B),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline,
                      color: Color(0xFFFFC857), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Some apps may block audio or screen capture. Caption recognition and translation are still under development.',
                      style: TextStyle(
                          color: Colors.white60, fontSize: 12, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'AS TRANSLATE NEW1',
      applicationVersion: 'Development build',
      children: const [
        Text('Live Sinhala voice and video-caption translation is being built in stages.'),
      ],
    );
  }

  static void _showComingSoon(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF18231F),
        title: const Text('Under development'),
        content: const Text(
          'This translation engine is not active yet. We are completing the Android capture and subtitle-processing steps first.',
        ),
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
  bool _permissionGranted = false;
  bool _captureStarted = false;
  bool _busy = false;
  String _status = 'Screen capture has not been started.';

  Future<void> _requestPermission() async {
    setState(() {
      _busy = true;
      _status = 'Waiting for Android permission…';
    });
    try {
      final permission = await _capture.request();
      if (!mounted) return;
      setState(() {
        _permissionGranted = permission.granted;
        _status = permission.granted
            ? 'Permission granted. You can start the capture service.'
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
    setState(() {
      _busy = true;
      _status = 'Starting visible capture service…';
    });
    try {
      await _capture.start();
      if (!mounted) return;
      setState(() {
        _captureStarted = true;
        _permissionGranted = false;
        _status =
            'Capture service is active. Frames are currently discarded; OCR is not active yet.';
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

  Future<void> _stopCapture() async {
    setState(() {
      _busy = true;
      _status = 'Stopping capture…';
    });
    try {
      await _capture.stop();
      if (!mounted) return;
      setState(() {
        _captureStarted = false;
        _permissionGranted = false;
        _status = 'Capture service stopped.';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Caption Mode setup')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.subtitles_rounded,
              size: 48, color: Color(0xFF19C37D)),
          const SizedBox(height: 16),
          const Text(
            'Video screen capture',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Android will show its official screen-capture consent dialog. A visible notification remains while capture is active.',
            style: TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF14201D),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _captureStarted
                      ? Icons.check_circle
                      : Icons.info_outline,
                  color: const Color(0xFFFFC857),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_status,
                      style: const TextStyle(height: 1.45)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed:
                _busy || _captureStarted ? null : _requestPermission,
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('1. Allow screen capture'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy || !_permissionGranted || _captureStarted
                ? null
                : _startCapture,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('2. Start capture service'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy || !_captureStarted ? null : _stopCapture,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop capture'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Important: this development step only starts and stops Android screen capture. It does not read subtitles, translate text, save screenshots, or capture hidden content. The next step adds video-area selection and OCR.',
            style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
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
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                            height: 1.4)),
                  ],
                ),
              ),
              if (comingSoon)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(Icons.lock_clock_outlined,
                      color: Colors.white38, size: 19),
                )
              else
                const Icon(Icons.chevron_right_rounded,
                    color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}
