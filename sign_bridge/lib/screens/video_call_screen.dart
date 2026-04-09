import 'dart:async';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hand_landmarker/hand_landmarker.dart';

// ══════════════════════════════════════════════════════════
// Motion Tracker (sama seperti camera_screen)
// ══════════════════════════════════════════════════════════

class _PalmPt { final double x, y; final int ms; const _PalmPt(this.x, this.y, this.ms); }
enum _MDir { none, left, right, up, down, wave }
class _MResult {
  final _MDir dir; final double speed;
  const _MResult(this.dir, this.speed);
  static const none = _MResult(_MDir.none, 0);
}

class _MotionTracker {
  static const _max = 22;
  final _hist = <_PalmPt>[];
  void add(List<Landmark> lm, int ms) {
    _hist.add(_PalmPt((lm[0].x + lm[9].x) / 2, (lm[0].y + lm[9].y) / 2, ms));
    if (_hist.length > _max) _hist.removeAt(0);
  }
  void reset() => _hist.clear();
  _MResult analyze() {
    if (_hist.length < 6) return _MResult.none;
    final span = _hist.last.ms - _hist.first.ms;
    if (span > 1600 || span < 150) return _MResult.none;
    int ch = 0; double prev = 0;
    for (int i = 1; i < _hist.length; i++) {
      final dx = _hist[i].x - _hist[i - 1].x;
      if (dx.abs() > 0.008 && prev != 0 && dx.sign != prev.sign) ch++;
      if (dx.abs() > 0.004) prev = dx;
    }
    if (ch >= 3) return _MResult(_MDir.wave, (ch / 6.0).clamp(0.0, 1.0));
    final dx = _hist.last.x - _hist.first.x;
    final dy = _hist.last.y - _hist.first.y;
    final dist = sqrt(dx * dx + dy * dy);
    if (dist < 0.07) return _MResult.none;
    final speed = (dist / 0.2).clamp(0.0, 1.0);
    if (dx.abs() > dy.abs()) return _MResult(dx > 0 ? _MDir.right : _MDir.left, speed);
    return _MResult(dy > 0 ? _MDir.down : _MDir.up, speed);
  }
}

class _VoteBuffer {
  final int size; final _buf = <String>[];
  _VoteBuffer(this.size);
  void add(String v) { _buf.add(v); if (_buf.length > size) _buf.removeAt(0); }
  String majority() {
    if (_buf.isEmpty) return '';
    final c = <String, int>{};
    for (final v in _buf) c[v] = (c[v] ?? 0) + 1;
    return c.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }
  void reset() => _buf.clear();
}

// ══════════════════════════════════════════════════════════
// VIDEO CALL SCREEN
// ══════════════════════════════════════════════════════════

class VideoCallScreen extends StatefulWidget {
  final String contactName;
  final String avatarLabel;
  final Color avatarColor;
  final bool isIncoming;

