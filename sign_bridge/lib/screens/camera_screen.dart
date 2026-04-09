import 'dart:math';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hand_landmarker/hand_landmarker.dart';

// ══════════════════════════════════════════════════════════
// MOTION TRACKER
// ══════════════════════════════════════════════════════════

class _PalmPt {
  final double x, y;
  final int ms;
  const _PalmPt(this.x, this.y, this.ms);
}

enum _MDir { none, left, right, up, down, wave }

class _MResult {
  final _MDir dir;
  final double speed;
  const _MResult(this.dir, this.speed);
  static const none = _MResult(_MDir.none, 0);
}

class _MotionTracker {
  static const _max = 22;
  final _hist = <_PalmPt>[];

  void add(List<Landmark> lm, int nowMs) {
    final x = (lm[0].x + lm[9].x) / 2;
    final y = (lm[0].y + lm[9].y) / 2;
    _hist.add(_PalmPt(x, y, nowMs));
    if (_hist.length > _max) _hist.removeAt(0);
  }

  void reset() => _hist.clear();

  _MResult analyze() {
    if (_hist.length < 6) return _MResult.none;
    final span = _hist.last.ms - _hist.first.ms;
    if (span > 1600 || span < 150) return _MResult.none;

    // Wave: oscillation on X axis
    int changes = 0;
    double prev = 0;
    for (int i = 1; i < _hist.length; i++) {
      final dx = _hist[i].x - _hist[i - 1].x;
      if (dx.abs() > 0.008 && prev != 0 && dx.sign != prev.sign) changes++;
      if (dx.abs() > 0.004) prev = dx;
    }
    if (changes >= 3) {
      return _MResult(_MDir.wave, (changes / 6.0).clamp(0.0, 1.0));
    }

    final dx = _hist.last.x - _hist.first.x;
    final dy = _hist.last.y - _hist.first.y;
    final dist = sqrt(dx * dx + dy * dy);
    if (dist < 0.07) return _MResult.none;

    final speed = (dist / 0.2).clamp(0.0, 1.0);
    if (dx.abs() > dy.abs()) {
      return _MResult(dx > 0 ? _MDir.right : _MDir.left, speed);
    } else {
      return _MResult(dy > 0 ? _MDir.down : _MDir.up, speed);
    }
  }
}

// ══════════════════════════════════════════════════════════
// VOTE BUFFER  (majority filter — anti-flicker)
// ══════════════════════════════════════════════════════════

class _VoteBuffer {
  final int size;
  final _buf = <String>[];
  _VoteBuffer(this.size);

  void add(String v) {
    _buf.add(v);
    if (_buf.length > size) _buf.removeAt(0);
  }

  String majority() {
    if (_buf.isEmpty) return '';
    final counts = <String, int>{};
    for (final v in _buf) counts[v] = (counts[v] ?? 0) + 1;
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  void reset() => _buf.clear();
}

// ══════════════════════════════════════════════════════════
// CAMERA SCREEN
// ══════════════════════════════════════════════════════════

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  HandLandmarkerPlugin? _plugin;
  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;
  bool _isFront = true;
  bool _showSettings = false;
  final double _fontSize = 20;
  String _sentence = '';
  String _currentSign = '';
  double _confidence = 0;
  bool _handDetected = false;
  bool _isDetecting = false;

  // ValueNotifiers — overlay updates WITHOUT triggering full rebuild
  final _handsNotifier    = ValueNotifier<List<Hand>>([]);
  final _progressNotifier = ValueNotifier<double>(0.0);

  // Smoothing & commit
  int?      _lastProcessTime;
  String    _lastCommittedSign = '';
  int       _sameSignCount = 0;
  static const _commitThreshold = 10; // 10 × 150ms ≈ 1.5 s
  DateTime? _lastHandSeen;

  // Motion + vote
  final _motion = _MotionTracker();
  final _vote   = _VoteBuffer(5);

  // Pinch control
  bool      _wasPinching     = false;
  int       _doublePinchCount = 0;
  DateTime? _lastPinchTime;

