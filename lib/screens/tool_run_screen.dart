import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import '../models/tool_contract.dart';
import '../core/history_service.dart';
import '../services/ad_service.dart';
import '../services/offline_tts_service.dart';
import '../l10n/l10n.dart';

const _kBg = Color(0xFF0D1117);
const _kAppBar = Color(0xFF161B22);
const _kCardBg = Color(0xFF161B22);
const _kBorder = Color(0xFF30363D);
const _kAccent = Color(0xFF58A6FF);
const _kGreen = Color(0xFF238636);
const _kMuted = Color(0xFF8B949E);

typedef SynthesizeSpeechFn = Future<String> Function({
  required String text,
  required VoiceInfo voice,
  required double speed,
  void Function(String status)? onProgress,
});

class ToolRunScreen extends StatefulWidget {
  final ToolContract tool;
  final ToolVariant variant;
  final Map<String, dynamic> params;
  final SynthesizeSpeechFn? synthesizeOverride;

  const ToolRunScreen({
    super.key,
    required this.tool,
    required this.variant,
    required this.params,
    this.synthesizeOverride,
  });

  @override
  State<ToolRunScreen> createState() => _ToolRunScreenState();
}

class _ToolRunScreenState extends State<ToolRunScreen> {
  final _ttsService = OfflineTtsService();
  final _history = HistoryService();
  final _player = AudioPlayer();
  final _textController = TextEditingController();

  late VoiceInfo _selectedVoice;
  double _speed = 1.0;

  bool _loading = false;
  String _progressText = '';
  String? _errorMessage;

  String? _outputPath;
  int? _outputSize;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();

    // Select voice according to variant or default to first
    final variantVoiceId = widget.params['voice'] ?? widget.variant.defaultParams['voice'];
    if (variantVoiceId != null) {
      _selectedVoice = _ttsService.voiceForId(variantVoiceId.toString());
    } else {
      _selectedVoice = OfflineTtsService.supportedVoices.first;
    }