  const VideoCallScreen({
    super.key,
    required this.contactName,
    required this.avatarLabel,
    required this.avatarColor,
    this.isIncoming = false,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen>
    with TickerProviderStateMixin {

  // ── Camera & Detection ──────────────────────────────────
  CameraController? _camCtrl;
  HandLandmarkerPlugin? _plugin;
  bool _camReady = false;
  bool _isFront = true;
  bool _isDetecting = false;
  int? _lastProcMs;
  final _handsNotifier = ValueNotifier<List<Hand>>([]);
  final _motion = _MotionTracker();
  final _vote = _VoteBuffer(5);

  // ── Call State ──────────────────────────────────────────
  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _isSpeaker = true;
  bool _showSubtitle = true;
  bool _isConnected = false;
  bool _isConnecting = true;

  // ── Sign Detection ──────────────────────────────────────
  String _detectedSign = '';
  double _confidence = 0;
  int _sameSignCount = 0;
  String _lastCommittedSign = '';
  static const _commitThreshold = 8;
  final _progressNotifier = ValueNotifier<double>(0.0);
  String _mySignSentence = ''; // kalimat isyarat yang sudah di-commit
  final List<String> _remoteSignLog = []; // log tanggapan terkaan dari remote

  // ── TTS ─────────────────────────────────────────────────
  final _tts = FlutterTts();

  // ── Duration ────────────────────────────────────────────
  Duration _callDur = Duration.zero;
  Timer? _durTimer;
  Timer? _connectTimer;

  // ── PiP drag ────────────────────────────────────────────
  late Offset _pipPos;
  bool _pipInit = false;

  // ── Remote sign simulation ───────────────────────────────
  Timer? _remoteSignTimer;
  String _remoteSign = '';
  final _remoteSigns = [
    'Halo', 'Kami', 'Untuk', 'Bahasa', 'Isyarat',
    'Tuli', 'Bisu', 'Teman', 'Berhasil', 'Dan',
  ];

  // ── Animations ───────────────────────────────────────────
  late AnimationController _ringCtrl;
  late AnimationController _ctrlFade;
  late Animation<double> _ctrlAnim;
  bool _ctrlVisible = true;
  Timer? _hideCtrlTimer;

  // ── Gradient ─────────────────────────────────────────────
  final _grads = [
    [const Color(0xFF0D1B4B), const Color(0xFF1A3A7A)],
    [const Color(0xFF0A1628), const Color(0xFF1E2D3D)],
    [const Color(0xFF0F2027), const Color(0xFF1B4079)],
  ];
  int _gradIdx = 0;
  Timer? _gradTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _ringCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

    _ctrlFade = AnimationController(vsync: this, duration: const Duration(milliseconds: 280), value: 1);
    _ctrlAnim = CurvedAnimation(parent: _ctrlFade, curve: Curves.easeInOut);

    _initTts();
    _initCamera();

    if (widget.isIncoming) {
      // Sudah panggilan masuk, user harus terima dulu
    } else {
      _connectTimer = Timer(const Duration(seconds: 2), _onConnected);
    }

    _gradTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _gradIdx = (_gradIdx + 1) % _grads.length);
    });

