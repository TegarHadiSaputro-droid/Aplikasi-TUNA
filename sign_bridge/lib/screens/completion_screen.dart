import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constant/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'home_screen.dart';

class CompletionScreen extends StatefulWidget {
  final String disabilityType, severity, duration, commPref;
  final double accuracy;
  final List<String> features;

  const CompletionScreen({
    super.key,
    required this.disabilityType,
    required this.severity,
    required this.duration,
    required this.commPref,
    required this.accuracy,
    required this.features,
  });

  @override
  State<CompletionScreen> createState() => _CompletionScreenState();
}

class _CompletionScreenState extends State<CompletionScreen>
    with TickerProviderStateMixin {

  late AnimationController _checkCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _confettiCtrl;

  final FlutterTts        _tts = FlutterTts();
  final stt.SpeechToText  _stt = stt.SpeechToText();

  bool _sttReady  = false;
  bool _listening = false;

  static const _cmdHome = ['beranda','mulai','buka','lanjut','home','pergi'];

  Color get _severityColor {
    switch (widget.severity.toLowerCase()) {
      case 'ringan': return const Color(0xFF4CAF50);
      case 'sedang': return const Color(0xFFFFB347);
      case 'berat' : return const Color(0xFFFF6B6B);
      default      : return AppColors.primary;
    }
  }

  IconData get _disabilityIcon {
    switch (widget.disabilityType.toLowerCase()) {
      case 'tunanetra' : return Icons.visibility_off_outlined;
      case 'tunarungu' : return Icons.hearing_disabled_outlined;
      case 'tunawicara': return Icons.record_voice_over_outlined;
      case 'kombinasi' : return Icons.diversity_3_outlined;
      default          : return Icons.accessibility_new_rounded;
    }
  }

  @override
  void initState() {
    super.initState();
    _checkCtrl    = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 800))..forward();
    _pulseCtrl    = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _confettiCtrl = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 4500))..forward();

    _setupTts();
    _setupStt();

    Future.delayed(const Duration(seconds: 7), () {
      if (mounted) _goHome();
    });
  }

  Future<void> _setupTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(0.9);

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final nama = auth.user?.name.split(' ').first ?? '';
      _tts.speak(
        'Pengaturan selesai${nama.isNotEmpty ? ", $nama" : ""}. '
        'Profil Anda telah disimpan. '
        'Ucapkan "beranda" atau "mulai" untuk masuk ke aplikasi, '
        'atau tunggu 7 detik.',
      );
    });
  }

  Future<void> _setupStt() async {
    _sttReady = await _stt.initialize(
      onStatus: (s) {
        if (!mounted) return;
        if (s == 'done' || s == 'notListening') setState(() => _listening = false);
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _listening = false);
      },
    );
    if (mounted) setState(() {});
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mounted && _sttReady) _startListen();
    });
  }

  Future<void> _startListen() async {
    if (!_sttReady || _stt.isListening) return;
    setState(() => _listening = true);
    await _stt.listen(
      localeId: 'id_ID',
      listenFor: const Duration(seconds: 6),
      pauseFor: const Duration(seconds: 2),
      partialResults: false,
      onResult: (r) {
        if (!mounted || !r.finalResult) return;
        _handleVoice(r.recognizedWords.toLowerCase().trim());
      },
    );
  }

  Future<void> _toggleListen() async {
    if (!_sttReady) return;
    if (_stt.isListening) {
      await _stt.stop();
      setState(() => _listening = false);
    } else {
      _startListen();
    }
  }

  void _handleVoice(String words) {
    setState(() => _listening = false);
    _stt.stop();
    for (final k in _cmdHome) {
      if (words.contains(k)) {
        _tts.speak('Membuka beranda.');
        Future.delayed(const Duration(milliseconds: 800), _goHome);
        return;
      }
    }
    _tts.speak('Ucapkan "beranda" atau "mulai" untuk lanjut.');
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) _startListen();
    });
  }

  void _goHome() {
    if (!mounted) return;
    _tts.stop(); _stt.stop();
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 700),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _checkCtrl.dispose();
    _pulseCtrl.dispose();
    _confettiCtrl.dispose();
    _tts.stop(); _stt.stop();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD — Responsive
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final namaDepan = auth.user?.name.split(' ').first ?? '';

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final sh      = constraints.maxHeight;
          final sw      = constraints.maxWidth;
          final isSmall = sh < 620;

          // Ukuran adaptif
          final checkOuter = isSmall ? 120.0 : 160.0;
          final checkInner = isSmall ? 94.0  : 128.0;
          final checkCore  = isSmall ? 74.0  : 100.0;
          final checkIcon  = isSmall ? 38.0  : 54.0;
          final titleFs    = isSmall ? 20.0  : 26.0;
          final subFs      = isSmall ? 11.0  : 13.0;
          final cardPad    = isSmall ? 16.0  : 22.0;
          final rowIconSz  = isSmall ? 32.0  : 38.0;
          final rowIconIs  = isSmall ? 15.0  : 18.0;
          final rowLabelFs = isSmall ? 9.0   : 10.0;
          final rowValFs   = isSmall ? 12.0  : 14.0;
          final chipFs     = isSmall ? 11.0  : 12.0;
          final chipPadH   = isSmall ? 10.0  : 13.0;
          final chipPadV   = isSmall ? 6.0   : 8.0;
          final btnH       = isSmall ? 48.0  : 56.0;
          final btnFs      = isSmall ? 13.0  : 15.0;
          final hPad       = isSmall ? 16.0  : 22.0;
          final vPad       = isSmall ? 18.0  : 30.0;
          final secGap     = isSmall ? 10.0  : 16.0;

          return Container(
            decoration: const BoxDecoration(gradient: AppColors.heroGrad),
            child: Stack(children: [
              // Confetti
              Positioned.fill(child: AnimatedBuilder(
                animation: _confettiCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _ConfettiPainter(_confettiCtrl.value)))),

              // Orbs — ukuran relatif
              Positioned(top: -sw * 0.2, right: -sw * 0.2,
                child: Container(width: sw * 0.6, height: sw * 0.6,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05)))),
              Positioned(bottom: sh * 0.08, left: -sw * 0.15,
                child: Container(width: sw * 0.45, height: sw * 0.45,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04)))),

              SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(hPad, vPad, hPad, vPad),
                  child: Column(children: [

                    // ── Check circle ───────────────────────────
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, child) {
                        final pulse = _pulseCtrl.value;
                        return Container(
                          width:  checkOuter + pulse * 14,
                          height: checkOuter + pulse * 14,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.05 + pulse * 0.03)),
                          child: Center(child: Container(
                            width: checkInner, height: checkInner,
                            decoration: BoxDecoration(shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.08 + pulse * 0.03)),
                            child: child)));
                      },
                      child: Center(child: ScaleTransition(
                        scale: CurvedAnimation(
                          parent: _checkCtrl, curve: Curves.elasticOut),
                        child: Container(
                          width: checkCore, height: checkCore,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: Colors.white),
                          child: Icon(Icons.check_rounded,
                            color: AppColors.primary, size: checkIcon)),
                      )),
                    ),

                    SizedBox(height: secGap),

                    // ── Title ──────────────────────────────────
                    FadeInUp(
                      delay: const Duration(milliseconds: 300),
                      child: Column(children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Pengaturan Selesai!',
                            style: GoogleFonts.sora(fontSize: titleFs,
                              fontWeight: FontWeight.w900,
                              color: Colors.white, letterSpacing: -0.4))),
                        const SizedBox(height: 6),
                        Text(
                          namaDepan.isNotEmpty
                              ? 'Hai $namaDepan! Profil aksesibilitas kamu sudah siap.'
                              : 'Profil aksesibilitas Anda telah disimpan',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.sora(fontSize: subFs,
                            color: Colors.white.withOpacity(0.65), height: 1.5)),
                      ]),
                    ),

                    SizedBox(height: secGap),

                    // ── Mic status ─────────────────────────────
                    FadeInUp(
                      delay: const Duration(milliseconds: 350),
                      child: GestureDetector(
                        onTap: _toggleListen,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? 12 : 18,
                            vertical: isSmall ? 7 : 10),
                          decoration: BoxDecoration(
                            color: _listening
                                ? Colors.white.withOpacity(0.25)
                                : Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withOpacity(_listening ? 0.5 : 0.25),
                              width: 1.5)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                              _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                              color: Colors.white, size: 16),
                            const SizedBox(width: 8),
                            Flexible(child: Text(
                              _listening
                                  ? 'Mendengarkan... ucapkan "beranda"'
                                  : 'Ketuk untuk perintah suara',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.sora(fontSize: isSmall ? 11 : 12,
                                color: Colors.white.withOpacity(0.9),
                                fontWeight: FontWeight.w500))),
                          ]),
                        ),
                      ),
                    ),

                    SizedBox(height: secGap),

                    // ── Summary card ───────────────────────────
                    FadeInUp(
                      delay: const Duration(milliseconds: 400),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(cardPad),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(isSmall ? 20 : 26),
                          boxShadow: [BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 28, offset: const Offset(0, 10))]),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('PROFIL SAYA', style: GoogleFonts.sora(
                            fontSize: rowLabelFs,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textLight, letterSpacing: 1.6)),
                          SizedBox(height: isSmall ? 12 : 18),
                          _SummaryRow(
                            icon: _disabilityIcon, iconColor: AppColors.primary,
                            bgColor: AppColors.iconBg, label: 'Jenis Disabilitas',
                            value: widget.disabilityType,
                            iconBoxSize: rowIconSz, iconSize: rowIconIs,
                            labelFs: rowLabelFs, valueFs: rowValFs),
                          _divider(isSmall),
                          _SummaryRow(
                            icon: Icons.circle, iconColor: _severityColor,
                            bgColor: _severityColor.withOpacity(0.1),
                            label: 'Tingkat Keparahan',
                            value: widget.severity, valueColor: _severityColor,
                            iconBoxSize: rowIconSz, iconSize: rowIconIs,
                            labelFs: rowLabelFs, valueFs: rowValFs,
                            trailing: Container(width: 10, height: 10,
                              decoration: BoxDecoration(color: _severityColor,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(
                                  color: _severityColor.withOpacity(0.4),
                                  blurRadius: 6, spreadRadius: 1)]))),
                          _divider(isSmall),
                          _SummaryRow(
                            icon: Icons.schedule_rounded,
                            iconColor: const Color(0xFF6B8CFF),
                            bgColor: const Color(0xFF6B8CFF).withOpacity(0.1),
                            label: 'Durasi Kondisi', value: widget.duration,
                            iconBoxSize: rowIconSz, iconSize: rowIconIs,
                            labelFs: rowLabelFs, valueFs: rowValFs),
                          _divider(isSmall),
                          _SummaryRow(
                            icon: Icons.forum_outlined,
                            iconColor: const Color(0xFF4CAF7D),
                            bgColor: const Color(0xFF4CAF7D).withOpacity(0.1),
                            label: 'Preferensi Komunikasi', value: widget.commPref,
                            iconBoxSize: rowIconSz, iconSize: rowIconIs,
                            labelFs: rowLabelFs, valueFs: rowValFs),
                        ]),
                      ),
                    ),

                    // ── Features card ──────────────────────────
                    if (widget.features.isNotEmpty) ...[
                      SizedBox(height: secGap),
                      FadeInUp(
                        delay: const Duration(milliseconds: 500),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isSmall ? 14 : 20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(isSmall ? 16 : 22),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3), width: 1.5)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Icon(Icons.auto_fix_high_rounded,
                                color: Colors.white, size: 16),
                              const SizedBox(width: 8),
                              Flexible(child: Text('FITUR YANG DIAKTIFKAN',
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.sora(fontSize: rowLabelFs,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withOpacity(0.65),
                                  letterSpacing: 1.4))),
                            ]),
                            SizedBox(height: isSmall ? 10 : 14),
                            Wrap(
                              spacing: 6, runSpacing: 6,
                              children: widget.features.map((f) => Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: chipPadH, vertical: chipPadV),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.35))),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 12),
                                  const SizedBox(width: 5),
                                  Text(f, style: GoogleFonts.sora(fontSize: chipFs,
                                    fontWeight: FontWeight.w600, color: Colors.white)),
                                ]),
                              )).toList()),
                          ]),
                        ),
                      ),
                    ],

                    SizedBox(height: isSmall ? 20 : 32),

                    // ── Go button ──────────────────────────────
                    FadeInUp(
                      delay: const Duration(milliseconds: 600),
                      child: GestureDetector(
                        onTap: _goHome,
                        child: Container(
                          width: double.infinity, height: btnH,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [BoxShadow(
                              color: Colors.black.withOpacity(0.14),
                              blurRadius: 22, offset: const Offset(0, 8))]),
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Flexible(child: Text('Mulai Gunakan TUNA',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.sora(fontSize: btnFs,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark))),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded,
                              color: AppColors.primary, size: 20),
                          ]),
                        ),
                      ),
                    ),

                    SizedBox(height: isSmall ? 8 : 12),

                    FadeInUp(
                      delay: const Duration(milliseconds: 700),
                      child: Text('Otomatis ke beranda dalam 7 detik...',
                        style: GoogleFonts.sora(fontSize: isSmall ? 10 : 11,
                          color: Colors.white.withOpacity(0.4)))),

                  ]),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }

  Widget _divider(bool isSmall) => Padding(
    padding: EdgeInsets.symmetric(vertical: isSmall ? 8 : 12),
    child: Container(height: 1, color: AppColors.borderLight));
}

