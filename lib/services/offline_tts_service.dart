import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:archive/archive.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

class VoiceInfo {
  final String id;
  final String name;
  final String languageCode;
  final String languageNameTr;
  final String languageNameEn;
  final String gender;
  final String onnxFileName;

  const VoiceInfo({
    required this.id,
    required this.name,
    required this.languageCode,
    required this.languageNameTr,
    required this.languageNameEn,
    required this.gender,
    required this.onnxFileName,
  });

  String get displayName => '$name ($languageCode)';
}

class OfflineTtsService {
  static final OfflineTtsService _instance = OfflineTtsService._();
  factory OfflineTtsService() => _instance;
  OfflineTtsService._();

  static const List<VoiceInfo> supportedVoices = [
    VoiceInfo(
      id: 'tr_TR-fahrettin-medium',
      name: 'Fahrettin',
      languageCode: 'tr-TR',
      languageNameTr: 'Türkçe',
      languageNameEn: 'Turkish',
      gender: 'Male',
      onnxFileName: 'tr_TR-fahrettin-medium.onnx',
    ),
    VoiceInfo(
      id: 'en_US-ljspeech-medium',
      name: 'LJSpeech',
      languageCode: 'en-US',
      languageNameTr: 'İngilizce (ABD)',
      languageNameEn: 'English (US)',
      gender: 'Female',
      onnxFileName: 'en_US-ljspeech-medium.onnx',
    ),
    VoiceInfo(
      id: 'en_GB-alba-medium',
      name: 'Alba',
      languageCode: 'en-GB',
      languageNameTr: 'İngilizce (BK)',
      languageNameEn: 'English (UK)',
      gender: 'Female',
      onnxFileName: 'en_GB-alba-medium.onnx',
    ),
    VoiceInfo(
      id: 'de_DE-thorsten-low',
      name: 'Thorsten',
      languageCode: 'de-DE',
      languageNameTr: 'Almanca',
      languageNameEn: 'German',
      gender: 'Male',
      onnxFileName: 'de_DE-thorsten-low.onnx',
    ),
  ];

  VoiceInfo voiceForId(String id) {
    return supportedVoices.firstWhere(
      (v) => v.id == id,
      orElse: () => supportedVoices.first,
    );
  }

  Directory? _baseDir;

  Future<Directory> _getBaseDirectory() async {
    if (_baseDir != null) return _baseDir!;
    final appDocs = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDocs.path}/sherpa_tts');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _baseDir = dir;
    return dir;
  }

  /// Ensure espeak-ng-data and selected voice files are extracted onto disk.
  Future<void> ensureVoiceReady(VoiceInfo voice, {void Function(String status)? onProgress}) async {
    final baseDir = await _getBaseDirectory();
    final espeakDir = Directory('${baseDir.path}/espeak-ng-data');

    // Extract espeak-ng-data if needed
    final markerFile = File('${espeakDir.path}/phontab');
    if (!await markerFile.exists()) {
      onProgress?.call('Unpacking espeak phonetic data...');
      final zipByteData = await rootBundle.load('assets/espeak-ng-data.zip');
      final zipBytes = zipByteData.buffer.asUint8List();
      final archive = ZipDecoder().decodeBytes(zipBytes);

      for (final file in archive) {
        final filename = file.name;
        if (file.isFile) {
          final outFile = File('${baseDir.path}/$filename');
          await outFile.parent.create(recursive: true);
          await outFile.writeAsBytes(file.content as List<int>);
        }
      }
    }

    // Extract voice files
    final voiceDir = Directory('${baseDir.path}/voices/${voice.id}');
    if (!await voiceDir.exists()) {
      await voiceDir.create(recursive: true);
    }

    final onnxTarget = File('${voiceDir.path}/${voice.onnxFileName}');
    if (!await onnxTarget.exists()) {
      onProgress?.call('Preparing voice: ${voice.name}...');
      final onnxData = await rootBundle.load('assets/voices/${voice.id}/${voice.onnxFileName}');
      await onnxTarget.writeAsBytes(onnxData.buffer.asUint8List(), flush: true);
    }

    final tokensTarget = File('${voiceDir.path}/tokens.txt');
    if (!await tokensTarget.exists()) {
      final tokensData = await rootBundle.load('assets/voices/${voice.id}/tokens.txt');
      await tokensTarget.writeAsBytes(tokensData.buffer.asUint8List(), flush: true);
    }


  }

  /// Synthesizes text to speech offline in a background isolate.
  /// Returns the absolute path of the generated 16-bit PCM WAV file.
  Future<String> synthesize({
    required String text,
    required VoiceInfo voice,
    double speed = 1.0,
    void Function(String status)? onProgress,
  }) async {
    await ensureVoiceReady(voice, onProgress: onProgress);

    final baseDir = await _getBaseDirectory();
    final modelPath = '${baseDir.path}/voices/${voice.id}/${voice.onnxFileName}';
    final tokensPath = '${baseDir.path}/voices/${voice.id}/tokens.txt';
    final dataDir = '${baseDir.path}/espeak-ng-data';

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final outDir = Directory('${baseDir.path}/outputs');
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }
    final outputPath = '${outDir.path}/voice_${voice.id}_$timestamp.wav';

    final param = _SynthesisParam(
      modelPath: modelPath,
      tokensPath: tokensPath,
      dataDir: dataDir,
      text: text,
      speed: speed,
      outputPath: outputPath,
    );

    onProgress?.call('Synthesizing speech on device...');
    final result = await compute(_runSynthesisInIsolate, param);
    return result;
  }
}