    _scheduleHideCtrl();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _ringCtrl.dispose();
    _ctrlFade.dispose();
    _camCtrl?.dispose();
    _plugin = null;
    _tts.stop();
    _durTimer?.cancel();
    _connectTimer?.cancel();
    _remoteSignTimer?.cancel();
    _hideCtrlTimer?.cancel();
    _gradTimer?.cancel();
    _handsNotifier.dispose();
    _progressNotifier.dispose();
    super.dispose();
  }

  // ── INIT ────────────────────────────────────────────────

  Future<void> _initTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
  }

  Future<void> _initCamera({bool front = true}) async {
    try {
      await _camCtrl?.stopImageStream();
      await _camCtrl?.dispose();
      _plugin = null;

      final cams = await availableCameras();
      final cam = cams.firstWhere(
        (c) => front
            ? c.lensDirection == CameraLensDirection.front
            : c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );

      _plugin = HandLandmarkerPlugin.create(
        numHands: 2,
        minHandDetectionConfidence: 0.5,
        delegate: HandLandmarkerDelegate.cpu,
      );

      _camCtrl = CameraController(cam, ResolutionPreset.low, enableAudio: false);
      await _camCtrl!.initialize();
      if (mounted) {
        setState(() { _isFront = front; _camReady = true; });
        await _camCtrl!.startImageStream(_processFrame);
      }
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  void _onConnected() {
    if (!mounted) return;
    setState(() { _isConnected = true; _isConnecting = false; });
    _durTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callDur += const Duration(seconds: 1));
    });
    // Simulasi remote sign setiap 6–10 detik
    _scheduleRemoteSign();
  }

  void _scheduleRemoteSign() {
    final delay = 5 + Random().nextInt(6);
    _remoteSignTimer?.cancel();
    _remoteSignTimer = Timer(Duration(seconds: delay), () {
      if (!mounted || !_isConnected) return;
      final sign = _remoteSigns[Random().nextInt(_remoteSigns.length)];
      setState(() {
        _remoteSign = sign;
        if (_remoteSignLog.length >= 5) _remoteSignLog.removeAt(0);
        _remoteSignLog.add('${widget.contactName.split(' ').first}: $sign');
      });
      // Auto-hilang setelah 3 detik
      Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _remoteSign = '');
        _scheduleRemoteSign();
      });
    });
  }

  // ── PROCESS FRAME ────────────────────────────────────────

  void _processFrame(CameraImage image) {
    if (_isDetecting || _plugin == null || _isCameraOff) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_lastProcMs ?? 0) < 150) return;
    _isDetecting = true;
    _lastProcMs = now;

    Future.microtask(() {
      try {
        final hands = _plugin!.detect(image, _isFront ? 270 : 90);
        _handsNotifier.value = hands;

        String sign = '';
        double conf = 0;

        if (hands.isNotEmpty) {
          final lm = hands.first.landmarks;
          _motion.add(lm, now);
          final motion = _motion.analyze();
          final res = _classifySign(lm, motion, hands);
          sign = res['sign'] as String;
          conf = res['confidence'] as double;
        }
        _vote.add(sign);
        final smoothed = _vote.majority();

        if (!mounted) return;

        if (smoothed != _detectedSign) {
          setState(() { _detectedSign = smoothed; _confidence = conf; });
        }

        // Auto-commit ke kalimat setelah threshold
        if (smoothed.isNotEmpty && conf >= 0.8) {
          if (smoothed != _lastCommittedSign) {
            _sameSignCount++;
            _progressNotifier.value = (_sameSignCount / _commitThreshold).clamp(0.0, 1.0);
            if (_sameSignCount >= _commitThreshold) {
              setState(() => _mySignSentence += '$smoothed ');
              _lastCommittedSign = smoothed;
              _sameSignCount = 0;
              _progressNotifier.value = 0;
              _motion.reset();
            }
          } else {
            _sameSignCount = 0;
          }
        } else {
          if (smoothed != _lastCommittedSign) _sameSignCount = 0;
        }
      } catch (_) {}
      _isDetecting = false;
    });
  }

  // ── CLASSIFIER (sama seperti camera_screen) ───────────────

  static double _dist(Landmark a, Landmark b) => sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));
  static double _palmSz(List<Landmark> lm) => _dist(lm[0], lm[9]).clamp(0.01, double.infinity);
  static double _nd(List<Landmark> lm, int a, int b) => _dist(lm[a], lm[b]) / _palmSz(lm);
  static bool _ext(List<Landmark> lm, int mcp, int tip, [double f = 1.2]) =>
      _dist(lm[0], lm[tip]) > _dist(lm[0], lm[mcp]) * f;

  List<bool> _fingers(List<Landmark> lm) => [
    _nd(lm, 4, 17) > 0.55, _ext(lm, 5, 8), _ext(lm, 9, 12), _ext(lm, 13, 16), _ext(lm, 17, 20),
  ];

  Map<String, dynamic> _classifySign(List<Landmark> lm, _MResult motion, List<Hand> all) {
    final f = _fingers(lm);
    final th = f[0]; final idx = f[1]; final mid = f[2]; final rng = f[3]; final pnk = f[4];
    final n = f.where((x) => x).length;
    final palmY = (lm[0].y + lm[9].y) / 2;

    if (n >= 4 && motion.dir == _MDir.wave) return {'sign': 'Halo', 'confidence': 0.90};
    if (idx && mid && !rng && !pnk && motion.dir == _MDir.wave) return {'sign': 'Isyarat', 'confidence': 0.87};
    if (th && !idx && !mid && !rng && !pnk && motion.dir == _MDir.up && motion.speed > 0.3) return {'sign': 'Berhasil', 'confidence': 0.88};
    if (n == 5 && (motion.dir == _MDir.left || motion.dir == _MDir.right) && motion.speed < 0.55) return {'sign': 'Penerjemah', 'confidence': 0.82};
    if (n == 0 && (motion.dir == _MDir.left || motion.dir == _MDir.right) && motion.speed > 0.3) return {'sign': 'Membuat', 'confidence': 0.83};
    if (all.length >= 2) {
      final lm2 = all[1].landmarks; final f2 = _fingers(lm2); final n2 = f2.where((x) => x).length;
      if (_dist(lm[0], lm2[0]) < 0.25 && n >= 3 && n2 >= 3) return {'sign': 'Bersama', 'confidence': 0.82};
    }
    if (idx && !mid && !rng && !pnk && palmY < 0.28) return {'sign': 'Tuli', 'confidence': 0.85};
    if (idx && !mid && !rng && !pnk && palmY >= 0.28 && palmY < 0.50) return {'sign': 'Kami', 'confidence': 0.86};
    if (idx && !mid && !rng && !pnk && palmY >= 0.50) return {'sign': 'Untuk', 'confidence': 0.85};
    if (idx && mid && !rng && !pnk && !th && palmY < 0.38) return {'sign': 'Bisu', 'confidence': 0.83};
    if (idx && mid && !rng && !pnk && palmY >= 0.38) return {'sign': 'Hadir', 'confidence': 0.88};
    if (!th && idx && mid && rng && pnk) return {'sign': 'Bahasa', 'confidence': 0.87};
    if (idx && !mid && !rng && pnk) return {'sign': 'Teman', 'confidence': 0.84};
    if (th && !idx && !mid && !rng && !pnk && _nd(lm, 4, 2) > 0.28) return {'sign': 'Aplikasi', 'confidence': 0.83};
    if (n == 5) return {'sign': 'Halo', 'confidence': 0.88};
    if (n == 0) return {'sign': 'Dan', 'confidence': 0.85};
    return {'sign': '', 'confidence': 0.0};
  }

  // ── CONTROLS ────────────────────────────────────────────

  void _scheduleHideCtrl() {
    _hideCtrlTimer?.cancel();
    _hideCtrlTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _isConnected) { _ctrlFade.reverse(); setState(() => _ctrlVisible = false); }
    });
  }

  void _onTapScreen() {
    _ctrlFade.forward();
    setState(() => _ctrlVisible = true);
    _scheduleHideCtrl();
  }

  String get _durStr {
    final m = _callDur.inMinutes.toString().padLeft(2, '0');
    final s = (_callDur.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    if (!_pipInit) {
      _pipPos = Offset(size.width - 116, 100);
      _pipInit = true;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _onTapScreen,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          children: [
            // ① Remote video (background penuh)
            _remoteVideo(size),

            // ② Vignette atas & bawah
            _vignette(),

            // ③ Header — fixed di atas dengan SafeArea
            if (_isConnected)
              Positioned(
                top: 0, left: 0, right: 0,
                child: FadeTransition(opacity: _ctrlAnim, child: SafeArea(child: _header())),
              ),

            // ④ Connecting
            if (_isConnecting) _connectingView(size),

            // ⑤ Remote sign bubble (isyarat dari partner)
            if (_isConnected && _remoteSign.isNotEmpty)
              Positioned(
                bottom: 215, left: 16, right: 80,
                child: _remoteSignBubble(),
              ),

            // ⑥ Subtitle: isyarat kamu
            if (_isConnected && _showSubtitle && _mySignSentence.isNotEmpty)
              Positioned(
                bottom: 160, left: 16, right: 16,
                child: _mySubtitle(),
              ),

            // ⑦ Controls (chips + main buttons) — di bawah
            if (_isConnected)
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: FadeTransition(opacity: _ctrlAnim, child: SafeArea(child: _controlsBar())),
              ),

            // ⑧ Incoming call overlay
            if (widget.isIncoming && _isConnecting)
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: SafeArea(child: _incomingCall()),
              ),

            // ⑨ PiP (kamera diri sendiri) — draggable, di atas segalanya
            if (_isConnected) _pip(size),
          ],
        ),
      ),
    );
  }

  // ── ① Remote Video ──────────────────────────────────────

  Widget _remoteVideo(Size size) {
    return AnimatedContainer(
      duration: const Duration(seconds: 2),
      curve: Curves.easeInOut,
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _grads[_gradIdx],
        ),
      ),
      child: _isConnected
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.avatarColor,
                    boxShadow: [BoxShadow(color: widget.avatarColor.withAlpha(80), blurRadius: 28, spreadRadius: 4)],
                  ),
                  child: Center(child: Text(widget.avatarLabel,
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold))),
                ),
                const SizedBox(height: 12),
                Text(widget.contactName,
                    style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600)),
              ]),
            )
          : const SizedBox.shrink(),
    );
  }

  // ── ② Vignette ──────────────────────────────────────────

  Widget _vignette() {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black.withAlpha(180), Colors.transparent, Colors.transparent, Colors.black.withAlpha(220)],
            stops: const [0.0, 0.22, 0.6, 1.0],
          ),
        ),
      ),
    );
  }

  // ── ③ Header ─────────────────────────────────────────────

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: [
        // Kembali
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black38),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 17),
          ),
        ),
        const SizedBox(width: 12),
        // Nama + durasi
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.contactName,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          Row(children: [
            Container(width: 6, height: 6,
                decoration: const BoxDecoration(color: Color(0xFF4CAF50), shape: BoxShape.circle)),
            const SizedBox(width: 5),
            Text(_durStr, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        ])),
        // Badge isyarat aktif
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withAlpha(40),
            border: Border.all(color: const Color(0xFF4CAF50).withAlpha(100)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.sign_language, color: Color(0xFF4CAF50), size: 12),
            SizedBox(width: 4),
            Text('BISINDO', style: TextStyle(color: Color(0xFF4CAF50), fontSize: 10, fontWeight: FontWeight.bold)),
          ]),
        ),
      ]),
    );
  }

  // ── ④ Connecting ─────────────────────────────────────────

  Widget _connectingView(Size size) {
    return Container(
      color: const Color(0xFF0A1628),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 180, height: 180,
            child: Stack(alignment: Alignment.center, children: [
              AnimatedBuilder(animation: _ringCtrl, builder: (_, __) {
                final v = _ringCtrl.value;
                return Transform.scale(
                  scale: 1.0 + v * 0.55,
                  child: Container(width: 150, height: 150,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      border: Border.all(color: widget.avatarColor.withAlpha((255 * (1 - v)).round()), width: 2))),
                );
              }),
              AnimatedBuilder(animation: _ringCtrl, builder: (_, __) {
                final v = (_ringCtrl.value + 0.5) % 1.0;
                return Transform.scale(
                  scale: 1.0 + v * 0.55,
                  child: Container(width: 150, height: 150,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      border: Border.all(color: widget.avatarColor.withAlpha((255 * (1 - v)).round()), width: 2))),
                );
              }),
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(shape: BoxShape.circle, color: widget.avatarColor,
                  boxShadow: [BoxShadow(color: widget.avatarColor.withAlpha(100), blurRadius: 20, spreadRadius: 3)]),
                child: Center(child: Text(widget.avatarLabel,
                    style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold))),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          Text(widget.contactName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const _DotLoader(),
        ]),
      ),
    );
  }

  // ── ⑤ Remote Sign Bubble ─────────────────────────────────

  Widget _remoteSignBubble() {
    return AnimatedOpacity(
      opacity: _remoteSign.isNotEmpty ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(170),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.avatarColor.withAlpha(80)),
        ),
        child: Row(children: [
          CircleAvatar(radius: 12, backgroundColor: widget.avatarColor,
              child: Text(widget.avatarLabel, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold))),
          const SizedBox(width: 8),
          const Icon(Icons.sign_language, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Expanded(child: Text(_remoteSign,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
        ]),
      ),
    );
  }

  // ── ⑥ My Sign Subtitle ───────────────────────────────────

  Widget _mySubtitle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF1A73E8).withAlpha(170),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        const Icon(Icons.closed_caption_rounded, color: Colors.white70, size: 14),
        const SizedBox(width: 8),
        Expanded(child: Text(
          _mySignSentence.trim(),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        )),
        if (_mySignSentence.isNotEmpty)
          GestureDetector(
            onTap: () => setState(() { _mySignSentence = ''; _lastCommittedSign = ''; }),
            child: const Icon(Icons.close, color: Colors.white60, size: 16),
          ),
      ]),
    );
  }

  // ── ⑦ Controls Bar ───────────────────────────────────────

  Widget _controlsBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Detected sign live indicator
        if (_detectedSign.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ValueListenableBuilder<double>(
              valueListenable: _progressNotifier,
              builder: (_, prog, __) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withAlpha(40)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.waving_hand, color: Colors.white70, size: 14),
                  const SizedBox(width: 6),
                  Text(_detectedSign,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  SizedBox(width: 36, height: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: prog,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),

        // Chip row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip(
              icon: _showSubtitle ? Icons.closed_caption_rounded : Icons.closed_caption_disabled_rounded,
              label: 'Subtitle',
              active: _showSubtitle,
              onTap: () => setState(() => _showSubtitle = !_showSubtitle),
            ),
            const SizedBox(width: 8),
            _chip(
              icon: _isSpeaker ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              label: _isSpeaker ? 'Speaker' : 'Earpiece',
              active: _isSpeaker,
              onTap: () => setState(() => _isSpeaker = !_isSpeaker),
            ),
            const SizedBox(width: 8),
            _chip(
              icon: Icons.flip_camera_ios_rounded,
              label: 'Balik',
              active: false,
              onTap: () => _initCamera(front: !_isFront),
            ),
            const SizedBox(width: 8),
            _chip(
              icon: Icons.sign_language,
              label: 'Log Isyarat',
              active: false,
              onTap: _showSignLog,
            ),
          ]),
        ),

        const SizedBox(height: 14),

        // Main buttons row
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _mainBtn(
            icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            label: _isMuted ? 'Unmute' : 'Mute',
            bg: _isMuted ? Colors.white : Colors.white.withAlpha(30),
            iconColor: _isMuted ? Colors.black87 : Colors.white,
            onTap: () => setState(() => _isMuted = !_isMuted),
          ),
          _mainBtn(
            icon: _isCameraOff ? Icons.videocam_off_rounded : Icons.videocam_rounded,
            label: _isCameraOff ? 'Nyalakan' : 'Kamera',
            bg: _isCameraOff ? Colors.white : Colors.white.withAlpha(30),
            iconColor: _isCameraOff ? Colors.black87 : Colors.white,
            onTap: () => setState(() => _isCameraOff = !_isCameraOff),
          ),
          // End call — lebih besar
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE53935),
                boxShadow: [BoxShadow(color: const Color(0xFFE53935).withAlpha(80), blurRadius: 16, spreadRadius: 2)],
              ),
              child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 28),
            ),
          ),
          _mainBtn(
            icon: Icons.present_to_all_rounded,
            label: 'Berbagi',
            bg: Colors.white.withAlpha(30),
            iconColor: Colors.white,
            onTap: () {},
          ),
          _mainBtn(
            icon: Icons.more_horiz_rounded,
            label: 'Lainnya',
            bg: Colors.white.withAlpha(30),
            iconColor: Colors.white,
            onTap: _showMore,
          ),
        ]),
      ]),
    );
  }

  // ── ⑧ Incoming Call ──────────────────────────────────────

  Widget _incomingCall() {
    return Container(
      padding: const EdgeInsets.fromLTRB(40, 24, 40, 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Panggilan Video Masuk',
            style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 0.5)),
        const SizedBox(height: 36),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _callBtn(icon: Icons.call_end_rounded, color: const Color(0xFFE53935),
              label: 'Tolak', onTap: () => Navigator.pop(context)),
          _callBtn(icon: Icons.videocam_rounded, color: const Color(0xFF4CAF50),
              label: 'Terima', onTap: _onConnected),
        ]),
      ]),
    );
  }

  // ── ⑨ PiP (kamera nyata) ────────────────────────────────

  Widget _pip(Size size) {
    const w = 105.0; const h = 150.0;
    return Positioned(
      left: _pipPos.dx,
      top: _pipPos.dy,
      child: GestureDetector(
        onPanUpdate: (d) => setState(() {
          _pipPos = Offset(
            (_pipPos.dx + d.delta.dx).clamp(0, size.width - w),
            (_pipPos.dy + d.delta.dy).clamp(0, size.height - h),
          );
        }),
        child: Container(
          width: w, height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withAlpha(80), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(100), blurRadius: 12, offset: const Offset(0, 4))],
            color: Colors.black,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(fit: StackFit.expand, children: [
              // Kamera nyata
              if (_camReady && _camCtrl != null && !_isCameraOff)
                RotatedBox(quarterTurns: 0, child: CameraPreview(_camCtrl!))
              else
                Container(
                  color: const Color(0xFF1F2937),
                  child: const Center(child: Icon(Icons.videocam_off_rounded, color: Colors.white38, size: 28)),
                ),

              // Hand overlay di atas kamera
              if (!_isCameraOff) ValueListenableBuilder<List<Hand>>(
                valueListenable: _handsNotifier,
                builder: (_, hands, __) => hands.isEmpty
                    ? const SizedBox.shrink()
                    : ValueListenableBuilder<double>(
                        valueListenable: _progressNotifier,
                        builder: (_, prog, __) => CustomPaint(
                          painter: _HandPainter(hands: hands, progress: prog, isFront: _isFront),
                        ),
                      ),
              ),

              // Label "Kamu"
              Positioned(bottom: 6, left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                  child: const Text('Kamu', style: TextStyle(color: Colors.white70, fontSize: 9)),
                ),
              ),

              // Detected sign badge di PiP
              if (_detectedSign.isNotEmpty)
                Positioned(top: 6, left: 4, right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A73E8).withAlpha(200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_detectedSign,
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis),
                  ),
                ),

              // Drag hint
              Positioned(bottom: 6, right: 6,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(4)),
                  child: const Icon(Icons.open_with_rounded, color: Colors.white38, size: 10),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ── HELPERS ──────────────────────────────────────────────

  Widget _chip({required IconData icon, required String label, required bool active, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1A73E8).withAlpha(50) : Colors.white.withAlpha(20),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? const Color(0xFF1A73E8).withAlpha(120) : Colors.white.withAlpha(40)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: active ? const Color(0xFF1A73E8) : Colors.white70, size: 13),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: active ? const Color(0xFF1A73E8) : Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _mainBtn({required IconData icon, required String label, required Color bg, required Color iconColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 52, height: 52,
          decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
          child: Icon(icon, color: iconColor, size: 22)),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ]),
    );
  }

  Widget _callBtn({required IconData icon, required Color color, required String label, required VoidCallback onTap}) {
    return Column(children: [
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 66, height: 66,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color,
            boxShadow: [BoxShadow(color: color.withAlpha(80), blurRadius: 16, spreadRadius: 2)]),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
      ),
      const SizedBox(height: 8),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ]);
  }

  void _showSignLog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFF1E2D3D), borderRadius: BorderRadius.circular(20)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(2))),
          const Text('Log Isyarat', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (_remoteSignLog.isEmpty)
            const Text('Belum ada isyarat yang terdeteksi', style: TextStyle(color: Colors.white54, fontSize: 13))
          else
            ..._remoteSignLog.reversed.map((s) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                const Icon(Icons.sign_language, color: Color(0xFF4CAF50), size: 14),
                const SizedBox(width: 8),
                Text(s, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            )),
          const SizedBox(height: 8),
          if (_mySignSentence.isNotEmpty) ...[
            const Divider(color: Colors.white12),
            const Text('Isyaratmu:', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(_mySignSentence.trim(), style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ],
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  void _showMore() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFF1E2D3D), borderRadius: BorderRadius.circular(20)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, margin: const EdgeInsets.only(top: 10, bottom: 10),
            decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(2))),
          _optTile(Icons.chat_bubble_rounded, 'Buka Chat', const Color(0xFF1A73E8)),
          _optTile(Icons.delete_outline_rounded, 'Hapus Isyarat', const Color(0xFFE53935),
              onTap: () { setState(() { _mySignSentence = ''; _lastCommittedSign = ''; }); Navigator.pop(context); }),
          _optTile(Icons.report_rounded, 'Laporkan', const Color(0xFFE53935)),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  Widget _optTile(IconData icon, String label, Color color, {VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap ?? () => Navigator.pop(context),
      leading: Container(width: 40, height: 40,
        decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 20)),
      title: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}

