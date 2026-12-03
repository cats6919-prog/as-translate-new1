import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_video/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_video/ffmpeg_kit_config.dart';
import 'package:ffmpeg_kit_flutter_new_video/return_code.dart';
import 'package:path_provider/path_provider.dart';

class SubtitleVideoRenderer {
  Future<File> burnSubtitles({
    required String videoPath,
    required String srtContent,
    int fontSize = 24,
    bool yellowText = false,
    int marginBottom = 42,
  }) async {
    final input = File(videoPath);
    if (!await input.exists()) {
      throw const FileSystemException('Selected video file is no longer available.');
    }

    final temp = await getTemporaryDirectory();
    final work = await Directory('${temp.path}/as_live_translator_render').create(recursive: true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final srt = File('${work.path}/captions_$stamp.srt');
    final output = File('${work.path}/translated_$stamp.mp4');
    await srt.writeAsString(srtContent, flush: true);

    await FFmpegKitConfig.setFontDirectoryList(['/system/fonts', work.path]);
    final primary = yellowText ? '&H0000D7FF' : '&H00FFFFFF';
    final style = 'FontName=Noto Sans Sinhala,FontSize=$fontSize,PrimaryColour=$primary,OutlineColour=&H00000000,BorderStyle=1,Outline=2,Shadow=1,Alignment=2,MarginV=$marginBottom';
    final filter = "subtitles=filename='${_escapeFilterPath(srt.path)}':fontsdir='/system/fonts':force_style='$style'";
    final command = [
      '-y',
      '-i', input.path,
      '-vf', filter,
      '-c:v', 'mpeg4',
      '-q:v', '3',
      '-map', '0:v:0',
      '-map', '0:a?',
      '-c:a', 'aac',
      '-b:a', '128k',
      '-movflags', '+faststart',
      output.path,
    ];

    final session = await FFmpegKit.executeWithArguments(command);
    final code = await session.getReturnCode();
    if (ReturnCode.isSuccess(code) && await output.exists() && await output.length() > 0) {
      return output;
    }
    final logs = await session.getOutput();
    final failure = await session.getFailStackTrace();
    throw Exception('Video rendering failed. ${logs ?? ''} ${failure ?? ''}'.trim());
  }

  String _escapeFilterPath(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll(':', r'\:')
        .replaceAll("'", r"\'")
        .replaceAll(',', r'\,')
        .replaceAll('[', r'\[')
        .replaceAll(']', r'\]');
  }
}
