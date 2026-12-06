import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../config/api_config.dart';
import 'auth/auth_http_client.dart';

class HucremApiService {
  static final HucremApiService _instance = HucremApiService._();
  factory HucremApiService() => _instance;
  HucremApiService._();

  final AuthHttpClient _http = AuthHttpClient();

  String get _gateway => ApiConfig.baseUrl;

  Map<String, String> _action(String action, [Map<String, String>? extra]) {
    final fields = <String, String>{'action': action};
    if (extra != null) fields.addAll(extra);
    return fields;
  }

  Future<String> _retryMultipart({
    required String action,
    File? file,
    String? fileField,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
    int retries = 2,
  }) async {
    for (int i = 0; i <= retries; i++) {
      try {
        return await _http.multipartRequest(
          url: _gateway,
          file: file,
          fileField: fileField,
          fields: _action(action, fields),
          timeout: timeout,
        );
      } on SocketException {
        if (i == retries) rethrow;
        await Future.delayed(Duration(seconds: 2 * (i + 1)));
      } on TimeoutException {
        if (i == retries) rethrow;
        await Future.delayed(Duration(seconds: 2 * (i + 1)));
      } on HttpException {
        if (i == retries) rethrow;
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    throw Exception('Request failed');
  }

  Future<List<int>> _retryMultipartBytes({
    required String action,
    File? file,
    String? fileField,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
    int retries = 2,
  }) async {
    for (int i = 0; i <= retries; i++) {
      try {
        return await _http.multipartRequestBytes(
          url: _gateway,
          file: file,
          fileField: fileField,
          fields: _action(action, fields),
          timeout: timeout,
        );
      } on SocketException {
        if (i == retries) rethrow;
        await Future.delayed(Duration(seconds: 2 * (i + 1)));
      } on TimeoutException {
        if (i == retries) rethrow;
        await Future.delayed(Duration(seconds: 2 * (i + 1)));
      } on HttpException {
        if (i == retries) rethrow;
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    throw Exception('Request failed');
  }

  // Whisper STT
  Future<String> transcribe(File file, {String language = 'auto', String responseFormat = 'json'}) async {
    return _retryMultipart(
      action: 'whisper',
      file: file, fileField: 'file',
      fields: {'language': language, 'response_format': responseFormat},
      timeout: const Duration(minutes: 5),
    );
  }

  // TTS
  Future<List<int>> tts(String text, {String language = 'en', String voice = '', String format = 'mp3', double speed = 1.0}) async {
    return _retryMultipartBytes(
      action: 'tts',
      fields: {'text': text, 'language': language, 'format': format, 'speed': speed.toString()},
      timeout: const Duration(seconds: 60),
    );
  }

  // FFmpeg
  Future<List<int>> ffmpeg(File file, String op, {int? start, int? duration}) async {
    final fields = <String, String>{'op': op};
    if (start != null) fields['start'] = start.toString();
    if (duration != null) fields['duration'] = duration.toString();
    return _retryMultipartBytes(
      action: 'ffmpeg',
      file: file, fileField: 'file',
      fields: fields,
      timeout: const Duration(minutes: 5),
    );
  }

  // Image generation
  Future<List<int>> generateImage(String prompt, {int width = 768, int height = 768, int steps = 4, int? seed}) async {
    final fields = <String, String>{'prompt': prompt, 'width': width.toString(), 'height': height.toString(), 'steps': steps.toString()};
    if (seed != null) fields['seed'] = seed.toString();
    return _retryMultipartBytes(
      action: 'image',
      fields: fields,
      timeout: const Duration(seconds: 120),
    );
  }

  // Clone
  Future<List<int>> cloneVoice(String text, {File? voiceFile, String format = 'mp3'}) async {
    return _retryMultipartBytes(
      action: 'clone',
      file: voiceFile, fileField: 'voice',
      fields: {'text': text, 'format': format},
      timeout: const Duration(seconds: 120),
    );
  }

  // F5 TTS
  Future<List<int>> f5Tts(String text, {File? voiceFile, String? refText, String format = 'mp3'}) async {
    final fields = <String, String>{'text': text, 'format': format};
    if (refText != null) fields['ref_text'] = refText;
    return _retryMultipartBytes(
      action: 'f5',
      file: voiceFile, fileField: 'voice',
      fields: fields,
      timeout: const Duration(seconds: 120),
    );
  }

  // Downloader
  Future<List<int>> downloadMedia(String url, {bool audioOnly = false, int quality = 720, String format = 'mp4'}) async {
    return _retryMultipartBytes(
      action: 'downloader',
      fields: {'url': url, 'audio_only': audioOnly.toString(), 'quality': quality.toString(), 'format': format},
      timeout: const Duration(minutes: 5),
    );
  }

  // LLM
  Future<String> llm(String prompt, {String system = '', double temperature = 0.3}) async {
    final fields = <String, String>{'prompt': prompt, 'temperature': temperature.toString()};
    if (system.isNotEmpty) fields['system'] = system;
    final raw = await _retryMultipart(action: 'llm', fields: fields, timeout: const Duration(seconds: 60));
    try { return jsonDecode(raw)['text'] ?? raw; } catch (_) { return raw; }
  }

  // Vision
  Future<String> vision(File file, {String prompt = 'Describe this image...'}) async {
    final raw = await _retryMultipart(
      action: 'vision',
      file: file, fileField: 'file',
      fields: {'prompt': prompt},
      timeout: const Duration(seconds: 60),
    );
    try { return jsonDecode(raw)['text'] ?? raw; } catch (_) { return raw; }
  }

  // Agent
  Future<String> agent(String instruction, {bool execute = false}) async {
    final raw = await _retryMultipart(
      action: 'agent',
      fields: {'instruction': instruction, 'execute': execute.toString()},
      timeout: const Duration(minutes: 5),
    );
    return raw;
  }

  // Pipeline
  Future<String> pipeline(Map<String, dynamic> steps) async {
    return _http.jsonRequest(
      url: _gateway,
      body: {'action': 'pipeline', 'steps': steps},
      timeout: const Duration(minutes: 10),
    );
  }

  // Clean
  Future<List<int>> clean(File file, {String language = 'auto', bool noiseReduce = true, bool removeSilence = true, bool removeFillers = true}) async {
    return _retryMultipartBytes(
      action: 'clean',
      file: file, fileField: 'file',
      fields: {'language': language, 'noise_reduce': noiseReduce.toString(), 'remove_silence': removeSilence.toString(), 'remove_fillers': removeFillers.toString()},
      timeout: const Duration(minutes: 5),
    );
  }

  // Dub
  Future<List<int>> dub(File file, {String target = 'tr', String source = 'auto'}) async {
    return _retryMultipartBytes(
      action: 'dub',
      file: file, fileField: 'file',
      fields: {'target': target, 'source': source},
      timeout: const Duration(minutes: 10),
    );
  }

  // Slice (shorts)
  Future<List<int>> slice(File file, {String language = 'auto', int maxClips = 6, int targetClipSeconds = 45}) async {
    return _retryMultipartBytes(
      action: 'slice',
      file: file, fileField: 'file',
      fields: {'language': language, 'max_clips': maxClips.toString(), 'target_clip_seconds': targetClipSeconds.toString()},
      timeout: const Duration(minutes: 10),
    );
  }

  // Slideshow
  Future<List<int>> slideshow(String story, {String language = 'tr', int sceneCount = 5, int duration = 60, String orientation = 'vertical'}) async {
    return _retryMultipartBytes(
      action: 'slideshow',
      fields: {'story': story, 'language': language, 'scene_count': sceneCount.toString(), 'duration': duration.toString(), 'orientation': orientation},
      timeout: const Duration(minutes: 10),
    );
  }

  // OCR
  Future<String> ocr(List<File> files, {String language = 'auto', bool detectCorners = true}) async {
    final fields = <String, String>{'language': language, 'detect_corners': detectCorners.toString()};
    if (files.length == 1) {
      return _retryMultipart(action: 'ocr', file: files.first, fileField: 'file', fields: fields, timeout: const Duration(minutes: 3));
    }
    return _http.multipartFilesRequest(
      url: _gateway, fileField: 'files[]', files: files, fields: _action('ocr', fields), timeout: const Duration(minutes: 3),
    );
  }

  // PDF operations
  Future<List<int>> pdfOperation(List<File> files, String op, {String language = 'auto'}) async {
    final fields = <String, String>{'op': op, 'language': language};
    if (files.length == 1) {
      return _retryMultipartBytes(action: 'pdf', file: files.first, fileField: 'file', fields: fields, timeout: const Duration(minutes: 5));
    }
    return _http.multipartFilesRequestBytes(
      url: _gateway, fileField: 'files[]', files: files, fields: _action('pdf', fields), timeout: const Duration(minutes: 5),
    );
  }

  // Analyze
  Future<String> analyze(File file, {String language = 'auto'}) async {
    return _retryMultipart(
      action: 'analyze',
      file: file, fileField: 'file',
      fields: {'language': language},
      timeout: const Duration(minutes: 5),
    );
  }
}