// ══════════════════════════════════════════════════════════
// HAND PAINTER (PiP overlay)
// ══════════════════════════════════════════════════════════

class _HandPainter extends CustomPainter {
  final List<Hand> hands;
  final double progress;
  final bool isFront;
  const _HandPainter({required this.hands, required this.progress, required this.isFront});

  @override
  void paint(Canvas canvas, Size size) {
    for (final hand in hands) {
      final lm = hand.landmarks;
      final pts = lm.map((p) => Offset(
        isFront ? (1 - p.y) * size.width : p.y * size.width,
        (1 - p.x) * size.height,
      )).toList();

      final col = Color.lerp(Colors.orangeAccent, Colors.greenAccent, progress.clamp(0, 1))!;
      final lp = Paint()..color = col.withAlpha(160)..strokeWidth = 1.5..style = PaintingStyle.stroke;
      const conn = [[0,1],[1,2],[2,3],[3,4],[0,5],[5,6],[6,7],[7,8],[5,9],[9,10],[10,11],[11,12],
        [9,13],[13,14],[14,15],[15,16],[13,17],[17,18],[18,19],[19,20],[0,17]];
      for (final c in conn) {
        if (c[0] < pts.length && c[1] < pts.length) canvas.drawLine(pts[c[0]], pts[c[1]], lp);
      }
      final dp = Paint()..color = col..style = PaintingStyle.fill;
      for (final p in pts) canvas.drawCircle(p, 2.5, dp);
    }
  }

  @override
  bool shouldRepaint(_HandPainter old) => old.progress != progress || old.hands != hands;
}

// ══════════════════════════════════════════════════════════
// DOT LOADER
// ══════════════════════════════════════════════════════════

class _DotLoader extends StatefulWidget {
  const _DotLoader();
  @override
  State<_DotLoader> createState() => _DotLoaderState();
}

class _DotLoaderState extends State<_DotLoader> {
  int _d = 0;
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 500),
        (_) => mounted ? setState(() => _d = (_d + 1) % 4) : null);
  }
  @override
  void dispose() { _t?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Text(
    'Menghubungkan${'.' * _d}',
    style: const TextStyle(color: Colors.white54, fontSize: 14, letterSpacing: 1),
  );
}
