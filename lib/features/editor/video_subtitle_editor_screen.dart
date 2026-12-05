import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/video/subtitle_video_renderer.dart';

class _Cue {
  _Cue({required this.start, required this.end, required this.text});
  String start, end, text;
}

class VideoSubtitleEditorScreen extends StatefulWidget {
  const VideoSubtitleEditorScreen({super.key});
  @override
  State<VideoSubtitleEditorScreen> createState() => _VideoSubtitleEditorScreenState();
}

class _VideoSubtitleEditorScreenState extends State<VideoSubtitleEditorScreen> {
  final List<_Cue> _cues = [];
  final SubtitleVideoRenderer _renderer = SubtitleVideoRenderer();
  String? _videoName, _videoPath, _status;
  bool _busy = false, _yellowText = false;
  double _fontSize = 24;

  Future<void> _pickVideo() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.video, allowMultiple: false);
      if (files.isEmpty) return;
      final selected = files.single;
      if (selected.path == null) throw Exception('Could not access this video file. Please choose a video stored on this device.');
      setState(() {
        _videoName = selected.name;
        _videoPath = selected.path;
        _status = 'Video selected. Add or import subtitles, then export SRT or create MP4.';
      });
    } catch (e) {
      if (mounted) setState(() => _status = 'Video selection failed: $e');
    }
  }

  Future<void> _importSrt() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom, allowedExtensions: ['srt'], allowMultiple: false);
      if (files.isEmpty) return;
      final bytes = await files.single.readAsBytes();
      if (bytes == null) throw Exception('Could not read SRT file.');
      final source = utf8.decode(bytes, allowMalformed: true);
      final entries = <_Cue>[];
      final timing = RegExp(r'(\d{2}:\d{2}:\d{2},\d{3})\s*-->\s*(\d{2}:\d{2}:\d{2},\d{3})');
      for (final block in source.replaceAll('\r\n', '\n').trim().split(RegExp(r'\n\s*\n'))) {
        final lines = block.split('\n');
        final index = lines.indexWhere((line) => timing.hasMatch(line));
        if (index < 0) continue;
        final match = timing.firstMatch(lines[index])!;
        final text = lines.skip(index + 1).join('\n').trim();
        if (text.isNotEmpty) entries.add(_Cue(start: match.group(1)!, end: match.group(2)!, text: text));
      }
      if (entries.isEmpty) throw Exception('No valid SRT subtitle entries found.');
      setState(() {
        _cues..clear()..addAll(entries);
        _status = 'Imported ${entries.length} subtitle lines.';
      });
    } catch (e) {
      if (mounted) setState(() => _status = 'SRT import failed: $e');
    }
  }

  int _millis(String value) {
    final parts = value.replaceAll(',', ':').split(':').map(int.parse).toList();
    if (parts.length != 4) throw const FormatException('Use HH:MM:SS,mmm time format.');
    return ((parts[0] * 3600 + parts[1] * 60 + parts[2]) * 1000) + parts[3];
  }

  String _buildSrt() {
    final blocks = <String>[];
    var number = 1;
    for (final cue in _cues) {
      final text = cue.text.trim();
      if (text.isEmpty) continue;
      final pattern = RegExp(r'^\d{2}:\d{2}:\d{2},\d{3}$');
      if (!pattern.hasMatch(cue.start) || !pattern.hasMatch(cue.end)) {
        throw FormatException('Subtitle $number: use HH:MM:SS,mmm time format.');
      }
      if (_millis(cue.end) <= _millis(cue.start)) {
        throw FormatException('Subtitle $number must end after it starts.');
      }
      blocks.add('$number\n${cue.start} --> ${cue.end}\n$text');
      number++;
    }
    if (blocks.isEmpty) throw const FormatException('Add at least one subtitle line.');
    return '${blocks.join('\n\n')}\n';
  }

  Future<void> _exportSrt() async {
    setState(() { _busy = true; _status = 'Preparing SRT file…'; });
    try {
      final bytes = Uint8List.fromList(utf8.encode(_buildSrt()));
      final file = XFile.fromData(bytes,
        name: 'as-live-translator-subtitles.srt',
        mimeType: 'application/x-subrip');
      await SharePlus.instance.share(ShareParams(
        files: [file],
        fileNameOverrides: ['as-live-translator-subtitles.srt'],
        text: 'AS LIVE TRANSLATOR subtitles',
      ));
      if (mounted) setState(() => _status = 'Choose Save to Files in the share menu to save the SRT.');
    } catch (e) {
      if (mounted) setState(() => _status = 'SRT export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _renderVideo() async {
    if (_videoPath == null) {
      setState(() => _status = 'Choose a video file first.');
      return;
    }
    setState(() { _busy = true; _status = 'Rendering MP4 with Sinhala subtitles. This may take several minutes…'; });
    try {
      final srt = _buildSrt();
      final output = await _renderer.burnSubtitles(
        videoPath: _videoPath!,
        srtContent: srt,
        fontSize: _fontSize.round(),
        yellowText: _yellowText,
      );
      if (!mounted) return;
      setState(() => _status = 'MP4 ready: ${output.path.split('/').last}');
      await SharePlus.instance.share(ShareParams(
        files: [XFile(output.path, mimeType: 'video/mp4')],
        text: 'AS LIVE TRANSLATOR – Sinhala subtitled video',
      ));
    } catch (e) {
      if (mounted) setState(() => _status = 'MP4 rendering failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addCue() => setState(() => _cues.add(_Cue(
      start: '00:00:00,000', end: '00:00:03,000', text: '')));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Video Subtitle Editor')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _busy ? null : _addCue,
      icon: const Icon(Icons.add), label: const Text('Add subtitle')),
    body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Video file', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_videoName ?? 'No video selected', style: const TextStyle(color: Colors.white70)),
          OutlinedButton.icon(onPressed: _busy ? null : _pickVideo,
            icon: const Icon(Icons.video_file_outlined), label: const Text('Choose video')),
        ]))),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : _importSrt,
          icon: const Icon(Icons.file_open), label: const Text('Import SRT'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : _exportSrt,
          icon: const Icon(Icons.ios_share), label: const Text('Export SRT'))),
      ]),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Subtitle appearance', style: TextStyle(fontWeight: FontWeight.bold)),
          Row(children: [
            const Expanded(child: Text('Text size')),
            Text(_fontSize.round().toString()),
          ]),
          Slider(value: _fontSize, min: 16, max: 40, divisions: 12,
            onChanged: _busy ? null : (v) => setState(() => _fontSize = v)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _yellowText,
            onChanged: _busy ? null : (v) => setState(() => _yellowText = v),
            title: const Text('Yellow subtitle text'),
            subtitle: const Text('Default is white with a dark outline.'),
          ),
        ]))),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _busy ? null : _renderVideo,
        icon: _busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.movie_creation_outlined),
        label: Text(_busy ? 'Please wait…' : 'Create MP4 with subtitles'),
      ),
      const SizedBox(height: 16),
      const Text('Subtitle timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      if (_cues.isEmpty) const Padding(padding: EdgeInsets.all(24),
        child: Text('Add a subtitle line or import an SRT file.', textAlign: TextAlign.center)),
      for (var i = 0; i < _cues.length; i++) _cueCard(i),
      if (_status != null) Padding(padding: const EdgeInsets.only(top: 12),
        child: Text(_status!, style: const TextStyle(color: Colors.white60, height: 1.4))),
      const SizedBox(height: 18),
      const Text('MP4 export burns the subtitles permanently into the video. The original video is kept unchanged. After rendering, use the Android share sheet to save the new MP4 to your device.',
        style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
    ]),
  );

  Widget _cueCard(int index) {
    final cue = _cues[index];
    return Card(margin: const EdgeInsets.only(top: 10), child: Padding(
      padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Subtitle ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold))),
            IconButton(onPressed: _busy ? null : () => setState(() => _cues.removeAt(index)),
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
          ]),
          Row(children: [
            Expanded(child: TextFormField(initialValue: cue.start,
              decoration: const InputDecoration(labelText: 'Start (HH:MM:SS,mmm)'),
              onChanged: (v) => cue.start = v)),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(initialValue: cue.end,
              decoration: const InputDecoration(labelText: 'End (HH:MM:SS,mmm)'),
              onChanged: (v) => cue.end = v)),
          ]),
          const SizedBox(height: 8),
          TextFormField(initialValue: cue.text, minLines: 2, maxLines: 5,
            decoration: const InputDecoration(labelText: 'Subtitle text', border: OutlineInputBorder()),
            onChanged: (v) => cue.text = v),
        ])));
  }
}