class _SynthesisParam {
  final String modelPath;
  final String tokensPath;
  final String dataDir;
  final String text;
  final double speed;
  final String outputPath;

  _SynthesisParam({
    required this.modelPath,
    required this.tokensPath,
    required this.dataDir,
    required this.text,
    required this.speed,
    required this.outputPath,
  });
}

/// Runs completely in a separate Isolate to prevent UI frame drops.
Future<String> _runSynthesisInIsolate(_SynthesisParam param) async {
  // Bind native symbols inside isolate
  sherpa_onnx.initBindings();

  final config = sherpa_onnx.OfflineTtsConfig(
    model: sherpa_onnx.OfflineTtsModelConfig(
      vits: sherpa_onnx.OfflineTtsVitsModelConfig(
        model: param.modelPath,
        tokens: param.tokensPath,
        dataDir: param.dataDir,
      ),
      numThreads: 2,
    ),
  );

  final tts = sherpa_onnx.OfflineTts(config);
  try {
    final audio = tts.generate(
      text: param.text,
      sid: 0,
      speed: param.speed,
    );

    if (audio.samples.isEmpty) {
      throw Exception('Synthesis produced no audio samples');
    }

    // Peak-normalise float samples so max abs is 0.89 (~ -1 dBFS) before 16-bit PCM conversion.
    // Scale down if peak > 0.89; scale up quiet outputs so peak is at most 0.89; skip scaling if buffer is all zeros.
    Float32List samples = audio.samples;
    double maxAbs = 0.0;
    for (int i = 0; i < samples.length; i++) {
      final absVal = samples[i].abs();
      if (absVal > maxAbs) {
        maxAbs = absVal;
      }
    }

    if (maxAbs > 1e-6) {
      const double targetPeak = 0.89;
      final double scale = targetPeak / maxAbs;
      final scaled = Float32List(samples.length);
      for (int i = 0; i < samples.length; i++) {
        scaled[i] = samples[i] * scale;
      }
      samples = scaled;
    }

    final wavBytes = _encodePcm16Wav(
      samples: samples,
      sampleRate: audio.sampleRate,
    );

    final file = File(param.outputPath);
    file.writeAsBytesSync(wavBytes, flush: true);
    return param.outputPath;
  } finally {
    tts.free();
  }
}

/// Encodes normalized float samples [-1.0, 1.0] to a 16-bit mono PCM WAV file.
Uint8List _encodePcm16Wav({
  required Float32List samples,
  required int sampleRate,
}) {
  final pcmLength = samples.length * 2;
  final pcmData = Uint8List(pcmLength);
  final byteData = ByteData.sublistView(pcmData);

  for (int i = 0; i < samples.length; i++) {
    double sample = samples[i];
    if (sample < -1.0) sample = -1.0;
    if (sample > 1.0) sample = 1.0;
    final intVal = (sample * 32767.0).round().clamp(-32768, 32767);
    byteData.setInt16(i * 2, intVal, Endian.little);
  }

  final totalAudioLen = pcmLength;
  final totalDataLen = totalAudioLen + 36;
  final header = Uint8List(44);
  final headerData = ByteData.sublistView(header);

  // RIFF header
  header[0] = 0x52; // 'R'
  header[1] = 0x49; // 'I'
  header[2] = 0x46; // 'F'
  header[3] = 0x46; // 'F'
  headerData.setUint32(4, totalDataLen, Endian.little);

  // WAVE header
  header[8] = 0x57;  // 'W'
  header[9] = 0x41;  // 'A'
  header[10] = 0x56; // 'V'
  header[11] = 0x45; // 'E'

  // fmt subchunk
  header[12] = 0x66; // 'f'
  header[13] = 0x6D; // 'm'
  header[14] = 0x74; // 't'
  header[15] = 0x20; // ' '
  headerData.setUint32(16, 16, Endian.little); // Subchunk1Size (16 for PCM)
  headerData.setUint16(20, 1, Endian.little);  // AudioFormat (1 = PCM)
  headerData.setUint16(22, 1, Endian.little);  // NumChannels (1 = Mono)
  headerData.setUint32(24, sampleRate, Endian.little); // SampleRate
  headerData.setUint32(28, sampleRate * 1 * 2, Endian.little); // ByteRate
  headerData.setUint16(32, 2, Endian.little);  // BlockAlign
  headerData.setUint16(34, 16, Endian.little); // BitsPerSample

  // data subchunk
  header[36] = 0x64; // 'd'
  header[37] = 0x61; // 'a'
  header[38] = 0x74; // 't'
  header[39] = 0x61; // 'a'
  headerData.setUint32(40, totalAudioLen, Endian.little);

  final builder = BytesBuilder(copy: false);
  builder.add(header);
  builder.add(pcmData);
  return builder.toBytes();
}
