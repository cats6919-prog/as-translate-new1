import 'package:flutter/material.dart';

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
            Text(
              'AS TRANSLATE NEW1',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Video subtitles to Sinhala',
              style: TextStyle(fontSize: 11, color: Colors.white60),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => _showInfo(context),
            icon: const Icon(Icons.settings_outlined),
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
                  Icon(Icons.translate_rounded, color: Color(0xFF19C37D), size: 34),
                  SizedBox(height: 18),
                  Text(
                    'Understand every video',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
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
                      Text('Sinhala translation', style: TextStyle(color: Colors.white70)),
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
              subtitle: 'Listen to video speech and translate it into Sinhala.',
              onTap: () => _showInfo(context),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.subtitles_rounded,
              title: 'Caption Mode',
              subtitle: 'Read subtitles inside the video area only.',
              onTap: () => _showInfo(context),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: Icons.video_library_outlined,
              title: 'Video Subtitle Editor',
              subtitle: 'Add, edit and export Sinhala subtitles for saved videos. Coming later.',
              onTap: () => _showInfo(context),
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
                  Icon(Icons.info_outline, color: Color(0xFFFFC857), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Live capture needs Android permissions. Some apps may block audio or screen capture. We will test compatibility before promising support.',
                      style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.45),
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

  static void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF18231F),
        title: const Text('Coming in the next development step'),
        content: const Text(
          'We are building the live voice and video-caption translation engines next. This screen is the starting interface; translation is not active yet.',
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
              if (comingSoon)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(Icons.lock_clock_outlined, color: Colors.white38, size: 19),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}