    // Default sample text if empty
    _textController.text = _getDefaultTextForVoice(_selectedVoice);

    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state == PlayerState.playing);
      }
    });

    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });

    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });

    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      }
    });
  }

  String _getDefaultTextForVoice(VoiceInfo voice) {
    if (voice.languageCode.startsWith('tr')) {
      return 'Merhaba! Voice Studio ile çevrimdışı ses sentezleme tamamen hazır.';
    } else if (voice.languageCode.startsWith('de')) {
      return 'Hallo! Die Offline-Sprachsynthese mit Voice Studio ist bereit.';
    } else {
      return 'Hello! Offline speech synthesis with Voice Studio is ready.';
    }
  }

  bool _isDefaultText(String text) {
    final trimmed = text.trim();
    return trimmed == 'Merhaba! Voice Studio ile çevrimdışı ses sentezleme tamamen hazır.' ||
        trimmed == 'Hallo! Die Offline-Sprachsynthese mit Voice Studio ist bereit.' ||
        trimmed == 'Hello! Offline speech synthesis with Voice Studio is ready.' ||
        trimmed.isEmpty;
  }

  @override
  void dispose() {
    _player.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _generateAudio() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = L10n.currentLocale == 'tr'
            ? 'Lütfen seslendirmek istediğiniz bir metin girin.'
            : 'Please enter the text you want to synthesize.';
      });
      return;
    }

    // Stop existing audio if playing
    if (_isPlaying) {
      await _player.stop();
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
      _progressText = L10n.currentLocale == 'tr'
          ? 'Model hazırlanıyor...'
          : 'Preparing model...';
    });

    try {
      final synthesize = widget.synthesizeOverride ?? _ttsService.synthesize;
      final wavPath = await synthesize(
        text: text,
        voice: _selectedVoice,
        speed: _speed,
        onProgress: (status) {
          if (mounted) {
            setState(() => _progressText = status);
          }
        },
      );

      final file = File(wavPath);
      final size = await file.length();

      if (!mounted) return;
      setState(() {
        _outputPath = wavPath;
        _outputSize = size;
        _progressText = '';
        _loading = false;
      });

      // Add to history
      await _history.addEntry(HistoryEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        toolId: widget.tool.id,
        variantId: _selectedVoice.id,
        inputLabel: text.length > 50 ? '${text.substring(0, 50)}...' : text,
        outputLabel: wavPath.split(Platform.pathSeparator).last,
        params: {'voice': _selectedVoice.id, 'speed': _speed},
        filePath: wavPath,
        fileSize: size,
      ));

      AdService.recordTaskCompleted();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _progressText = '';
          _errorMessage = L10n.currentLocale == 'tr'
              ? 'Ses sentezlenirken bir hata oluştu: ${e.toString()}'
              : 'Error synthesizing speech: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _startNewSynthesis() async {
    if (_loading || _outputPath == null) return;
    if (_isPlaying) {
      await _player.stop();
    }
    if (!mounted) return;
    setState(() {
      _outputPath = null;
      _outputSize = null;
      _isPlaying = false;
      _duration = Duration.zero;
      _position = Duration.zero;
      _progressText = '';
      _errorMessage = null;
      _textController.clear();
    });
    await AdService.showInterstitialAtNaturalBreak();
  }

  Future<void> _togglePlay() async {
    if (_outputPath == null) return;
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play(DeviceFileSource(_outputPath!));
    }
  }

  Future<void> _shareFile() async {
    if (_outputPath == null) return;
    final xFile = XFile(_outputPath!, mimeType: 'audio/wav', name: 'audio.wav');
    await SharePlus.instance.share(ShareParams(files: [xFile], text: 'Voice Studio AI'));
  }

  Future<void> _copyPath() async {
    if (_outputPath == null) return;
    await Clipboard.setData(ClipboardData(text: _outputPath!));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            L10n.currentLocale == 'tr'
                ? 'Dosya yolu panoya kopyalandı'
                : 'File path copied to clipboard',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTr = L10n.currentLocale == 'tr';

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kAppBar,
        elevation: 0,
        title: Text(
          isTr ? 'Çevrimdışı Ses Stüdyosu' : 'Offline Voice Studio',
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge showing 100% Offline
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _kGreen.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kGreen.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.offline_bolt, color: Colors.greenAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    isTr ? 'Tamamen Çevrimdışı (Cihaz Üzerinde)' : '100% Offline (On-Device)',
                    style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Text input label
            Text(
              isTr ? 'Seslendirilecek Metin' : 'Text to Synthesize',
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Text Field
            Container(
              decoration: BoxDecoration(
                color: _kCardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kBorder),
              ),
              child: TextField(
                controller: _textController,
                maxLines: 5,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(14),
                  hintText: isTr ? 'Metni buraya girin...' : 'Type text here...',
                  hintStyle: const TextStyle(color: _kMuted),
                  suffixIcon: _textController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: _kMuted, size: 20),
                          tooltip: isTr ? 'Metni temizle' : 'Clear text',
                          onPressed: () {
                            setState(() {
                              _textController.clear();
                            });
                          },
                        )
                      : null,
                ),
                onChanged: (_) {
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: 16),

            // Voice Picker
            Text(
              isTr ? 'Ses Seçimi' : 'Voice Selection',
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _kCardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<VoiceInfo>(
                  value: _selectedVoice,
                  isExpanded: true,
                  dropdownColor: _kCardBg,
                  icon: const Icon(Icons.arrow_drop_down, color: _kAccent),
                  items: OfflineTtsService.supportedVoices.map((v) {
                    final langName = isTr ? v.languageNameTr : v.languageNameEn;
                    final genderLabel = isTr ? (v.gender == 'Male' ? 'Erkek' : 'Kadın') : v.gender;
                    return DropdownMenuItem<VoiceInfo>(
                      value: v,
                      child: Row(
                        children: [
                          Icon(
                            v.gender == 'Male' ? Icons.male : Icons.female,
                            color: _kAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '$langName - ${v.name} ($genderLabel)',
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: _loading
                      ? null
                      : (newVoice) {
                          if (newVoice != null) {
                            setState(() {
                              _selectedVoice = newVoice;
                              if (_isDefaultText(_textController.text)) {
                                _textController.text = _getDefaultTextForVoice(newVoice);
                                _textController.selection = TextSelection.fromPosition(
                                  TextPosition(offset: _textController.text.length),
                                );
                              }
                            });
                          }
                        },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Speed Slider
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isTr ? 'Konuşma Hızı' : 'Speech Speed',
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_speed.toStringAsFixed(2)}x',
                  style: const TextStyle(color: _kAccent, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: _kAccent,
                inactiveTrackColor: _kBorder,
                thumbColor: _kAccent,
                overlayColor: _kAccent.withValues(alpha: 0.2),
              ),
              child: Slider(
                value: _speed,
                min: 0.5,
                max: 2.0,
                divisions: 15,
                onChanged: _loading ? null : (v) => setState(() => _speed = v),
              ),
            ),
            const SizedBox(height: 12),

            // Generate Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _generateAudio,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.record_voice_over, color: Colors.white),
                label: Text(
                  _loading
                      ? (isTr ? 'Sentezleniyor...' : 'Synthesizing...')
                      : (isTr ? 'Ses Üret' : 'Generate Voice'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _kGreen.withValues(alpha: 0.4),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            // Progress / Status Message
            if (_progressText.isNotEmpty) ...[
              const SizedBox(height: 12),
              Center(
                child: Text(
                  _progressText,
                  style: const TextStyle(color: _kMuted, fontSize: 13),
                ),
              ),
            ],

            // Error Message
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Result Player & Actions
            if (_outputPath != null) ...[
              const SizedBox(height: 24),
              Text(
                isTr ? 'Üretilen Ses (WAV)' : 'Generated Audio (WAV)',
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _kCardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _kBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          iconSize: 48,
                          onPressed: _togglePlay,
                          icon: Icon(
                            _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                            color: _kAccent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _outputPath!.split(Platform.pathSeparator).last,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${((_outputSize ?? 0) / 1024).toStringAsFixed(1)} KB • 16-bit PCM WAV',
                                style: const TextStyle(color: _kMuted, fontSize: 12),
                              ),
                              if (_duration > Duration.zero) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${_position.inSeconds}s / ${_duration.inSeconds}s',
                                  style: const TextStyle(color: _kAccent, fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: _kBorder, height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _shareFile,
                            icon: const Icon(Icons.share, size: 18),
                            label: Text(isTr ? 'Paylaş' : 'Share'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: _kBorder),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _copyPath,
                            icon: const Icon(Icons.copy, size: 18),
                            label: Text(isTr ? 'Yolu Kopyala' : 'Copy Path'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _kAccent,
                              side: const BorderSide(color: _kBorder),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('new_synthesis_button'),
                  onPressed: _loading ? null : _startNewSynthesis,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(isTr ? 'Yeni Seslendirme' : 'New Synthesis'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: _kBorder),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
