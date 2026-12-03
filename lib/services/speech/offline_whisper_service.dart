import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

class OfflineWhisperService {
  static const modelUrl = 'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-whisper-tiny.en.tar.bz2';
  static const modelFolderName = 'sherpa-onnx-whisper-tiny.en';
  final http.Client _client = http.Client();
  sherpa.OfflineRecognizer? _recognizer;
  String? _modelDirectory;

  Future<String?> getInstalledModelDirectory() async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/$modelFolderName');
    final encoder = File('${directory.path}/tiny.en-tiny.en-encoder.int8.onnx');
    final decoder = File('${directory.path}/tiny.en-tiny.en-decoder.int8.onnx');
    final tokens = File('${directory.path}/tiny.en-tiny.en-tokens.txt');
    if (await encoder.exists() && await decoder.exists() && await tokens.exists()) {
      _modelDirectory = directory.path;
      return directory.path;
    }
    return null;
  }

  Future<void> downloadModel({required void Function(int received, int total) onProgress}) async {
    final support = await getApplicationSupportDirectory();
    final target = Directory('${support.path}/$modelFolderName');
    if (await target.exists()) await target.delete(recursive: true);
    await target.create(recursive: true);
    final response = await _client.send(http.Request('GET', Uri.parse(modelUrl)))
        .timeout(const Duration(minutes: 3));
    if (response.statusCode != 200) throw HttpException('Model download failed (HTTP ${response.statusCode}).');
    final total = response.contentLength ?? -1;
    final bytes = BytesBuilder(copy: false);
    var received = 0;
    await for (final part in response.stream) {
      bytes.add(part);
      received += part.length;
      onProgress(received, total);
    }
    final tarBytes = BZip2Decoder().decodeBytes(bytes.takeBytes());
    final archive = TarDecoder().decodeBytes(tarBytes);
    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      final name = entry.name.split('/').last;
      if (name != 'tiny.en-encoder.int8.onnx' && name != 'tiny.en-decoder.int8.onnx' && name != 'tiny.en-tokens.txt') continue;
      await File('${target.path}/$name').writeAsBytes(entry.content as List<int>, flush: true);
    }
    final installed = await getInstalledModelDirectory();
    if (installed == null) {
      await target.delete(recursive: true);
      throw const FormatException('Whisper model files were missing from the downloaded archive.');
    }
    _modelDirectory = installed;
  }

  Future<void> loadModel() async {
    final directory = _modelDirectory ?? await getInstalledModelDirectory();
    if (directory == null) throw StateError('Download the offline English model first.');
    _recognizer?.free();
    final model = sherpa.OfflineModelConfig(
      whisper: sherpa.OfflineWhisperModelConfig(
        encoder: '$directory/tiny.en-encoder.int8.onnx',
        decoder: '$directory/tiny.en-decoder.int8.onnx',
        language: 'en',
        task: 'transcribe',
      ),
      tokens: '$directory/tiny.en-tokens.txt',
      modelType: 'whisper',
      numThreads: 2,
      provider: 'cpu',
    );
    _recognizer = await sherpa.OfflineRecognizer.createAsync(
      sherpa.OfflineRecognizerConfig(model: model),
    );
    _modelDirectory = directory;
  }

  Future<String> transcribeWav(Uint8List wavBytes) async {
    final recognizer = _recognizer;
    if (recognizer == null) throw StateError('Load the offline model first.');
    if (wavBytes.length < 44 || ascii.decode(wavBytes.sublist(0, 4)) != 'RIFF' ||
        ascii.decode(wavBytes.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('Expected PCM WAV audio.');
    }
    final data = ByteData.sublistView(wavBytes);
    final channels = data.getUint16(22, Endian.little);
    final sampleRate = data.getUint32(24, Endian.little);
    final bits = data.getUint16(34, Endian.little);
    if (channels != 1 || bits != 16 || sampleRate != 16000) {
      throw const FormatException('Offline model expects mono 16 kHz 16-bit PCM.');
    }
    final pcm = ByteData.sublistView(wavBytes, 44);
    final samples = Float32List(pcm.lengthInBytes ~/ 2);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = pcm.getInt16(i * 2, Endian.little) / 32768.0;
    }
    final stream = recognizer.createStream();
    try {
      stream.acceptWaveform(samples: samples, sampleRate: 16000);
      recognizer.decode(stream);
      return recognizer.getResult(stream).text.trim();
    } finally {
      stream.free();
    }
  }

  void dispose() {
    _recognizer?.free();
    _recognizer = null;
    _client.close();
  }
}
