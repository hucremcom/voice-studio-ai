import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/l10n.dart';

class FirstRunTour extends StatefulWidget {
  final VoidCallback onFinish;

  const FirstRunTour({super.key, required this.onFinish});

  static const String _prefKey = 'has_seen_first_run_tour_v1';

  static Future<bool> shouldShow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool(_prefKey) ?? false);
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, true);
    } catch (_) {}
  }

  static Future<void> show(BuildContext context, {bool force = false}) async {
    if (!force) {
      final needed = await shouldShow();
      if (!needed) return;
    }
    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF30363D)),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: FirstRunTour(
          onFinish: () {
            markSeen();
            Navigator.of(ctx).pop();
          },
        ),
      ),
    );
  }

  @override
  State<FirstRunTour> createState() => _FirstRunTourState();
}

class _FirstRunTourState extends State<FirstRunTour> {
  int _currentStep = 0;

  final List<_TourStepData> _steps = const [
    _TourStepData(
      icon: Icons.grid_view_rounded,
      titleEn: '1. Pick a Tool',
      titleTr: '1. Bir Araç Seçin',
      descEn: 'Browse the tools list and tap any tool to open it.',
      descTr: 'Listeden yapmak istediğiniz işlemi seçip araca dokunun.',
    ),
    _TourStepData(
      icon: Icons.edit_note_rounded,
      titleEn: '2. Provide Input',
      titleTr: '2. Bilgilerinizi Girin',
      descEn: 'Type or paste your text, adjust options, and tap Start.',
      descTr: 'Metninizi girin, ayarları seçin ve Başlat\'a dokunun.',
    ),
    _TourStepData(
      icon: Icons.check_circle_outline_rounded,
      titleEn: '3. Get Results',
      titleTr: '3. Sonucunuzu Alın',
      descEn: 'View your output instantly to copy, save, or share.',
      descTr: 'Sonucunuzu anında görün; tek dokunuşla kopyalayın veya kaydedin.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isTr = L10n.currentLocale == 'tr';
    final step = _steps[_currentStep];
    final isLast = _currentStep == _steps.length - 1;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF30363D)),
                ),
                child: Text(
                  '${_currentStep + 1} / ${_steps.length}',
                  style: const TextStyle(color: Color(0xFF58A6FF), fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: widget.onFinish,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  isTr ? 'Atla' : 'Skip',
                  style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFF1F2937),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF58A6FF).withValues(alpha: 0.3)),
            ),
            child: Icon(step.icon, color: const Color(0xFF58A6FF), size: 36),
          ),
          const SizedBox(height: 20),
          Text(
            isTr ? step.titleTr : step.titleEn,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            isTr ? step.descTr : step.descEn,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_steps.length, (i) {
              final active = i == _currentStep;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF58A6FF) : const Color(0xFF30363D),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              if (_currentStep > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _currentStep--),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF30363D)),
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(isTr ? 'Geri' : 'Back', style: const TextStyle(fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    if (isLast) {
                      widget.onFinish();
                    } else {
                      setState(() => _currentStep++);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF58A6FF),
                    foregroundColor: Colors.black,
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    isLast ? (isTr ? 'Anladım' : 'Got it') : (isTr ? 'Sonraki' : 'Next'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TourStepData {
  final IconData icon;
  final String titleEn;
  final String titleTr;
  final String descEn;
  final String descTr;

  const _TourStepData({
    required this.icon,
    required this.titleEn,
    required this.titleTr,
    required this.descEn,
    required this.descTr,
  });
}