// ── Summary Row ────────────────────────────────────────────────────
class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor, bgColor;
  final String label, value;
  final Color? valueColor;
  final Widget? trailing;
  final double iconBoxSize, iconSize, labelFs, valueFs;

  const _SummaryRow({
    required this.icon, required this.iconColor, required this.bgColor,
    required this.label, required this.value,
    required this.iconBoxSize, required this.iconSize,
    required this.labelFs, required this.valueFs,
    this.valueColor, this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(width: iconBoxSize, height: iconBoxSize,
        decoration: BoxDecoration(color: bgColor,
          borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: iconColor, size: iconSize)),
      const SizedBox(width: 12),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.sora(fontSize: labelFs,
            color: AppColors.textLight, fontWeight: FontWeight.w500,
            letterSpacing: 0.3)),
          const SizedBox(height: 2),
          Text(value, style: GoogleFonts.sora(fontSize: valueFs,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textDark),
            overflow: TextOverflow.ellipsis),
        ])),
      if (trailing != null) trailing!,
    ]);
  }
}

// ── Confetti Painter ───────────────────────────────────────────────
class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter(this.progress);

  static final _pieces = List.generate(60, (i) => {
    'x'    : (i * 137.508) % 1.0,
    'delay': (i * 0.04) % 0.55,
    'speed': 0.16 + (i % 5) * 0.055,
    'size' : 5.0 + (i % 4) * 2.0,
    'rot'  : (i * 53.0) % 360,
    'shape': i % 3,
    'color': i % 7,
  });

  static const _colors = [
    Color(0xFFFFD700), Color(0xFFFF8C69), Color(0xFFA8E6CF),
    Color(0xFFFFB347), Colors.white,
    Color(0xFFB8E4FF), Color(0xFFFFAFCC),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _pieces) {
      final delay = p['delay'] as double;
      final t = ((progress - delay).clamp(0.0, 1.0)) /
          (1.0 - delay).clamp(0.01, 1.0);
      if (t <= 0) continue;
      final x = (p['x'] as double) * size.width +
          (t * size.width * 0.12 * ((p['rot'] as double) % 3 - 1));
      final y = t * size.height * (1 + (p['speed'] as double)) - 20;
      if (y > size.height + 20) continue;
      final paint = Paint()
        ..color = _colors[p['color'] as int]
            .withOpacity((1 - t * 0.65).clamp(0, 1));
      final sz = p['size'] as double;
      canvas.save();
      canvas.translate(x % size.width, y);
      canvas.rotate(t * 6.28 * 3 + (p['rot'] as double) * 0.0174);
      switch (p['shape'] as int) {
        case 0:
          canvas.drawRect(Rect.fromCenter(
            center: Offset.zero, width: sz, height: sz * 0.5), paint);
          break;
        case 1:
          canvas.drawCircle(Offset.zero, sz * 0.4, paint);
          break;
        case 2:
          final path = Path()
            ..moveTo(0, -sz * 0.5)..lineTo(sz * 0.3, 0)
            ..lineTo(0, sz * 0.5)..lineTo(-sz * 0.3, 0)..close();
          canvas.drawPath(path, paint);
          break;
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}