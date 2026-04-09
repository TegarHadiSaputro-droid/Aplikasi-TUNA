import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/sign_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  final FlutterTts _tts = FlutterTts();
  List<CameraDescription> _cameras = [];
  bool _isFront = true;
  bool _showSettings = false;
  double _fontSize = 16;
  String _sentence = '';
  String _currentSign = '';
  double _confidence = 0;
  bool _handDetected = false;
  bool _isDetecting = false;
  int _sameSignCount = 0;
  String _lastCommittedSign = '';
  DateTime? _lastHandSeen;
  Map<String, dynamic>? _lastData;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _initTts();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.9);
    await _tts.setPitch(1.1);
  }

  Future<void> _initCamera({bool front = true}) async {
    _cameras = await availableCameras();
    CameraDescription selected = _cameras[0];
    for (var cam in _cameras) {
      if (front && cam.lensDirection == CameraLensDirection.front) {
        selected = cam; break;
      } else if (!front && cam.lensDirection == CameraLensDirection.back) {
        selected = cam; break;
      }
    }
    await _controller?.stopImageStream();
    await _controller?.dispose();
    _controller = CameraController(selected, ResolutionPreset.medium, enableAudio: false);
    await _controller!.initialize();
    if (mounted) setState(() { _isFront = front; });
    _startDetection();
  }

  Future<void> _switchCamera() async {
    await _initCamera(front: !_isFront);
  }

  void _startDetection() {
    _controller!.startImageStream((image) async {
      if (_isDetecting) return;
      _isDetecting = true;
      try {
        final result = await ApiService.detectFull(image);
        final sign = result['sign'] as String? ?? '';
        final confidence = (result['confidence'] as num?)?.toDouble() ?? 0.0;
        final handDetected = result['hand_detected'] as bool? ?? false;

        if (mounted) {
          setState(() {
            _handDetected = handDetected;
            _currentSign = sign;
            _confidence = confidence;
            _lastData = result;
          });
        }

        if (handDetected) {
          _lastHandSeen = DateTime.now();
          if (sign.isNotEmpty && confidence >= 0.85) {
            if (sign != _lastCommittedSign) {
              _sameSignCount++;
              if (_sameSignCount >= 3) {
                _sameSignCount = 0;
                _lastCommittedSign = sign;
                if (mounted) setState(() => _sentence += '$sign ');
                await _tts.speak(sign);
              }
            }
          }
        } else {
          if (_lastHandSeen != null) {
            final elapsed = DateTime.now().difference(_lastHandSeen!).inMilliseconds;
            if (elapsed > 800 && _lastCommittedSign.isNotEmpty) {
              _lastCommittedSign = '';
              _sameSignCount = 0;
              if (mounted) setState(() => _lastData = null);
            }
          }
        }
      } catch (_) {}
      _isDetecting = false;
    });
  }

  Color get _boxColor {
    if (_confidence >= 0.85) return const Color(0xFF4CAF50);
    if (_confidence >= 0.5) return const Color(0xFFFFB300);
    return const Color(0xFFE53935);
  }

  void _clearSentence() => setState(() {
    _sentence = ''; _currentSign = ''; _confidence = 0; _lastData = null;
  });

  void _speakAll() => _tts.speak(_sentence);

  @override
  void dispose() {
    _controller?.stopImageStream();
    _controller?.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1A73E8))),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_controller!),

          // Overlay kotak deteksi
          if (_lastData != null && _handDetected)
            Positioned.fill(
              child: CustomPaint(
                painter: HandOverlayPainter(
                  data: _lastData!,
                  color: _boxColor,
                  sign: _currentSign,
                  confidence: _confidence,
                ),
              ),
            ),

          // Gradient atas
          Positioned(top: 0, left: 0, right: 0, height: 120,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.black54, Colors.transparent],
                ),
              ),
            ),
          ),

          // Gradient bawah
          Positioned(bottom: 0, left: 0, right: 0, height: 180,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter, end: Alignment.topCenter,
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
            ),
          ),

          // Top bar
          Positioned(top: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _circleBtn(Icons.arrow_back, () => Navigator.pop(context)),
                    _circleBtn(Icons.settings,
                      () => setState(() => _showSettings = !_showSettings),
                      active: _showSettings),
                  ],
                ),
              ),
            ),
          ),

          // Settings
          if (_showSettings)
            Positioned(top: 60, right: 12,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 200,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F1928).withOpacity(0.97),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _menuItem(Icons.flip_camera_ios, 'Putar Kamera', const Color(0xFF1A73E8), () {
                        _switchCamera(); setState(() => _showSettings = false);
                      }),
                      _menuDivider(),
                      _menuItem(Icons.text_fields, 'Perbesar Teks', const Color(0xFF4CAF50), () {
                        setState(() {
                          _fontSize = _fontSize == 16 ? 20 : _fontSize == 20 ? 24 : 16;
                          _showSettings = false;
                        });
                      }),
                      _menuDivider(),
                      _menuItem(Icons.volume_up, 'Suarakan', const Color(0xFF1A73E8), () {
                        _speakAll(); setState(() => _showSettings = false);
                      }),
                      _menuDivider(),
                      _menuItem(Icons.delete_outline, 'Hapus Teks', const Color(0xFFE53935), () {
                        _clearSentence(); setState(() => _showSettings = false);
                      }),
                    ],
                  ),
                ),
              ),
            ),

          // Subtitle bawah
          Positioned(bottom: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(width: 6, height: 6,
                          decoration: BoxDecoration(
                            color: _handDetected ? const Color(0xFF4CAF50) : Colors.grey,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _handDetected ? 'Mendeteksi isyarat...' : 'Arahkan tangan ke kamera',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        _sentence.isEmpty ? 'Terjemahan isyarat muncul di sini...' : _sentence,
                        style: TextStyle(color: Colors.white, fontSize: _fontSize, height: 1.5),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (_showSettings)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showSettings = false),
                child: Container(color: Colors.transparent),
              ),
            ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap, {bool active = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1A73E8).withOpacity(0.4) : Colors.black45,
          shape: BoxShape.circle,
          border: Border.all(color: active ? const Color(0xFF1A73E8) : Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(width: 32, height: 32,
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _menuDivider() => Container(height: 0.5, color: Colors.white12, margin: const EdgeInsets.symmetric(horizontal: 8));
}

class HandOverlayPainter extends CustomPainter {
  final Map<String, dynamic> data;
  final Color color;
  final String sign;
  final double confidence;

  HandOverlayPainter({required this.data, required this.color, required this.sign, required this.confidence});

  @override
  void paint(Canvas canvas, Size size) {
    final bbox = data['bbox'];
    final landmarks = data['landmarks'] as List?;
    final imgW = (data['img_w'] as num?)?.toDouble() ?? 1;
    final imgH = (data['img_h'] as num?)?.toDouble() ?? 1;
    final scaleX = size.width / imgW;
    final scaleY = size.height / imgH;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    if (bbox != null) {
      final x = (bbox['x'] as num).toDouble() * scaleX;
      final y = (bbox['y'] as num).toDouble() * scaleY;
      final w = (bbox['w'] as num).toDouble() * scaleX;
      final h = (bbox['h'] as num).toDouble() * scaleY;

      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);

      const cl = 16.0;
      paint.strokeWidth = 3;
      // Pojok kiri atas
      canvas.drawLine(Offset(x, y+cl), Offset(x, y), paint);
      canvas.drawLine(Offset(x, y), Offset(x+cl, y), paint);
      // Pojok kanan atas
      canvas.drawLine(Offset(x+w-cl, y), Offset(x+w, y), paint);
      canvas.drawLine(Offset(x+w, y), Offset(x+w, y+cl), paint);
      // Pojok kiri bawah
      canvas.drawLine(Offset(x, y+h-cl), Offset(x, y+h), paint);
      canvas.drawLine(Offset(x, y+h), Offset(x+cl, y+h), paint);
      // Pojok kanan bawah
      canvas.drawLine(Offset(x+w-cl, y+h), Offset(x+w, y+h), paint);
      canvas.drawLine(Offset(x+w, y+h), Offset(x+w, y+h-cl), paint);

      if (sign.isNotEmpty) {
        final pct = (confidence * 100).toInt();
        final label = '$sign • $pct%';
        final tp = TextPainter(
          text: TextSpan(text: label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr,
        )..layout();
        final lw = tp.width + 16;
        final lx = x + w/2 - lw/2;
        final ly = y - 28;
        final bgPaint = Paint()..color = color;
        final rrect = RRect.fromRectAndRadius(Rect.fromLTWH(lx, ly, lw, 22), const Radius.circular(6));
        canvas.drawRRect(rrect, bgPaint);
        tp.paint(canvas, Offset(lx + 8, ly + 4));
      }
    }

    if (landmarks != null) {
      final dotPaint = Paint()..color = color..style = PaintingStyle.fill;
      for (final lm in landmarks) {
        final lx = (lm['x'] as num).toDouble() * scaleX;
        final ly = (lm['y'] as num).toDouble() * scaleY;
        canvas.drawCircle(Offset(lx, ly), 3, dotPaint);
      }

      final linePaint = Paint()..color = color.withOpacity(0.4)..strokeWidth = 1;
      final connections = [
        [0,1],[1,2],[2,3],[3,4],
        [0,5],[5,6],[6,7],[7,8],
        [0,9],[9,10],[10,11],[11,12],
        [0,13],[13,14],[14,15],[15,16],
        [0,17],[17,18],[18,19],[19,20],
        [5,9],[9,13],[13,17],
      ];
      for (final conn in connections) {
        if (conn[0] < landmarks.length && conn[1] < landmarks.length) {
          final a = landmarks[conn[0]];
          final b = landmarks[conn[1]];
          canvas.drawLine(
            Offset((a['x'] as num).toDouble()*scaleX, (a['y'] as num).toDouble()*scaleY),
            Offset((b['x'] as num).toDouble()*scaleX, (b['y'] as num).toDouble()*scaleY),
            linePaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(HandOverlayPainter old) => true;
}