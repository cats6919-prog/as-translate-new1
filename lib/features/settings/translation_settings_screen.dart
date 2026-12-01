import 'package:flutter/material.dart';

import '../../services/translation/google_cloud_translation_service.dart';

class TranslationSettingsScreen extends StatefulWidget {
  const TranslationSettingsScreen({super.key});

  @override
  State<TranslationSettingsScreen> createState() => _TranslationSettingsScreenState();
}

class _TranslationSettingsScreenState extends State<TranslationSettingsScreen> {
  final GoogleCloudTranslationService _translation = GoogleCloudTranslationService();
  final TextEditingController _keyController = TextEditingController();
  bool _hasKey = false;
  bool _saving = false;
  bool _obscure = true;
  String _message = 'Add your Google Cloud Translation API key to enable Sinhala translation.';

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final configured = await _translation.hasApiKey();
    if (!mounted) return;
    setState(() {
      _hasKey = configured;
      _message = configured ? 'An API key is securely saved on this device.' : 'No API key is saved yet.';
    });
  }

  Future<void> _saveKey() async {
    setState(() { _saving = true; _message = 'Saving securely…'; });
    try {
      await _translation.saveApiKey(_keyController.text);
      _keyController.clear();
      await _loadStatus();
      if (mounted) setState(() => _message = 'API key saved in encrypted device storage.');
    } catch (e) {
      if (mounted) setState(() => _message = 'Could not save API key: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeKey() async {
    setState(() => _saving = true);
    try {
      await _translation.saveApiKey('');
      if (mounted) setState(() { _hasKey = false; _message = 'Saved API key removed from this device.'; });
    } catch (e) {
      if (mounted) setState(() => _message = 'Could not remove key: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _keyController.dispose();
    _translation.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Translation settings')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.translate_rounded, color: Color(0xFF19C37D), size: 44),
      const SizedBox(height: 14),
      const Text('Google Cloud Translation', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text(
        'Sinhala (si) is the target language. Source language is auto-detected when it is not specified. An internet connection and a Google Cloud project with the Cloud Translation API enabled are required.',
        style: TextStyle(color: Colors.white70, height: 1.5)),
      const SizedBox(height: 18),
      TextField(
        controller: _keyController,
        obscureText: _obscure,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: 'Google Cloud API key',
          hintText: 'Paste API key here',
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
          ),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _saving || _keyController.text.trim().isEmpty ? null : _saveKey,
        icon: const Icon(Icons.lock_outline),
        label: const Text('Save API key securely')),
      if (_hasKey)
        OutlinedButton.icon(
          onPressed: _saving ? null : _removeKey,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Remove saved API key')),
      const SizedBox(height: 12),
      Text(_message, style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 20),
      const Text(
        'Important: Google Cloud Translation is a paid, usage-based service after any applicable free allowance. Enable billing, set quotas and restrict the API key to this app where possible. Never share your key in chat or commit it to GitHub. The key is stored encrypted on this device, but a mobile app cannot keep a client-side API key completely secret.',
        style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
      const SizedBox(height: 14),
      const Text('Official setup: cloud.google.com/translate', style: TextStyle(color: Color(0xFFFFC857))),
    ]),
  );
}
