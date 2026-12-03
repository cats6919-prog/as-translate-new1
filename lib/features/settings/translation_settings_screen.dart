import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'offline_model_screen.dart';

enum SpeechMode { onlineFree, offline }

class TranslationSettingsScreen extends StatefulWidget {
  const TranslationSettingsScreen({super.key});

  @override
  State<TranslationSettingsScreen> createState() =>
      _TranslationSettingsScreenState();
}

class _TranslationSettingsScreenState extends State<TranslationSettingsScreen> {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _modeKey = 'speech_mode';
  static const String _groqKey = 'groq_api_key';

  final TextEditingController _apiKeyController = TextEditingController();
  SpeechMode _mode = SpeechMode.onlineFree;
  bool _loading = true;
  bool _saving = false;
  bool _showApiKey = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final savedMode = await _storage.read(key: _modeKey);
      final savedKey = await _storage.read(key: _groqKey);
      if (!mounted) return;
      setState(() {
        _mode = savedMode == 'offline'
            ? SpeechMode.offline
            : SpeechMode.onlineFree;
        _apiKeyController.text = savedKey ?? '';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Could not read saved settings on this device.';
      });
    }
  }

  Future<void> _saveSettings() async {
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await _storage.write(
        key: _modeKey,
        value: _mode == SpeechMode.offline ? 'offline' : 'online_free',
      );
      final apiKey = _apiKeyController.text.trim();
      if (apiKey.isEmpty) {
        await _storage.delete(key: _groqKey);
      } else {
        await _storage.write(key: _groqKey, value: apiKey);
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = 'Settings saved securely on this device.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = 'Could not save settings. Please try again.';
      });
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Translation settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(Icons.translate_rounded,
                    color: Color(0xFF19C37D), size: 44),
                const SizedBox(height: 12),
                const Text('Speech recognition mode',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Choose how AS LIVE TRANSLATOR should recognize speech from a video.',
                  style: TextStyle(color: Colors.white70, height: 1.5),
                ),
                const SizedBox(height: 18),
                _modeCard(
                  mode: SpeechMode.onlineFree,
                  icon: Icons.cloud_outlined,
                  title: 'Online Free Mode',
                  description:
                      'Transcribe permitted video playback audio with Groq Whisper. An internet connection and your own Groq API key are required. Usage is subject to provider limits and terms.',
                ),
                const SizedBox(height: 12),
                _modeCard(
                  mode: SpeechMode.offline,
                  icon: Icons.offline_bolt_outlined,
                  title: 'Offline Mode',
                  description:
                      'An English Whisper tiny model can be downloaded from the Offline English Model screen. Speech recognition then runs on this device; Sinhala translation still requires internet.',
                ),
                const SizedBox(height: 20),
                if (_mode == SpeechMode.onlineFree) ...[
                  const Text('Groq API key',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: !_showApiKey,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      hintText: 'Paste your Groq API key',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _showApiKey ? 'Hide key' : 'Show key',
                        onPressed: () =>
                            setState(() => _showApiKey = !_showApiKey),
                        icon: Icon(_showApiKey
                            ? Icons.visibility_off
                            : Icons.visibility),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The key is stored in Android secure storage. Never share it in screenshots, chat messages, or GitHub commits.',
                    style: TextStyle(
                        color: Colors.white54, fontSize: 12, height: 1.45),
                  ),
                ] else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Row(children: [
                            Icon(Icons.download_for_offline_outlined),
                            SizedBox(width: 8),
                            Text('Offline model',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ]),
                          SizedBox(height: 8),
                          Text(
                            'Download the English Whisper tiny model once. Speech recognition then runs on this device; Sinhala translation still needs an internet connection.',
                            style: TextStyle(
                                color: Colors.white70, height: 1.45),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const OfflineModelScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.download),
                            label: const Text('Manage offline model'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveSettings,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving...' : 'Save settings'),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!,
                      style: TextStyle(
                        color: _message!.startsWith('Settings saved')
                            ? const Color(0xFF19C37D)
                            : Colors.orangeAccent,
                      )),
                ],
                const SizedBox(height: 24),
                const Divider(color: Colors.white12),
                const SizedBox(height: 12),
                const Text('Android audio capture',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Internal audio capture is a separate Android implementation step. It works only when Android version and the video app allow playback capture; apps using protected audio or DRM may block it. Microphone capture can be offered as a fallback.',
                  style: TextStyle(color: Colors.white70, height: 1.5),
                ),
              ],
            ),
    );
  }

  Widget _modeCard({
    required SpeechMode mode,
    required IconData icon,
    required String title,
    required String description,
  }) {
    final selected = _mode == mode;
    return Card(
      color: selected ? const Color(0xFF183B30) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? const Color(0xFF19C37D) : Colors.white12,
        ),
      ),
      child: RadioListTile<SpeechMode>(
        value: mode,
        groupValue: _mode,
        onChanged: (value) {
          if (value != null) setState(() => _mode = value);
        },
        title: Row(children: [
          Icon(icon, color: const Color(0xFF19C37D)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ]),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(description,
              style: const TextStyle(color: Colors.white70, height: 1.4)),
        ),
        activeColor: const Color(0xFF19C37D),
        controlAffinity: ListTileControlAffinity.trailing,
      ),
    );
  }
}
