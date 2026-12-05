import 'package:flutter/material.dart';
import '../../services/speech/offline_whisper_service.dart';

class OfflineModelScreen extends StatefulWidget {
  const OfflineModelScreen({super.key});
  @override
  State<OfflineModelScreen> createState() => _OfflineModelScreenState();
}

class _OfflineModelScreenState extends State<OfflineModelScreen> {
  final OfflineWhisperService _service = OfflineWhisperService();
  bool _installed = false, _downloading = false;
  double _progress = 0;
  String _status = 'Checking for the offline English model…';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final path = await _service.getInstalledModelDirectory();
    if (mounted) setState(() {
      _installed = path != null;
      _status = _installed ? 'English Whisper tiny model is installed.' : 'Download the model once to use English speech recognition offline.';
    });
  }

  Future<void> _download() async {
    setState(() { _downloading = true; _progress = 0; _status = 'Downloading model…'; });
    try {
      await _service.downloadModel(onProgress: (received, total) {
        if (mounted && total > 0) setState(() => _progress = (received / total).clamp(0.0, 1.0));
      });
      if (mounted) setState(() { _installed = true; _status = 'Offline English model downloaded and verified.'; });
    } catch (e) {
      if (mounted) setState(() => _status = 'Download failed: $e');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Offline Speech Model')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.offline_bolt, size: 48, color: Color(0xFF19C37D)),
      const SizedBox(height: 12),
      const Text('English Whisper tiny', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('This model runs speech recognition on the phone without sending audio to a server. Internet is needed only for the first download.',
        style: TextStyle(color: Colors.white70, height: 1.5)),
      const SizedBox(height: 18),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(_installed ? Icons.check_circle : Icons.info_outline,
              color: _installed ? const Color(0xFF19C37D) : Colors.amber),
            const SizedBox(width: 8),
            Expanded(child: Text(_status)),
          ]),
          if (_downloading) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(value: _progress == 0 ? null : _progress),
            const SizedBox(height: 6),
            Text(_progress == 0 ? 'Downloading…' : '\${(_progress * 100).toStringAsFixed(0)}%'),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _downloading ? null : _download,
            icon: const Icon(Icons.download),
            label: Text(_downloading ? 'Downloading…' : (_installed ? 'Download again' : 'Download model')),
          ),
        ]))),
      const SizedBox(height: 16),
      const Text('Model download provides offline English transcription. Sinhala translation still needs an online translation service unless a separate offline translation model is added.',
        style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
    ]),
  );
}
