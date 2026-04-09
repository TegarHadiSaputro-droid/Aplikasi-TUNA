import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../constant/app_colors.dart';
import '../constant/app_colors_style.dart';
import '../providers/auth_provider.dart';
import 'register_screen.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  late AnimationController _floatCtrl;
  late Animation<double>   _floatAnim;

  final FlutterTts       _tts = FlutterTts();
  final stt.SpeechToText _stt = stt.SpeechToText();

  bool _checkingAuth = true;
  bool _voiceSpoken  = false;
  bool _sttReady     = false;
  bool _listening    = false;
  bool _ttsPlaying   = false;
  Timer? _idleTimer;
  Timer? _listenRetryTimer;

  static const _keysRegister = [
    'daftar','mulai','register','buat akun','baru','belum punya',
  ];
  static const _keysLogin = [
    'masuk','login','sudah punya','sudah ada akun','sign in','log in',
  ];

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3000))
      ..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: 0, end: 10)
        .animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));

    _setupTts();
    _setupStt();
    _checkAuth();
  }

  Future<void> _setupTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(0.9);
    await _tts.setPitch(1.0);
  }

  Future<void> _setupStt() async {
    _sttReady = await _stt.initialize(
      onStatus: (s) {
        if (!mounted) return;
        if (s == 'done' || s == 'notListening') {
          if (mounted) setState(() => _listening = false);
          if (mounted && !_checkingAuth && !_ttsPlaying) {
            _listenRetryTimer?.cancel();
            _listenRetryTimer = Timer(const Duration(milliseconds: 800), () {
              if (mounted && !_checkingAuth && !_ttsPlaying) _startListen();
            });
          }
        }
        if (s == 'listening') {
          if (mounted) setState(() => _listening = true);
        }
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _listening = false);
        if (!_ttsPlaying) {
          _listenRetryTimer?.cancel();
          _listenRetryTimer = Timer(const Duration(seconds: 2), () {
            if (mounted && !_checkingAuth && !_ttsPlaying) _startListen();
          });
        }
      },
    );
    if (mounted) setState(() {});
  }

  Future<void> _speak(String text) async {
    if (!mounted) return;
    if (_stt.isListening) {
      await _stt.stop();
      if (mounted) setState(() => _listening = false);
    }
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    final completer = Completer<void>();
    if (mounted) setState(() => _ttsPlaying = true);

    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _ttsPlaying = false);
      if (!completer.isCompleted) completer.complete();
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _ttsPlaying = false);
      if (!completer.isCompleted) completer.complete();
    });
    _tts.setErrorHandler((msg) {
      if (mounted) setState(() => _ttsPlaying = false);
      if (!completer.isCompleted) completer.complete();
    });

    await _tts.speak(text);
    await completer.future;
    await Future.delayed(const Duration(milliseconds: 400));
  }

  Future<void> _checkAuth() async {
    await context.read<AuthProvider>().loadFromPrefs();
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.isLoggedIn) {
      final nama = auth.user?.name.split(' ').first ?? '';
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      await _speak(
        'Selamat datang kembali${nama.isNotEmpty ? ", $nama" : ""}. '
        'Memuat aplikasi TUNA.',
      );
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      _goto(const HomeScreen());
    } else {
      if (mounted) setState(() => _checkingAuth = false);
      _startIdleTimer();
    }
  }

  void _startIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 7), () {
      if (mounted && !_voiceSpoken) _speakGuide();
    });
  }

  Future<void> _speakGuide() async {
    if (_voiceSpoken || !mounted) return;
    if (mounted) setState(() => _voiceSpoken = true);
    await _speak(
      'Halo! Selamat datang di TUNA, aplikasi aksesibilitas untuk semua. '
      'Ucapkan "daftar" atau "mulai" untuk membuat akun baru. '
      'Ucapkan "masuk" atau "login" jika sudah punya akun.',
    );
    if (mounted && !_checkingAuth) _startListen();
  }

  Future<void> _startListen() async {
    if (!_sttReady || _stt.isListening || !mounted || _ttsPlaying) return;
    if (mounted) setState(() => _listening = true);
    await _stt.listen(
      localeId: 'id_ID',
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
      partialResults: false,
      cancelOnError: true,
      listenMode: stt.ListenMode.confirmation,
      onResult: (r) {
        if (!mounted || !r.finalResult) return;
        _handleVoice(r.recognizedWords.toLowerCase().trim());
      },
    );
  }

  Future<void> _toggleListen() async {
    if (!_sttReady) return;
    _idleTimer?.cancel();
    if (_stt.isListening) {
      await _stt.stop();
      if (mounted) setState(() => _listening = false);
    } else {
      if (!_voiceSpoken) {
        if (mounted) setState(() => _voiceSpoken = true);
        await _speak('Ucapkan "daftar" untuk mendaftar atau "masuk" untuk login.');
      }
      if (mounted) _startListen();
    }
  }

  Future<void> _handleVoice(String words) async {
    if (!mounted) return;
    await _stt.stop();
    if (mounted) setState(() => _listening = false);
    for (final k in _keysRegister) {
      if (words.contains(k)) {
        await _speak('Membuka halaman pendaftaran.');
        if (mounted) _goRegister();
        return;
      }
    }
    for (final k in _keysLogin) {
      if (words.contains(k)) {
        await _speak('Membuka halaman masuk.');
        if (mounted) _goLogin();
        return;
      }
    }
    await _speak(
      'Tidak dikenali. Ucapkan "daftar" untuk mendaftar '
      'atau "masuk" untuk login.',
    );
    if (mounted && !_checkingAuth) _startListen();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _listenRetryTimer?.cancel();
    _floatCtrl.dispose();
    _tts.stop();
    _stt.stop();
    super.dispose();
  }

  void _goto(Widget screen) {
    if (!mounted) return;
    _tts.stop(); _stt.stop(); _listenRetryTimer?.cancel();
    Navigator.pushReplacement(context, PageRouteBuilder(
      pageBuilder: (_, a, __) => screen,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 500),
    ));
  }

  void _goRegister() { _idleTimer?.cancel(); _listenRetryTimer?.cancel(); _goto(const RegisterScreen()); }
  void _goLogin()    { _idleTimer?.cancel(); _listenRetryTimer?.cancel(); _goto(const LoginScreen()); }

  // ═══════════════════════════════════════════════════════════
  // BUILD — Responsive
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final sh = constraints.maxHeight;
          final sw = constraints.maxWidth;
          // Ukuran adaptif berdasarkan tinggi layar
          final isSmall  = sh < 600;   // layar pendek (< 5.5 inch)
          final isMedium = sh < 750;   // layar sedang

          final logoSize    = isSmall ? 80.0  : isMedium ? 94.0  : 108.0;
          final logoRadius  = isSmall ? 20.0  : 28.0;
          final titleFs     = isSmall ? 26.0  : 32.0;
          final subtitleFs  = isSmall ? 11.0  : 12.0;
          final btnHeight   = isSmall ? 48.0  : 56.0;
          final btnSecH     = isSmall ? 42.0  : 50.0;
          final spacer1     = isSmall ? 1     : 2;
          final spacer2     = isSmall ? 2     : 3;
          final bottomPad   = isSmall ? 24.0  : 48.0;
          final logoGap     = isSmall ? 18.0  : 28.0;
          final btnGap      = isSmall ? 8.0   : 12.0;
          final micVPad     = isSmall ? 7.0   : 10.0;
          final micHPad     = isSmall ? 12.0  : 16.0;

          return Container(
            decoration: const BoxDecoration(gradient: AppColors.heroGrad),
            child: Stack(children: [
              // Orbs dekoratif — ukuran relatif terhadap layar
              Positioned(top: -sw * 0.2, right: -sw * 0.2,
                child: Container(width: sw * 0.65, height: sw * 0.65,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06)))),
              Positioned(bottom: sh * 0.1, left: -sw * 0.15,
                child: Container(width: sw * 0.5, height: sw * 0.5,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04)))),
              Positioned(top: sh * 0.25, left: sw * 0.05,
                child: Container(width: sw * 0.2, height: sw * 0.2,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05)))),

              SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.08),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Spacer(flex: spacer1),

                      // ── Logo float ───────────────────────────
                      AnimatedBuilder(
                        animation: _floatAnim,
                        builder: (_, ch) => Transform.translate(
                          offset: Offset(0, -_floatAnim.value), child: ch),
                        child: FadeInDown(
                          child: Container(
                            width: logoSize, height: logoSize,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(logoRadius),
                              boxShadow: [BoxShadow(
                                color: Colors.black.withOpacity(0.18),
                                blurRadius: 40, offset: const Offset(0, 16))]),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(logoRadius - 8),
                              child: Image.asset(
                                'project/assets/tuna.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.accessibility_new_rounded,
                                  color: AppColors.primary,
                                  size: logoSize * 0.48)),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: logoGap),

                      FadeInUp(
                        delay: const Duration(milliseconds: 300),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('TUNA', style: T.display.copyWith(fontSize: titleFs)))),
                      const SizedBox(height: 4),
                      FadeInUp(
                        delay: const Duration(milliseconds: 450),
                        child: Text('Aksesibilitas untuk Semua',
                          textAlign: TextAlign.center,
                          style: T.bodyWhite.copyWith(
                            letterSpacing: 1, fontSize: subtitleFs))),

                      Spacer(flex: spacer2),

                      if (!_checkingAuth) ...[

                        // Status panduan suara
                        if (_voiceSpoken)
                          FadeIn(
                            child: Container(
                              margin: EdgeInsets.only(bottom: btnGap),
                              padding: EdgeInsets.symmetric(
                                horizontal: micHPad, vertical: micVPad),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3))),
                              child: Row(mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _ttsPlaying
                                        ? Icons.volume_up_rounded
                                        : Icons.check_circle_outline_rounded,
                                    color: Colors.white, size: 14),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text(
                                    _ttsPlaying
                                        ? 'Panduan suara diputar...'
                                        : 'Panduan suara aktif',
                                    overflow: TextOverflow.ellipsis,
                                    style: T.caption.copyWith(
                                      color: Colors.white, fontSize: 11))),
                                ]),
                            ),
                          ),

                        FadeInUp(
                          delay: const Duration(milliseconds: 600),
                          child: _SplashButton(
                            label: 'Mulai Sekarang',
                            filled: true,
                            height: btnHeight,
                            onTap: _goRegister)),
                        SizedBox(height: btnGap),
                        FadeInUp(
                          delay: const Duration(milliseconds: 720),
                          child: _SplashButton(
                            label: 'Sudah punya akun? Masuk',
                            filled: false,
                            height: btnSecH,
                            onTap: _goLogin)),
                        SizedBox(height: btnGap),

                        // Tombol mikrofon
                        FadeInUp(
                          delay: const Duration(milliseconds: 840),
                          child: GestureDetector(
                            onTap: _ttsPlaying ? null : _toggleListen,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: micHPad, vertical: micVPad),
                              decoration: BoxDecoration(
                                color: _ttsPlaying
                                    ? Colors.white.withOpacity(0.06)
                                    : _listening
                                        ? Colors.white.withOpacity(0.25)
                                        : Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(
                                    _ttsPlaying ? 0.1 : _listening ? 0.5 : 0.25))),
                              child: Row(mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _ttsPlaying
                                        ? Icons.mic_off_rounded
                                        : _listening
                                            ? Icons.mic_rounded
                                            : Icons.mic_none_rounded,
                                    color: Colors.white.withOpacity(
                                      _ttsPlaying ? 0.35 : 1.0),
                                    size: 17),
                                  const SizedBox(width: 8),
                                  Flexible(child: Text(
                                    _ttsPlaying
                                        ? 'Menunggu panduan selesai...'
                                        : _listening
                                            ? 'Mendengarkan...'
                                            : 'Aktifkan Panduan Suara',
                                    overflow: TextOverflow.ellipsis,
                                    style: T.caption.copyWith(
                                      color: Colors.white.withOpacity(
                                        _ttsPlaying ? 0.35 : 1.0),
                                      fontSize: isSmall ? 11 : 12,
                                      fontWeight: FontWeight.w600))),
                                ]),
                            ),
                          ),
                        ),

                        // Hint perintah suara
                        if (_voiceSpoken && !_ttsPlaying)
                          FadeIn(
                            child: Padding(
                              padding: EdgeInsets.only(top: btnGap),
                              child: Text('"daftar" · "masuk"',
                                style: T.caption.copyWith(
                                  color: Colors.white.withOpacity(0.45),
                                  fontSize: 11)),
                            ),
                          ),

                      ] else ...[
                        FadeInUp(
                          child: SizedBox(width: 26, height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white.withOpacity(0.7)))),
                      ],

                      SizedBox(height: bottomPad),
                    ],
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

// ── Splash Button ─────────────────────────────────────────────────
class _SplashButton extends StatelessWidget {
  final String label;
  final bool filled;
  final double height;
  final VoidCallback onTap;
  const _SplashButton({
    required this.label,
    required this.filled,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: filled ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: filled ? null : Border.all(
            color: Colors.white.withOpacity(0.35), width: 1.5)),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
              style: filled ? T.buttonBlue : T.button.copyWith(fontSize: 13)))),
      ),
    );
  }
}