  // ── LIFECYCLE ──────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initTts();
    _initialize();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _plugin = null;
    _tts.stop();
    _handsNotifier.dispose();
    _progressNotifier.dispose();
    super.dispose();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
  }

  Future<void> _initialize({bool front = true}) async {
    try {
      _isInitialized = false;
      if (_controller != null) {
        await _controller!.stopImageStream();
        await _controller!.dispose();
        _controller = null;
      }
      _plugin = null;

      final cameras = await availableCameras();
      final camera = cameras.firstWhere(
        (c) => front
            ? c.lensDirection == CameraLensDirection.front
            : c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _plugin = HandLandmarkerPlugin.create(
        numHands: 2,
        minHandDetectionConfidence: 0.5,
        delegate: HandLandmarkerDelegate.cpu,
      );

      _controller = CameraController(
        camera,
        ResolutionPreset.low,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isFront = front;
          _isInitialized = true;
        });
        await _controller!.startImageStream(_processFrame);
      }
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  // ── FEATURE HELPERS ────────────────────────────────────

  static double _dist(Landmark a, Landmark b) =>
      sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));

  static double _palmSz(List<Landmark> lm) =>
      _dist(lm[0], lm[9]).clamp(0.01, double.infinity);

  static double _nd(List<Landmark> lm, int a, int b) =>
      _dist(lm[a], lm[b]) / _palmSz(lm);

  // Finger extended: tip further from wrist than MCP × factor
  static bool _ext(List<Landmark> lm, int mcp, int tip,
      [double factor = 1.2]) =>
      _dist(lm[0], lm[tip]) > _dist(lm[0], lm[mcp]) * factor;

  List<bool> _fingers(List<Landmark> lm) => [
        _nd(lm, 4, 17) > 0.55, // thumb: far from pinky MCP
        _ext(lm, 5, 8),         // index
        _ext(lm, 9, 12),        // middle
        _ext(lm, 13, 16),       // ring
        _ext(lm, 17, 20),       // pinky
      ];

  // ── CLASSIFIER ─────────────────────────────────────────

  Map<String, dynamic> _classifySign(
    List<Landmark> lm,
    _MResult motion,
    List<Hand> allHands,
  ) {
    final f     = _fingers(lm);
    final th    = f[0]; // thumb
    final idx   = f[1]; // index
    final mid   = f[2]; // middle
    final rng   = f[3]; // ring
    final pnk   = f[4]; // pinky
    final n     = f.where((x) => x).length;
    final palmY = (lm[0].y + lm[9].y) / 2;

    // ─── DYNAMIC GESTURES ───────────────────────────────

    // HALO: tangan terbuka + gelombang
    if (n >= 4 && motion.dir == _MDir.wave) {
      return {'sign': 'Halo', 'confidence': 0.90};
    }

    // ISYARAT: V-sign + gelombang kiri-kanan
    if (idx && mid && !rng && !pnk && motion.dir == _MDir.wave) {
      return {'sign': 'Isyarat', 'confidence': 0.87};
    }

    // BERHASIL: jempol ke atas + gerak naik
    if (th && !idx && !mid && !rng && !pnk &&
        motion.dir == _MDir.up && motion.speed > 0.3) {
      return {'sign': 'Berhasil', 'confidence': 0.88};
    }

    // PENERJEMAH: 5 jari terbuka + geser lambat kiri/kanan
    if (n == 5 &&
        (motion.dir == _MDir.left || motion.dir == _MDir.right) &&
        motion.speed < 0.55) {
      return {'sign': 'Penerjemah', 'confidence': 0.82};
    }

    // MEMBUAT: kepalan + gerak horizontal
    if (n == 0 &&
        (motion.dir == _MDir.left || motion.dir == _MDir.right) &&
        motion.speed > 0.3) {
      return {'sign': 'Membuat', 'confidence': 0.83};
    }

    // ─── 2-TANGAN ───────────────────────────────────────

    if (allHands.length >= 2) {
      final lm2   = allHands[1].landmarks;
      final f2    = _fingers(lm2);
      final n2    = f2.where((x) => x).length;
      final wDist = _dist(lm[0], lm2[0]);

      // BERSAMA: kedua tangan dekat + terbuka
      if (wDist < 0.25 && n >= 3 && n2 >= 3) {
        return {'sign': 'Bersama', 'confidence': 0.82};
      }
      // MEMBUAT (variasi kepalan ganda)
      if (n == 0 && n2 == 0 && wDist < 0.4) {
        return {'sign': 'Membuat', 'confidence': 0.80};
      }
    }

    // ─── STATIC GESTURES ────────────────────────────────

    // TULI: telunjuk saja, sangat tinggi (setinggi telinga)
    if (idx && !mid && !rng && !pnk && palmY < 0.28) {
      return {'sign': 'Tuli', 'confidence': 0.85};
    }

    // KAMI: telunjuk saja, tinggi (setinggi dada/bahu)
    if (idx && !mid && !rng && !pnk && palmY >= 0.28 && palmY < 0.50) {
      return {'sign': 'Kami', 'confidence': 0.86};
    }

    // UNTUK: telunjuk saja, posisi sedang-rendah (menunjuk ke depan)
    if (idx && !mid && !rng && !pnk && palmY >= 0.50) {
      return {'sign': 'Untuk', 'confidence': 0.85};
    }

    // BISU: telunjuk + tengah tertutup, posisi tinggi (dekat mulut)
    if (idx && mid && !rng && !pnk && !th && palmY < 0.38) {
      return {'sign': 'Bisu', 'confidence': 0.83};
    }

    // HADIR: V-sign biasa (posisi sedang)
    if (idx && mid && !rng && !pnk && palmY >= 0.38) {
      return {'sign': 'Hadir', 'confidence': 0.88};
    }

    // BAHASA: B-shape (4 jari lurus, jempol masuk)
    if (!th && idx && mid && rng && pnk) {
      return {'sign': 'Bahasa', 'confidence': 0.87};
    }

    // TEMAN: telunjuk + kelingking (±jempol)
    if (idx && !mid && !rng && pnk) {
      return {'sign': 'Teman', 'confidence': 0.84};
    }

    // APLIKASI: A-shape (jempol ke samping, jari lain tertutup)
    if (th && !idx && !mid && !rng && !pnk && _nd(lm, 4, 2) > 0.28) {
      return {'sign': 'Aplikasi', 'confidence': 0.83};
    }

    // HALO/SEMUA: 5 jari terbuka (static tanpa wave)
    if (n == 5) {
      return {'sign': 'Halo', 'confidence': 0.88};
    }

    // KALIAN: 4 jari rapat, jempol masuk (sudah ditangkap BAHASA)

    // DAN: kepalan (semua tutup, static)
    if (n == 0) {
      return {'sign': 'Dan', 'confidence': 0.85};
    }

    return {'sign': '', 'confidence': 0.0};
  }

  // ── PROCESS FRAME ──────────────────────────────────────

  void _processFrame(CameraImage image) {
    if (_isDetecting || !_isInitialized || _plugin == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_lastProcessTime ?? 0) < 150) return; // 150 ms throttle
    _isDetecting = true;
    _lastProcessTime = now;

    Future.microtask(() {
      try {
        final hands = _plugin!.detect(image, _isFront ? 270 : 90);

        // Overlay via ValueNotifier — TIDAK memanggil setState
        _handsNotifier.value = hands;

        String sign = '';
        double conf = 0;

        if (hands.isNotEmpty) {
          final lm     = hands.first.landmarks;
          final motion = _motion.analyze();
          _motion.add(lm, now);
          _checkPinch(lm);

          final res = _classifySign(lm, motion, hands);
          sign = res['sign'] as String;
          conf = res['confidence'] as double;
        }

        _vote.add(sign);
        final smoothed = _vote.majority();

        if (!mounted) return;

        final detected  = hands.isNotEmpty;
        final now2      = DateTime.now();

        // setState hanya jika ada perubahan status yang bermakna
        final statusChanged = detected != _handDetected ||
            (detected && smoothed != _currentSign);

        if (statusChanged) {
          setState(() {
            _handDetected = detected;
            _currentSign  = smoothed;
            _confidence   = conf;
            if (detected) _lastHandSeen = now2;
          });
        } else if (!detected &&
            _lastHandSeen != null &&
            now2.difference(_lastHandSeen!).inMilliseconds > 600 &&
            _currentSign.isNotEmpty) {
          setState(() {
            _handDetected = false;
            _currentSign  = '';
            _confidence   = 0;
            _sameSignCount = 0;
          });
          _motion.reset();
          _vote.reset();
        }

        // Auto-commit
        if (detected && smoothed.isNotEmpty && conf >= 0.8) {
          if (smoothed == _lastCommittedSign) {
            _sameSignCount = 0;
          } else {
            _sameSignCount++;
            _progressNotifier.value =
                (_sameSignCount / _commitThreshold).clamp(0.0, 1.0);
            if (_sameSignCount >= _commitThreshold) {
              setState(() => _sentence += '$smoothed ');
              _tts.speak(smoothed);
              _lastCommittedSign  = smoothed;
              _sameSignCount      = 0;
              _progressNotifier.value = 0;
              _motion.reset();
            }
          }
        } else {
          if (smoothed != _lastCommittedSign) _sameSignCount = 0;
        }
      } catch (e) {
        debugPrint('Processing error: $e');
      }
      _isDetecting = false;
    });
  }

  // ── PINCH ──────────────────────────────────────────────

  void _checkPinch(List<Landmark> lm) {
    final pinching = _nd(lm, 4, 8) < 0.30;
    if (pinching && !_wasPinching) {
      final now = DateTime.now();
      if (_lastPinchTime != null &&
          now.difference(_lastPinchTime!).inMilliseconds < 700) {
        _doublePinchCount++;
        if (_doublePinchCount >= 2) {
          _doublePinchCount = 0;
          _clearSentence();
          _tts.stop();
        }
      } else {
        _doublePinchCount = 1;
        if (mounted && _sentence.isNotEmpty && !_sentence.endsWith(' ')) {
          setState(() => _sentence += ' ');
        }
      }
      _lastPinchTime = now;
    }
    _wasPinching = pinching;
  }

  void _clearSentence() => setState(() {
        _sentence           = '';
        _currentSign        = '';
        _confidence         = 0;
        _sameSignCount      = 0;
        _wasPinching        = false;
        _lastCommittedSign  = '';
        _progressNotifier.value = 0;
        _motion.reset();
        _vote.reset();
      });

  // ── BUILD ──────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _controller == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.blue)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // RepaintBoundary: camera preview tidak ikut repaint saat setState
          RepaintBoundary(child: CameraPreview(_controller!)),

          // Overlay via ValueListenableBuilder — tidak trigger full rebuild
          ValueListenableBuilder<List<Hand>>(
            valueListenable: _handsNotifier,
            builder: (_, hands, __) {
              if (hands.isEmpty) return const SizedBox.shrink();
              return ValueListenableBuilder<double>(
                valueListenable: _progressNotifier,
                builder: (_, progress, __) => CustomPaint(
                  painter: HandOverlayPainter(
                    hands: hands,
                    progress: progress,
                    sign: _currentSign,
                    isFront: _isFront,
                  ),
                ),
              );
            },
          ),

          _buildHeaderComponents(),
          _buildBottomTextOutput(),
          if (_showSettings) _buildSettingsMenu(),
        ],
      ),
    );
  }

  // ── UI COMPONENTS ──────────────────────────────────────

  Widget _buildHeaderComponents() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _circleBtn(Icons.arrow_back, () => Navigator.pop(context)),
              _circleBtn(
                Icons.settings,
                () => setState(() => _showSettings = !_showSettings),
                active: _showSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomTextOutput() {
    return Positioned(
      bottom: 24,
      left: 16,
      right: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _handDetected
                      ? (_currentSign.isNotEmpty ? Colors.green : Colors.yellow)
                      : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _handDetected
                    ? (_currentSign.isNotEmpty
                        ? 'Mendeteksi: $_currentSign (${(_confidence * 100).toStringAsFixed(0)}%)'
                        : 'Tangan terdeteksi...')
                    : 'Arahkan tangan ke kamera',
                style:
                    const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              _sentence.isEmpty ? 'Hasil terjemahan...' : _sentence,
              style: TextStyle(
                color: Colors.white,
                fontSize: _fontSize,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsMenu() {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => setState(() => _showSettings = false),
          child: Container(color: Colors.transparent),
        ),
        Positioned(
          top: 60,
          right: 12,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 210,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1928),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _menuItem(
                    Icons.flip_camera_ios,
                    'Ganti Kamera',
                    const Color(0xFF1A73E8),
                    () => _initialize(front: !_isFront),
                  ),
                  _menuItem(
                    Icons.volume_up,
                    'Suarakan Semua',
                    const Color(0xFF1A73E8),
                    () => _tts.speak(_sentence),
                  ),
                  _menuItem(
                    Icons.delete_outline,
                    'Hapus Kalimat',
                    const Color(0xFFE53935),
                    _clearSentence,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuItem(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        onTap();
        setState(() => _showSettings = false);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap,
      {bool active = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF1A73E8).withOpacity(0.4)
              : Colors.black45,
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? const Color(0xFF1A73E8) : Colors.white24,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
// HAND OVERLAY PAINTER
// ══════════════════════════════════════════════════════════

class HandOverlayPainter extends CustomPainter {
  final List<Hand> hands;
  final double progress;
  final String sign;
  final bool isFront;

  HandOverlayPainter({
    required this.hands,
    required this.progress,
    required this.sign,
    required this.isFront,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (hands.isEmpty) return;

    for (final hand in hands) {
      final lm = hand.landmarks;
      final w  = size.width;
      final h  = size.height;

      final points = lm.map((p) {
        final dx = isFront ? (1 - p.y) * w : p.y * w;
        final dy = (1 - p.x) * h;
        return Offset(dx, dy);
      }).toList();

      final dynamicColor =
          Color.lerp(Colors.orange, Colors.green, progress.clamp(0, 1)) ??
              Colors.orange;

      final linePaint = Paint()
        ..color = dynamicColor.withOpacity(0.45 + progress * 0.3)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      _drawConnections(canvas, points, linePaint);

      final dotPaint = Paint()
        ..color = dynamicColor
        ..style = PaintingStyle.fill;
      for (final p in points) {
        canvas.drawCircle(p, 4, dotPaint);
      }

      if (sign.isNotEmpty && points.length > 8) {
        final ringPaint = Paint()
          ..color = dynamicColor
          ..strokeWidth = 3.5
          ..style = PaintingStyle.stroke;
        canvas.drawArc(
          Rect.fromCircle(center: points[8], radius: 15),
          -pi / 2,
          2 * pi * progress,
          false,
          ringPaint,
        );
      }
    }
  }

  void _drawConnections(Canvas canvas, List<Offset> pts, Paint paint) {
    const conn = [
      [0, 1], [1, 2], [2, 3], [3, 4],
      [0, 5], [5, 6], [6, 7], [7, 8],
      [5, 9], [9, 10], [10, 11], [11, 12],
      [9, 13], [13, 14], [14, 15], [15, 16],
      [13, 17], [17, 18], [18, 19], [19, 20],
      [0, 17],
    ];
    for (final c in conn) {
      if (c[0] < pts.length && c[1] < pts.length) {
        canvas.drawLine(pts[c[0]], pts[c[1]], paint);
      }
    }
  }

  @override
  bool shouldRepaint(HandOverlayPainter old) =>
      old.progress != progress || old.sign != sign || old.hands != hands;
}
