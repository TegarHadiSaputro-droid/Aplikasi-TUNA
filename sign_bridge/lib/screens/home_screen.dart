import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

// Karena semua file ini ada di satu folder 'screens', panggil langsung namanya:
import 'sign_bridge_home.dart' as sb;
import 'splash_screen.dart';
import 'trixie_screen.dart';
import 'chat_screen.dart';
import '../features/camera_on_point/screens/camera_on_point_home.dart';
import 'login_screen.dart';
import 'personalization_screen.dart';
import 'camera_screen.dart';
import 'chat_list_screen.dart';
import 'community_screen.dart';
import 'inclusive_class_screen.dart';
import 'tunamed_screen.dart';
import 'earbook_screen.dart';
import 'profile_screen.dart' as prof;
import 'package:flutter/services.dart';

// Import provider (keluar satu folder ke '../providers/')
import '../providers/auth_provider.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/accessibility_bar.dart';

// ═══════════════════════════════════════════════════════════════
// RESPONSIVE HELPER
// ═══════════════════════════════════════════════════════════════

class R {
  final BuildContext _ctx;
  const R(this._ctx);

  double get w => MediaQuery.of(_ctx).size.width;
  double get h => MediaQuery.of(_ctx).size.height;
  EdgeInsets get padding => MediaQuery.of(_ctx).padding;
  double get pixelRatio => MediaQuery.of(_ctx).devicePixelRatio;

  bool get isSmall  => w < 360;
  bool get isMedium => w >= 360 && w < 420;
  bool get isLarge  => w >= 420;

  double get fontScale => (w / 390).clamp(0.82, 1.18);

  double get hPad => isSmall ? 14.0 : isMedium ? 18.0 : 22.0;

  double get iconSm => isSmall ? 18.0 : 20.0;
  double get iconMd => isSmall ? 22.0 : isMedium ? 24.0 : 26.0;
  double get iconLg => isSmall ? 28.0 : isMedium ? 32.0 : 36.0;

  double get radiusSm => isSmall ? 12.0 : 14.0;
  double get radiusMd => isSmall ? 16.0 : isMedium ? 18.0 : 20.0;
  double get radiusLg => isSmall ? 18.0 : isMedium ? 22.0 : 24.0;

  double get bottomNavH => isSmall ? 60.0 : 68.0;

  double get spSm => isSmall ? 8.0  : isMedium ? 10.0 : 12.0;
  double get spMd => isSmall ? 12.0 : isMedium ? 16.0 : 20.0;
  double get spLg => isSmall ? 18.0 : isMedium ? 22.0 : 28.0;

  double get productCardW => isSmall ? 150.0 : isMedium ? 170.0 : 190.0;
  double get productCardH => isSmall ? 270.0 : isMedium ? 295.0 : 320.0;
  double get productImgH  => isSmall ? 160.0 : isMedium ? 180.0 : 200.0;

  double get headerPadTop => padding.top + (isSmall ? 10.0 : 14.0);

  double get fabSize => isSmall ? 56.0 : isMedium ? 62.0 : 68.0;
  double get fabIconSize => isSmall ? 22.0 : 26.0;

  double get gridAspect => isSmall ? 0.68 : isMedium ? 0.73 : 0.78;

  double sp(double base) => (base * fontScale).clamp(base * 0.82, base * 1.18);
}

extension RContext on BuildContext {
  R get r => R(this);
}

// ═══════════════════════════════════════════════════════════════
// COLORS
// ═══════════════════════════════════════════════════════════════

class TC {
  static const Color primary      = Color(0xFF1E88FF);
  static const Color primaryDark  = Color(0xFF1565E8);
  static const Color primaryLight = Color(0xFF29B6FF);
  static const Color green        = Color(0xFF4CAF50);
  static const Color red          = Color(0xFFE53935);
  static const Color amber        = Color(0xFFFFB300);
  static const Color orange       = Color(0xFFFF8C42);
  static const Color teal         = Color(0xFF00838F);
  static const Color bgLight      = Color(0xFFF0F6FF);
  static const Color cardLight    = Colors.white;
  static const Color borderLight  = Color(0xFFEAF2FB);
  static const Color txtLight     = Color(0xFF1A2540);
  static const Color subLight     = Color(0xFF9AB0C4);
  static const Color bgDark       = Color(0xFF0D1117);
  static const Color cardDark     = Color(0xFF161B22);
  static const Color borderDark   = Color(0xFF1E2D3D);
  static const Color txtDark      = Color(0xFFE6EDF3);
  static const Color subDark      = Color(0xFF6B7A8A);
  static const LinearGradient hdrGrad = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF1565E8), Color(0xFF1E88FF), Color(0xFF29B6FF)],
  );
  static const LinearGradient blueGrad = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF1E88FF), Color(0xFF1565E8)],
  );
}

// ═══════════════════════════════════════════════════════════════
// PRESS BUTTON (scale tap animation)
// ═══════════════════════════════════════════════════════════════

class _PressBtn extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  const _PressBtn({required this.child, this.onTap, this.onDoubleTap});
  @override State<_PressBtn> createState() => _PressBtnState();
}

class _PressBtnState extends State<_PressBtn> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _sc;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _sc = Tween<double>(begin: 1.0, end: 0.93).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  void _down() => _c.forward();
  void _up()   => _c.reverse();
  @override Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _down(),
    onTapUp: (_) { _up(); widget.onTap?.call(); },
    onTapCancel: () => _up(),
    onDoubleTap: widget.onDoubleTap,
    child: AnimatedBuilder(animation: _sc, builder: (_, ch) => Transform.scale(scale: _sc.value, child: ch), child: widget.child),
  );
}

// ═══════════════════════════════════════════════════════════════
// ANIMATED TOGGLE — FIXED (dark mode included)
// ═══════════════════════════════════════════════════════════════

class _AnimToggle extends StatefulWidget {
  final bool on;
  final ValueChanged<bool>? onChange;
  final bool disabled;
  const _AnimToggle({required this.on, this.onChange, this.disabled = false});
  @override State<_AnimToggle> createState() => _AnimToggleState();
}

class _AnimToggleState extends State<_AnimToggle> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: widget.on ? 1.0 : 0.0,
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void didUpdateWidget(_AnimToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.on != widget.on) {
      if (widget.on) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final w = r.isSmall ? 44.0 : 50.0;
    final h = r.isSmall ? 24.0 : 28.0;
    final knob = r.isSmall ? 18.0 : 22.0;

    return GestureDetector(
      onTap: widget.disabled ? null : () => widget.onChange?.call(!widget.on),
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, __) {
          final t = _anim.value;
          final trackColor = Color.lerp(
            widget.disabled ? const Color(0xFF9E9E9E) : const Color(0xFFCDD5E0),
            TC.primary,
            t,
          )!;
          return Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(h / 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Align(
                alignment: Alignment(t * 2.0 - 1.0, 0),
                child: Container(
                  width: knob,
                  height: knob,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1))],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// GREETING
// ═══════════════════════════════════════════════════════════════

String getGreeting() {
  final h = DateTime.now().hour;
  if (h >= 4  && h < 11) return 'SELAMAT PAGI ☀️';
  if (h >= 11 && h < 15) return 'SELAMAT SIANG 🌤';
  if (h >= 15 && h < 18) return 'SELAMAT SORE 🌇';
  return 'SELAMAT MALAM 🌙';
}

// ═══════════════════════════════════════════════════════════════
// HOME SCREEN (root MaterialApp)
// ═══════════════════════════════════════════════════════════════

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _dark = false;
  @override Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true, brightness: Brightness.light,
        scaffoldBackgroundColor: TC.bgLight,
        colorScheme: ColorScheme.fromSeed(seedColor: TC.primary),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true, brightness: Brightness.dark,
        scaffoldBackgroundColor: TC.bgDark,
        colorScheme: ColorScheme.fromSeed(seedColor: TC.primary, brightness: Brightness.dark),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.noScaling),
        child: child!,
      ),
      home: MainShell(
        isDark: _dark, onToggleDark: (v) => setState(() => _dark = v),
        userName: auth.userName, userEmail: auth.userEmail,
        disabilityType: auth.disabilityType ?? 'Tunanetra',
        useVoiceMode: auth.useVoiceMode, useLargeText: auth.useLargeText,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// MAIN SHELL
// ═══════════════════════════════════════════════════════════════

class MainShell extends StatefulWidget {
  final bool isDark; final ValueChanged<bool> onToggleDark;
  final String userName, userEmail, disabilityType;
  final bool useVoiceMode, useLargeText;
  const MainShell({super.key, required this.isDark, required this.onToggleDark,
    required this.userName, required this.userEmail, required this.disabilityType,
    required this.useVoiceMode, required this.useLargeText});
  @override State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  int _tab = 0;
  late PageController _pageController;
  late String _disabilityType;
  int _homeRefreshKey = 0;
  int _marketRefreshKey = 0;
  int _videoRefreshKey = 0;
  int _subRefreshKey = 0;
  bool _profOpen = false, _guideOpen = false;


  String? _snackText;

  bool _voiceMode = true;
  bool _bigText = false;
  bool _vibrate = true;
  bool _highContrast = false;
  bool _notifPush = true;
  bool _promoNotif = true;
  double _fontScale = 1.0;
  String _themeColor = 'Biru';
  String _language = 'Indonesia';

  bool _isRefreshing = false;
  String _editName = '';
  String _editEmail = '';

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  bool _speechAvailable = false;
  bool _isSpeaking = false;
  Timer? _autoRestartTimer;
  Timer? _guideTimer;
  int _guideStep = 0;
  DateTime? _lastActivity;
  bool _isListening = false;
  bool _isTtsSpeaking = false;
  bool _waitingForResponse = false;
  bool _isInitializing = true;
  bool _firstStart = true;

  final List<String> _guidePhrasesLevel1 = [
    'Selamat datang di TUNA, aplikasi aksesibilitas untuk disabilitas.',
    'Saya adalah asisten suara TUNA. Ada yang bisa saya bantu?',
    'Selamat datang! Ucapkan perintah seperti Beranda, Toko, atau Video.',
  ];

  final List<String> _guidePhrasesLevel2 = [
    'Coba ucapkan Beranda, Toko, atau Video.',
    'Anda bisa ucapkan Trixie, Cari, atau Profil.',
    'Coba ucapkan Gelap untuk tema gelap, atau Terang untuk tema terang.',
    'Ucapkan Teks Besar untuk memperbesar tulisan.',
    'Anda bisa ucapkan Pengaturan atau Langganan.',
    'Ucapkan Notifikasi untuk cek pemberitahuan.',
    'Coba ucapkan Bantuan untuk melihat semua perintah.',
  ];

  late AnimationController _blinkCtrl, _guideCtrl, _profCtrl;
  late Animation<double> _guideAnim, _profAnim;

  @override void initState() {
    super.initState();
    _disabilityType = widget.disabilityType;
    _pageController = PageController(initialPage: _tab);
    _editName = widget.userName;
    _editEmail = widget.userEmail;
    _blinkCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
    _guideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _profCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _guideAnim = CurvedAnimation(parent: _guideCtrl, curve: Curves.easeOutCubic);
    _profAnim  = CurvedAnimation(parent: _profCtrl,  curve: Curves.easeOutCubic);
    _initTts();
    _initSpeechAndStartContinuousListening();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage(_language == 'Indonesia' ? 'id-ID' : 'en-US');
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
    _flutterTts.setCompletionHandler(() async {
      _isTtsSpeaking = false; 
      _isSpeaking = false; 
      _waitingForResponse = false;
      if (mounted) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted && !_isTtsSpeaking) {
          _ensureContinuousListening();
        }
      }
    });
  }

  Future<void> _initSpeechAndStartContinuousListening() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'notListening' && !_isTtsSpeaking && mounted && !_isInitializing) {
          _ensureContinuousListening();
        }
      },
      onError: (error) {
        if (!mounted) return;
        if (!_isTtsSpeaking && mounted) {
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted && !_isTtsSpeaking) _ensureContinuousListening();
          });
        }
      },
    );
    _isInitializing = false;
    
    if (mounted && _speechAvailable) { 
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted && !_isTtsSpeaking) {
        await _ensureContinuousListening();
        
        _guideTimer = Timer(const Duration(seconds: 5), () { 
          if (mounted && !_isTtsSpeaking && _speechAvailable && !_isSpeaking && !_isInitializing && _firstStart) {
            _firstStart = false;
            _triggerWelcomeGuide(); 
          }
        });
      }
    }
  }

  Future<void> _ensureContinuousListening() async {
    if (_isTtsSpeaking || !_speechAvailable || _isInitializing) return;
    if (_speech.isListening) { 
      _isListening = true; 
      return; 
    }
    if (!mounted) return;
    _autoRestartTimer?.cancel();
    try {
      _isListening = true;
      await _speech.listen(
        localeId: _language == 'Indonesia' ? 'id_ID' : 'en_US',
        listenMode: stt.ListenMode.confirmation,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        cancelOnError: false,
        onResult: (result) {
          if (!mounted) return;
          if (_isTtsSpeaking) return;
          final word = result.recognizedWords.toLowerCase().trim();
          if (word.isNotEmpty) { 
            _lastActivity = DateTime.now(); 
            _resetGuideTimer(); 
          }
          if (result.finalResult && word.isNotEmpty && !_isTtsSpeaking) {
            _matchAndExec(word);
          }
        },
      );
    } catch (e) {
      if (!_isTtsSpeaking && mounted && !_isInitializing) {
        _autoRestartTimer = Timer(const Duration(seconds: 2), _ensureContinuousListening);
      }
    }
  }

  void _resetGuideTimer() {
    _guideTimer?.cancel(); 
    _waitingForResponse = false;
    _guideTimer = Timer(const Duration(seconds: 8), () { 
      if (mounted && !_isTtsSpeaking && _speechAvailable && !_isSpeaking && !_isInitializing) {
        _triggerFirstGuide(); 
      }
    });
  }

  Future<void> _triggerWelcomeGuide() async {
    if (!mounted || _isTtsSpeaking || _isSpeaking || _isInitializing) return;
    if (_speech.isListening) { 
      await _speech.stop(); 
      _isListening = false; 
    }
    _isTtsSpeaking = true; 
    _isSpeaking = true; 
    _waitingForResponse = true;
    final phrase = _guidePhrasesLevel1[0];
    try {
      await _flutterTts.speak(phrase);
      Future.delayed(const Duration(seconds: 6), () { 
        if (mounted && !_isTtsSpeaking && _waitingForResponse && !_hasRecentActivity()) {
          _triggerSecondGuide(); 
        }
      });
    } catch (e) {
      _isTtsSpeaking = false; 
      _isSpeaking = false; 
      _waitingForResponse = false;
      if (mounted && !_isInitializing) { 
        _ensureContinuousListening(); 
      }
    }
  }

  Future<void> _triggerFirstGuide() async {
    if (!mounted || _isTtsSpeaking || _isSpeaking || _isInitializing) return;
    if (_speech.isListening) { 
      await _speech.stop(); 
      _isListening = false; 
    }
    _isTtsSpeaking = true; 
    _isSpeaking = true; 
    _waitingForResponse = true;
    final phrase = _guidePhrasesLevel1[_guideStep % _guidePhrasesLevel1.length]; 
    _guideStep++;
    try {
      await _flutterTts.speak(phrase);
      Future.delayed(const Duration(seconds: 6), () { 
        if (mounted && !_isTtsSpeaking && _waitingForResponse && !_hasRecentActivity()) {
          _triggerSecondGuide(); 
        }
      });
    } catch (e) {
      _isTtsSpeaking = false; 
      _isSpeaking = false; 
      _waitingForResponse = false;
      if (mounted && !_isInitializing) { 
        _ensureContinuousListening(); 
      }
    }
  }

  Future<void> _triggerSecondGuide() async {
    if (!mounted || _isTtsSpeaking || _isSpeaking || _isInitializing) return;
    if (_speech.isListening) { 
      await _speech.stop(); 
      _isListening = false; 
    }
    _isTtsSpeaking = true; 
    _isSpeaking = true; 
    _waitingForResponse = false;
    final phrase = _guidePhrasesLevel2[_guideStep % _guidePhrasesLevel2.length]; 
    _guideStep++;
    try { 
      await _flutterTts.speak(phrase); 
    } catch (e) { 
      _isTtsSpeaking = false; 
      _isSpeaking = false; 
      if (mounted && !_isInitializing) { 
        _ensureContinuousListening(); 
      } 
    }
  }

  bool _hasRecentActivity() {
    if (_lastActivity == null) return false;
    return DateTime.now().difference(_lastActivity!) < const Duration(seconds: 3);
  }

  // ── TOGGLE MIC (button only, no voice command) ──────────────
  Future<void> _toggleListen() async {
    if (_speech.isListening) { 
      await _speech.stop(); 
      if (_isTtsSpeaking) {
        await _flutterTts.stop();
        _isTtsSpeaking = false;
        _isSpeaking = false;
        _waitingForResponse = false;
      }
    } else {
      _ensureContinuousListening();
    }
  }

  Future<void> _showComingSoon(String featureName) async {
    _showSnackBar('$featureName akan segera hadir!');
    if (!_isTtsSpeaking) {
      if (_speech.isListening) { 
        await _speech.stop(); 
        _isListening = false; 
      }
      _isTtsSpeaking = true; 
      _isSpeaking = true;
      await _flutterTts.speak('$featureName akan segera hadir');
    }
  }

  void _matchAndExec(String words) {
    final sorted = voiceMap.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final key in sorted) {
      if (words.contains(key)) { 
        execVoiceCmd(key); 
        return; 
      }
    }
    _showSnackBar('Perintah tidak dikenali');
    if (!_isTtsSpeaking) {
      _speakAsync('Maaf, perintah "$words" tidak dikenali. Ucapkan bantuan untuk melihat daftar perintah.');
    }
  }

  Future<void> _speakAsync(String text) async {
    if (_isTtsSpeaking) return;
    if (_speech.isListening) { 
      await _speech.stop(); 
      _isListening = false; 
    }
    _isTtsSpeaking = true; 
    _isSpeaking = true;
    await _flutterTts.speak(text);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _isInitializing = true;
    _blinkCtrl.dispose(); 
    _guideCtrl.dispose(); 
    _profCtrl.dispose();
    _autoRestartTimer?.cancel(); 
    _guideTimer?.cancel();
    _speech.stop(); 
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _doRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) setState(() {
      _isRefreshing = false;
      switch (_tab) {
        case 0: _homeRefreshKey++; break;
        case 1: _marketRefreshKey++; break;
        case 2: _videoRefreshKey++; break;
        case 3: _subRefreshKey++; break;
      }
    });
    if (_vibrate) _vibrateFeedback();
  }

  void _vibrateFeedback() {
    HapticFeedback.lightImpact();
  }

  void _showSnackBar(String msg) {
    setState(() => _snackText = msg);
    Future.delayed(const Duration(milliseconds: 2600), () { 
      if (mounted) setState(() => _snackText = null); 
    });
  }

  void openGuide() { setState(() => _guideOpen = true); _guideCtrl.forward(from: 0); }
  void closeGuide() { _guideCtrl.reverse().then((_) { if (mounted) setState(() => _guideOpen = false); }); }
  void openProf() { setState(() => _profOpen = true); _profCtrl.forward(from: 0); }
  void closeProf() { _profCtrl.reverse().then((_) { if (mounted) setState(() => _profOpen = false); }); }

  void _openTrixie() {
    Navigator.of(context, rootNavigator: false).push(
      PageRouteBuilder(
        barrierColor: Colors.transparent,
        opaque: false,
        pageBuilder: (_, animation, __) => TrixieScreen(
          isDark: _darkMode,
          userName: _editName,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void execVoiceCmd(String key) {
    final cmd = voiceMap[key];
    if (cmd == null) {
      _showSnackBar('Perintah tidak dikenali');
      return;
    }
    if (_vibrate) _vibrateFeedback();
    final t = cmd['target'] as String;
    
    if (t == 'camera' || t == 'chat') {
      _showComingSoon(cmd['say'] ?? 'Fitur ini');
      return;
    }
    
    if (t == 'trixie') {
      _openTrixie();
      return;
    }
    
    if (t == 'darkmode') {
      widget.onToggleDark(true);
      _showSnackBar('Mode gelap diaktifkan');
      _speakAsync('Mode gelap diaktifkan');
      return;
    }
    if (t == 'lightmode') {
      widget.onToggleDark(false);
      _showSnackBar('Mode terang diaktifkan');
      _speakAsync('Mode terang diaktifkan');
      return;
    }
    
    if (t == 'bigtext_on') {
      setState(() => _bigText = true);
      _showSnackBar('Mode teks besar diaktifkan');
      _speakAsync('Mode teks besar diaktifkan');
      return;
    }
    if (t == 'bigtext_off') {
      setState(() => _bigText = false);
      _showSnackBar('Mode teks besar dinonaktifkan');
      _speakAsync('Mode teks besar dinonaktifkan');
      return;
    }

    if (t == 'voice_on') {
      setState(() => _voiceMode = true);
      _showSnackBar('Mode suara diaktifkan');
      _speakAsync('Mode suara diaktifkan');
      return;
    }
    if (t == 'voice_off') {
      setState(() => _voiceMode = false);
      _showSnackBar('Mode suara dinonaktifkan');
      return;
    }
    if (t == 'vibrate_on') {
      setState(() => _vibrate = true);
      _showSnackBar('Getaran diaktifkan');
      _speakAsync('Getaran diaktifkan');
      return;
    }
    if (t == 'vibrate_off') {
      setState(() => _vibrate = false);
      _showSnackBar('Getaran dinonaktifkan');
      _speakAsync('Getaran dinonaktifkan');
      return;
    }
    if (t == 'contrast_on') {
      setState(() => _highContrast = true);
      _showSnackBar('Kontras tinggi diaktifkan');
      _speakAsync('Kontras tinggi diaktifkan');
      return;
    }
    if (t == 'contrast_off') {
      setState(() => _highContrast = false);
      _showSnackBar('Kontras tinggi dinonaktifkan');
      _speakAsync('Kontras tinggi dinonaktifkan');
      return;
    }
    if (t == 'lang_id') {
      setState(() => _language = 'Indonesia');
      _showSnackBar('Bahasa diubah ke Indonesia');
      _speakAsync('Bahasa Indonesia diaktifkan');
      return;
    }
    if (t == 'lang_en') {
      setState(() => _language = 'English');
      _showSnackBar('Language changed to English');
      return;
    }
    if (t == 'logout') {
      _showSnackBar('Silakan konfirmasi logout di profil');
      _speakAsync('Silakan buka profil untuk logout');
      return;
    }
    
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      if (t == '__profile') Scaffold.of(context).openDrawer();
      else if (t == '__guide') openGuide();
      else if (t == '__faq') _push(_FaqPage(isDark: _darkMode, onSnack: _showSnackBar));
      else if (t == 'home') { if (_tab == 0) _doRefresh(); else _pageController.animateToPage(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut); }
      else if (t == 'market') _pageController.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      else if (t == 'video') _pageController.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      else if (t == 'subscription') _pageController.animateToPage(3, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      else if (t == 'notif') _push(_NotifPage(isDark: _darkMode, onSnack: _showSnackBar, onVibrate: _vibrate ? _vibrateFeedback : null));
      else if (t == 'setting') _push(_SettingPage(
        isDark: _darkMode, onToggleDark: widget.onToggleDark, onSnack: _showSnackBar, onVibrate: _vibrate ? _vibrateFeedback : null,
        voiceMode: _voiceMode, bigText: _bigText, vibrate: _vibrate, highContrast: _highContrast, fontScale: _fontScale,
        themeColor: _themeColor, language: _language, notifPush: _notifPush, promoNotif: _promoNotif,
        onSaveSettings: _onSaveSettings, onSaveProfile: _onSaveProfile, userName: _editName, userEmail: _editEmail));
      else if (t == 'search') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar));
      else if (t == 'cari_kacamata') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar, initialQuery: 'kacamata'));
      else if (t == 'cari_tongkat') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar, initialQuery: 'tongkat'));
      else if (t == 'cari_dengar') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar, initialQuery: 'alat bantu dengar'));
      else if (t == 'cari_aac') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar, initialQuery: 'AAC'));
      else if (t == 'cari_braille') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar, initialQuery: 'braille'));
      else if (t == 'cari_speech') _push(_SearchPage(isDark: _darkMode, onSnack: _showSnackBar, initialQuery: 'speech generator'));
      else if (t == 'video_tunanetra') _push(_VideoPage(isDark: _darkMode, onSnack: _showSnackBar, onRefresh: _doRefresh, initialQuery: 'tunanetra'));
      else if (t == 'video_tunarungu') _push(_VideoPage(isDark: _darkMode, onSnack: _showSnackBar, onRefresh: _doRefresh, initialQuery: 'tunarungu'));
      else if (t == 'video_tunawicara') _push(_VideoPage(isDark: _darkMode, onSnack: _showSnackBar, onRefresh: _doRefresh, initialQuery: 'tunawicara'));
      else if (t == 'video_tips') _push(_VideoPage(isDark: _darkMode, onSnack: _showSnackBar, onRefresh: _doRefresh, initialQuery: 'tips'));
    });
  }

  void _onSaveSettings({bool? voiceMode, bool? bigText, bool? vibrate, bool? highContrast, double? fontScale, String? themeColor, String? language, bool? notifPush, bool? promoNotif}) {
    
    setState(() {
      if (voiceMode != null) _voiceMode = voiceMode; if (bigText != null) _bigText = bigText;
      if (vibrate != null) _vibrate = vibrate; if (highContrast != null) _highContrast = highContrast;
      if (fontScale != null) _fontScale = fontScale; if (themeColor != null) _themeColor = themeColor;
      if (language != null) _language = language;
      if (notifPush != null) _notifPush = notifPush;
      if (promoNotif != null) _promoNotif = promoNotif;
    });
  }

  void _onSaveProfile({String? name, String? email}) {
    setState(() { if (name != null) _editName = name; if (email != null) _editEmail = email; });
  }

  void _push(Widget p) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => p,
    ),
  );
  bool get _darkMode => widget.isDark;
  bool get isDark => _darkMode;

  String get _initials {
    final parts = _editName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return _editName.isNotEmpty ? _editName[0].toUpperCase() : '?';
  }
  String get _shortName => _editName.split(' ').first;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: isDark ? TC.bgDark : TC.bgLight,
      drawerEdgeDragWidth: _tab == 0 ? MediaQuery.of(context).size.width * 0.25 : 0,
      drawer: Drawer(
        child: prof.ProfileScreen(
          onGoNotif: () => _push(_NotifPage(isDark: _darkMode, onSnack: _showSnackBar, onVibrate: _vibrate ? _vibrateFeedback : null)),
        ),
      ),
      body: Stack(children: [
        Column(children: [
          Expanded(
            child: PageView( 
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                if (_tab != i) {
                  setState(() {
                    _tab = i;
                    if (_profOpen) closeProf();
                  });
                }
              },
              children: [
                _HomePage(
                  key: ValueKey(_homeRefreshKey), isDark: isDark, blinkCtrl: _blinkCtrl, onSnack: _showSnackBar,
                  userName: _editName, shortName: _shortName, greeting: getGreeting(),
                  disabilityType: _disabilityType, bigText: _bigText, fontScale: _fontScale,
                  voiceMode: _voiceMode,
                  onToggleVoice: (val) {
                    setState(() => _voiceMode = val);
                    if (!val) {
                      if (_speech.isListening) _speech.stop();
                      setState(() => _isListening = false);
                    } else {
                      _ensureContinuousListening();
                    }
                  },
                  onChangeDisability: (val) {
                    setState(() => _disabilityType = val);
                  },
                  onOpenGuide: openGuide, onGoTrixie: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TrixieScreen(isDark: isDark))),
                  onGoMarket: () => _pageController.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
                  onGoVideo: () => _pageController.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
                  onGoNotif: () => _push(_NotifPage(isDark: isDark, onSnack: _showSnackBar, onVibrate: _vibrate ? _vibrateFeedback : null)),
                  onGoSearch: () => _push(_SearchPage(isDark: isDark, onSnack: _showSnackBar)),
                  onRefresh: _doRefresh,
                ),
                const ChatListScreen(),
                _MarketPage(key: ValueKey(_marketRefreshKey), onSnack: _showSnackBar, isDark: isDark, onVibrate: _vibrate ? _vibrateFeedback : null, onRefresh: _doRefresh),
                EarbookScreen(isDark: isDark),
              ],
            ),
          ),
          _BottomNav(tab: _tab, profActive: _profOpen, isDark: isDark,
            onTab: (i) {
              if (i == _tab) {
                _doRefresh();
              } else {
                _pageController.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOutQuad);
              }
            },
            onProf: () {}, 
            onAI: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TrixieScreen(isDark: isDark))),
          ),
        ]),
        if (_snackText != null)
          Positioned(bottom: r.bottomNavH + 20, left: r.hPad, right: r.hPad,
            child: _Snack(text: _snackText!)),
     
        
        // Pastikan di bawah ini langsung lanjut ke _BottomNav( ... )
        if (_profOpen) ...[
          GestureDetector(onTap: closeProf, child: AnimatedBuilder(animation: _profAnim, builder: (_, __) => Container(color: Color.fromRGBO(0,0,0,0.65*_profAnim.value)))),
          Positioned(bottom: 0, left: 0, right: 0,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0,1), end: Offset.zero).animate(_profAnim),
              child: _ProfileSheet(
                isDark: isDark, onClose: closeProf, onSnack: _showSnackBar,
                userName: _editName, userEmail: _editEmail,
                disabilityType: widget.disabilityType, initials: _initials,
                onSettings: () { closeProf(); _push(_SettingPage(
                  isDark: isDark, onToggleDark: widget.onToggleDark, onSnack: _showSnackBar, onVibrate: _vibrate ? _vibrateFeedback : null,
                  voiceMode: _voiceMode, bigText: _bigText, vibrate: _vibrate, highContrast: _highContrast, fontScale: _fontScale,
                  themeColor: _themeColor, language: _language, notifPush: _notifPush, promoNotif: _promoNotif,
                  onSaveSettings: _onSaveSettings, onSaveProfile: _onSaveProfile, userName: _editName, userEmail: _editEmail)); },
                onSub: () { closeProf(); _pageController.animateToPage(3, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut); },
                onEditProfile: () { closeProf(); _push(_EditProfilePage(isDark: isDark, onSnack: _showSnackBar, name: _editName, email: _editEmail, onSave: _onSaveProfile)); },
              ),
            ),
          ),
        ],
        if (_guideOpen) ...[
          GestureDetector(onTap: closeGuide, child: AnimatedBuilder(animation: _guideAnim, builder: (_, __) => Container(color: Color.fromRGBO(0,0,0,0.7*_guideAnim.value)))),
          Positioned(bottom: 0, left: 0, right: 0,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0,1), end: Offset.zero).animate(_guideAnim),
              child: _VoiceGuideSheet(isDark: isDark, onClose: closeGuide, onCmd: (k) { closeGuide(); execVoiceCmd(k); }),
            ),
          ),
        ],
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// BOTTOM NAV
// ═══════════════════════════════════════════════════════════════

class _BottomNav extends StatelessWidget {
  final int tab; final bool profActive, isDark;
  final ValueChanged<int> onTab;
  final VoidCallback onProf;   // akun (pojok kanan)
  final VoidCallback onAI;     // AI Trixie (tengah)
  const _BottomNav({required this.tab, required this.profActive, required this.isDark, required this.onTab, required this.onProf, required this.onAI});

  @override Widget build(BuildContext context) {
    final r = context.r;
    final bg  = isDark ? TC.cardDark : Colors.white;
    final brd = isDark ? TC.borderDark : TC.borderLight;
    final sub = isDark ? TC.subDark : TC.subLight;
    final bp  = MediaQuery.of(context).padding.bottom;
    final labelSize = r.isSmall ? 10.0 : 11.0;
    final iconSize  = r.isSmall ? 22.0 : 26.0;
    final navH      = r.bottomNavH;

    Widget ni(IconData icon, String label, int idx) {
      final on = tab == idx;
      return Semantics(
        button: true,
        label: '$label ${on ? "aktif" : ""}',
        selected: on,
        child: _PressBtn(
          onTap: () => onTab(idx),
          child: SizedBox(
            width: r.isSmall ? 60 : 70,
            child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: on ? TC.primary : sub, size: iconSize),
              const SizedBox(height: 3),
              Text(label, style: TextStyle(color: on ? TC.primary : sub, fontSize: labelSize, fontWeight: on ? FontWeight.w700 : FontWeight.w600)),
            ])),
        ),
      );
    }

    final fabSize = r.isSmall ? 50.0 : 58.0;
    final fabTop  = r.isSmall ? -16.0 : -20.0;

    return Container(
      decoration: BoxDecoration(color: bg, border: Border(top: BorderSide(color: brd, width: 1))),
      child: Padding(padding: EdgeInsets.only(bottom: bp), child: SizedBox(height: navH,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.center, children: [
            ni(Icons.home_rounded,        'Beranda', 0),
            ni(Icons.chat_bubble_rounded, 'Chat',    1),
            SizedBox(width: fabSize + 14),
            ni(Icons.grid_view_rounded,   'Katalog', 2),
            ni(Icons.headphones_rounded,  'Earbook', 3),
          ]),
          // FAB tengah — shortcut AI Trixie
          Positioned(top: fabTop, child: _PressBtn(
            onTap: onAI,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300), curve: const ElasticOutCurve(0.8),
                width: fabSize, height: fabSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4DA3F2), Color(0xFF2B8BE6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: isDark ? TC.cardDark : Colors.white, width: 3),
                  boxShadow: const [BoxShadow(color: Color(0x554DA3F2), blurRadius: 12, offset: Offset(0, 4))],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/tuna.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Icon(Icons.auto_awesome, color: Colors.white, size: r.isSmall ? 22 : 26),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text('Trixie', style: TextStyle(color: TC.primary, fontSize: labelSize, fontWeight: FontWeight.w600)),
            ]),
          )),
        ]),
      )),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HOME PAGE
// ═══════════════════════════════════════════════════════════════

class _ProdData {
  final String cat, name, price; final bool isBest; final IconData icon; final Color iconColor;
  const _ProdData(this.cat, this.name, this.price, this.isBest, this.icon, {required this.iconColor});
}

class _HomePage extends StatefulWidget {
  final bool isDark; final AnimationController blinkCtrl;
  final Function(String) onSnack;
  final String userName, shortName, greeting, disabilityType;
  final bool bigText; final double fontScale;
  final bool voiceMode;
  final ValueChanged<bool> onToggleVoice;
  final ValueChanged<String> onChangeDisability;
  final VoidCallback onOpenGuide, onGoTrixie, onGoMarket, onGoVideo, onGoNotif, onGoSearch;
  final Future<void> Function() onRefresh;
  const _HomePage({super.key, required this.isDark, required this.blinkCtrl, required this.onSnack,
    required this.userName, required this.shortName, required this.greeting, required this.disabilityType,
    required this.voiceMode, required this.onToggleVoice, required this.onChangeDisability,
    required this.onOpenGuide, required this.onGoTrixie, required this.onGoMarket,
    required this.onGoVideo, required this.onGoNotif, required this.onGoSearch, required this.onRefresh,
    this.bigText = false, this.fontScale = 1.0});
  @override State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;

  final PageController _newsCtrl = PageController(viewportFraction: 0.9);
  Timer? _newsTimer;

  @override
  void initState() {
    super.initState();
    _newsTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_newsCtrl.hasClients) {
        int nextPage = _newsCtrl.page!.round() + 1;
        if (nextPage >= 7) nextPage = 0;
        _newsCtrl.animateToPage(nextPage, duration: const Duration(milliseconds: 600), curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _newsTimer?.cancel();
    _newsCtrl.dispose();
    super.dispose();
  }

  static const _products = [
    _ProdData('PENGLIHATAN','Kacamata Braille Digital','Rp 2,45 jt',true, Icons.visibility,        iconColor: Color(0xFF1E88FF)),
    _ProdData('PENDENGARAN','Alat Bantu Dengar Premium','Rp 1,85 jt',false,Icons.hearing,          iconColor: Color(0xFF00838F)),
    _ProdData('MOBILITAS',  'Tongkat Pintar Ultrasonik','Rp 980 rb', true, Icons.accessibility_new,iconColor: Color(0xFF7B1FA2)),
    _ProdData('TUNAWICARA', 'Speech Generator Pro',     'Rp 1,2 jt', false,Icons.record_voice_over,iconColor: Color(0xFFE65100)),
  ];

  @override Widget build(BuildContext context) {
    super.build(context);
    final r   = context.r;
    final bg  = widget.isDark ? TC.bgDark  : TC.bgLight;
    final card= widget.isDark ? TC.cardDark: TC.cardLight;
    final brd = widget.isDark ? TC.borderDark : TC.borderLight;
    final txt = widget.isDark ? TC.txtDark : TC.txtLight;
    final sub = widget.isDark ? TC.subDark : TC.subLight;
    final tp  = r.padding.top;

    return Container(color: bg, child: RefreshIndicator(
      onRefresh: widget.onRefresh, color: TC.primary,
      backgroundColor: widget.isDark ? TC.cardDark : Colors.white, displacement: 60,
      child: CustomScrollView(physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), slivers: [

        SliverToBoxAdapter(child: Container(
          padding: EdgeInsets.fromLTRB(r.hPad, tp + r.spMd, r.hPad, r.spMd),
          decoration: BoxDecoration(gradient: widget.isDark ? null : TC.hdrGrad, color: widget.isDark ? TC.primaryDark : null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Container(width: 10, height: 10, decoration: const BoxDecoration(shape: BoxShape.circle, color: TC.green)), SizedBox(width: r.isSmall ? 6 : 8), Text(widget.greeting, style: TextStyle(color: Colors.white, fontSize: r.sp(11), fontWeight: FontWeight.w800, letterSpacing: 0.8))]),
            SizedBox(height: 3),
            Text(widget.userName, style: TextStyle(color: Colors.white, fontSize: r.sp(widget.bigText ? 20 : 24), fontWeight: FontWeight.w900, letterSpacing: -0.3)),
            SizedBox(height: r.spMd),
            Row(children: [
              Expanded(child: _PressBtn(onTap: widget.onGoSearch, child: Container(
                padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 11 : 14),
                decoration: BoxDecoration(color: Color(0x2EFFFFFF), border: Border.all(color: Color(0x4CFFFFFF)), borderRadius: BorderRadius.circular(r.radiusMd)),
                child: Row(children: [
                  Icon(Icons.search, color: Color(0xB2FFFFFF), size: r.iconSm),
                  SizedBox(width: r.isSmall ? 8 : 10),
                  Flexible(child: Text('Cari layanan, produk, video...', style: TextStyle(color: Color(0x8CFFFFFF), fontSize: r.sp(13)), overflow: TextOverflow.ellipsis)),
                ]),
              ))),
            ]),
          ]),
        )),

        // ── Accessibility Bar ─────────────────────────────────
        SliverToBoxAdapter(child: Builder(builder: (ctx) {
          final a11y = ctx.watch<AccessibilityProvider>();
          if (a11y.focusMode) return const SizedBox.shrink();
          return const AccessibilityBar();
        })),

        SliverToBoxAdapter(child: _SectionHeader(
          title: 'Layanan Utama', subtitle: 'Ketuk atau ucapkan nama layanan',
          onSeeAll: null, titleColor: txt, subtitleColor: sub,
        )),
        SliverPadding(padding: EdgeInsets.symmetric(horizontal: r.hPad - 2), sliver: SliverToBoxAdapter(child: Column(children: [
          Row(children: [
            Expanded(child: _ServiceCard(
              Icons.camera_alt_outlined,
              'Point\nOf View',
              txt, card, brd,
              () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CameraOnPointHomeScreen())),
              r,
            )),
            SizedBox(width: r.isSmall ? 8 : 12),
            Expanded(child: _ServiceCard(
              Icons.waving_hand,
              'Sign\nBridge',
              txt, card, brd,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const sb.HomeScreen()),
                );
              },
              r,
            )),
          ]),
          SizedBox(height: r.isSmall ? 8 : 12),
          Row(children: [
            Expanded(child: _ServiceCard(Icons.school_rounded, 'Kelas\nInklusi', txt, card, brd, () => Navigator.push(context, MaterialPageRoute(builder: (_) => InclusiveClassScreen(isDark: widget.isDark))), r)),
            SizedBox(width: r.isSmall ? 8 : 12),
            Expanded(child: _ServiceCard(Icons.local_hospital_rounded, 'Medi\nTrack', txt, card, brd, () => Navigator.push(context, MaterialPageRoute(builder: (_) => TunaMedScreen(isDark: widget.isDark))), r)),
          ]),
          SizedBox(height: r.isSmall ? 8 : 12),

          _PressBtn(onTap: widget.onGoTrixie, child: Container(
            padding: EdgeInsets.all(r.isSmall ? 14 : 18),
            decoration: BoxDecoration(
              gradient: TC.blueGrad,
              borderRadius: BorderRadius.circular(r.radiusMd),
              boxShadow: [BoxShadow(color: TC.primary.withAlpha(70), blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              Container(
                width: r.isSmall ? 50 : 60, height: r.isSmall ? 50 : 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x33FFFFFF),
                  border: Border.all(color: Color(0x4CFFFFFF), width: 2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/tuna.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(Icons.auto_awesome, color: Colors.white, size: r.isSmall ? 22 : 28),
                  ),
                ),
              ),
              SizedBox(width: r.isSmall ? 10 : 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('AI Trixie', style: TextStyle(color: Colors.white, fontSize: r.sp(16), fontWeight: FontWeight.w900)),
                  SizedBox(width: 7),
                  Container(padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: Color(0x40FFFFFF), borderRadius: BorderRadius.circular(6)), child: Text('BETA', style: TextStyle(color: Colors.white, fontSize: r.sp(9), fontWeight: FontWeight.w800, letterSpacing: 0.5))),
                ]),
                SizedBox(height: 3),
                Text('Asisten AI aksesibilitas TUNA', style: TextStyle(color: Colors.white70, fontSize: r.sp(12))),
                SizedBox(height: 2),
                Text('Ucapkan "Trixie" atau ketuk →', style: TextStyle(color: Color(0xB3FFFFFF), fontSize: r.sp(11))),
              ])),
              Container(
                padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 10 : 14, vertical: r.isSmall ? 8 : 10),
                decoration: BoxDecoration(color: Color(0x38FFFFFF), borderRadius: BorderRadius.circular(22), border: Border.all(color: Color(0x59FFFFFF))),
                child: Row(children: [
                  Text('Buka', style: TextStyle(color: Colors.white, fontSize: r.sp(12), fontWeight: FontWeight.w700)),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
                ]),
              )]),
          )),
        ]))),

        SliverToBoxAdapter(child: _SectionHeader(
          title: 'Berita Terkini',
          subtitle: 'Kabar terbaru seputar aksesibilitas',
          onSeeAll: () => widget.onSnack('Buka semua berita'),
          titleColor: txt,
          subtitleColor: sub,
        )),
        SliverToBoxAdapter(
          child: SizedBox(
            height: r.isSmall ? 150 : 180,
            child: PageView.builder(
              controller: _newsCtrl,
              itemCount: 7,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (ctx, i) {
                final banners = [
                  {'title': 'Fitur Meditrack Resmi Hadir\nBantu Pantau Kesehatanmu!', 'color': TC.primary},
                  {'title': 'Workshop Bahasa Isyarat\nNasional Digelar Minggu Depan', 'color': const Color(0xFF00838F)},
                  {'title': 'Layanan Kelas Inklusi\nKini Tersedia untuk Pelajar', 'color': const Color(0xFFE65100)},
                  {'title': '10 Tips Aman Bermobilitas\ndi Perkotaan Tanpa Pendamping', 'color': const Color(0xFF7B1FA2)},
                  {'title': 'Beasiswa Disabilitas 2026\nTelah Dibuka! Simak Syaratnya', 'color': const Color(0xFF2E7D32)},
                  {'title': 'Komunitas Tuna Karya\nMenggelar Pameran Seni Mandiri', 'color': const Color(0xFFFBC02D)},
                  {'title': 'Aplikasi SignBridge Terpilih\nSebagai Finalis Innovation Expo', 'color': const Color(0xFFC2185B)},
                ];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: banners[i]['color'] as Color,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: (banners[i]['color'] as Color).withAlpha(60), blurRadius: 10, offset: const Offset(0, 4))
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.white.withAlpha(50), borderRadius: BorderRadius.circular(6)),
                                child: const Text('INFO TERBARU', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                              ),
                              const SizedBox(height: 12),
                              Text(banners[i]['title'] as String, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, height: 1.3)),
                            ],
                          ),
                        ),
                        const Icon(Icons.newspaper_rounded, color: Colors.white54, size: 48),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        SliverToBoxAdapter(child: _SectionHeader(
          title: 'Video Edukasi', subtitle: 'Belajar bersama TUNA',
          onSeeAll: widget.onGoVideo, titleColor: txt, subtitleColor: sub,
        )),
        SliverPadding(padding: EdgeInsets.fromLTRB(r.hPad, 0, r.hPad, 120), sliver: SliverList(delegate: SliverChildListDelegate([
          _VCard(tag:'Tunanetra',  tc:TC.primary,           tb:const Color(0x151E88FF), title:'Cara Menggunakan Pembaca Layar',      views:'12.4K', dur:'8:32',  dk:widget.isDark, r:r),
          SizedBox(height: r.isSmall ? 8 : 12),
          _VCard(tag:'Tunarungu', tc:const Color(0xFFE65100),tb:const Color(0x15FF8C42),title:'Belajar Bahasa Isyarat Indonesia',     views:'28.1K', dur:'15:20', dk:widget.isDark, r:r),
          SizedBox(height: r.isSmall ? 8 : 12),
          _VCard(tag:'Tunawicara',tc:TC.teal,               tb:const Color(0x1500BCD4), title:'Mengenal Alat Bantu Komunikasi AAC', views:'7.3K',  dur:'10:15', dk:widget.isDark, r:r),
          SizedBox(height: r.isSmall ? 8 : 12),
          _VCard(tag:'Tips',      tc:const Color(0xFF2E7D32),tb:const Color(0x154CAF50), title:'Tips Navigasi Kota untuk Tunanetra', views:'9.8K',  dur:'11:45', dk:widget.isDark, r:r),
        ]))),
      ]),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════
// SECTION HEADER
// ═══════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onSeeAll;
  final Color titleColor;
  final Color subtitleColor;

  const _SectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onSeeAll,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // kiri (judul + subtitle)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 14,
                ),
              ),
            ],
          ),

          // kanan (tombol)
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Text('Lihat Semua'),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// FAQ PAGE — REDESIGNED
// ═══════════════════════════════════════════════════════════════

class _FaqPage extends StatefulWidget {
  final bool isDark; final Function(String) onSnack;
  const _FaqPage({super.key, required this.isDark, required this.onSnack});
  @override State<_FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends State<_FaqPage> {
  int? _expanded;

  final _faqs = [
    {
      'icon': Icons.mic_rounded,
      'color': const Color(0xFF1E88FF),
      'category': 'Fitur Suara',
      'q': 'Gimana cara pakai fitur suara di TUNA?',
      'a': 'Mikrofon TUNA aktif otomatis begitu kamu buka aplikasinya, jadi kamu tinggal ngomong aja. Ucapkan perintah kayak "Beranda", "Toko", "Video", atau "Trixie". Kalau mau lihat semua perintah yang tersedia, tinggal ketuk tombol 🎙 di pojok kanan bawah atau ucapkan "Bantuan".',
    },
    {
      'icon': Icons.auto_awesome_rounded,
      'color': const Color(0xFF7B1FA2),
      'category': 'AI Trixie',
      'q': 'Apa itu AI Trixie dan buat apa?',
      'a': 'Trixie itu asisten virtual khusus yang dibuat untuk pengguna TUNA. Dia bisa bantu kamu navigasi, jawab pertanyaan seputar aksesibilitas, kasih rekomendasi produk atau video, sampai nemenin ngobrol. Bisa dibuka lewat tombol "AI Trixie" di beranda atau cukup ucapkan "Trixie".',
    },
    {
      'icon': Icons.storefront_rounded,
      'color': const Color(0xFF00838F),
      'category': 'Marketplace',
      'q': 'Gimana cara cari dan beli produk di marketplace?',
      'a': 'Buka halaman Toko, lalu cari produk pakai kolom pencarian di atas. Kamu juga bisa filter berdasarkan kategori kayak Penglihatan, Pendengaran, Tunawicara, atau Mobilitas. Bisa juga pakai perintah suara kayak "Cari kacamata" atau "Cari tongkat" buat langsung ke hasil pencarian.',
    },
    {
      'icon': Icons.play_circle_rounded,
      'color': const Color(0xFFE65100),
      'category': 'Video Edukasi',
      'q': 'Video apa aja yang ada di TUNA?',
      'a': 'Ada banyak konten edukatif untuk berbagai jenis disabilitas. Mulai dari tutorial screen reader untuk tunanetra, pelajaran bahasa isyarat BISINDO untuk tunarungu, panduan alat bantu komunikasi AAC untuk tunawicara, sampai tips navigasi dan teknologi AI terbaru. Tinggal buka tab Video dan pilih kategori yang kamu mau.',
    },
    {
      'icon': Icons.text_fields_rounded,
      'color': const Color(0xFF2E7D32),
      'category': 'Tampilan',
      'q': 'Bisa ga ukuran teksnya diperbesar?',
      'a': 'Bisa! Ucapkan "Teks besar" atau pergi ke Pengaturan → Aksesibilitas → Teks Besar, lalu aktifkan togglenya. Kalau mau lebih fleksibel, ada juga opsi "Skala Font" di pengaturan yang bisa kamu geser sendiri sesuai kebutuhan.',
    },
    {
      'icon': Icons.dark_mode_rounded,
      'color': const Color(0xFF1565E8),
      'category': 'Tampilan',
      'q': 'Gimana cara ganti ke mode gelap?',
      'a': 'Ada dua cara. Pertama lewat suara, ucapkan "Gelap" untuk mode gelap atau "Terang" untuk kembali ke mode terang. Kedua lewat Pengaturan → Tampilan → Mode Gelap, tinggal geser togglenya.',
    },
    {
      'icon': Icons.notifications_rounded,
      'color': const Color(0xFFFFB300),
      'category': 'Notifikasi',
      'q': 'Notifikasi di TUNA ada notifikasi apa aja?',
      'a': 'TUNA bakal kirim notifikasi soal status pesanan dari marketplace, info produk baru yang mungkin relevan buat kamu, update fitur terbaru, dan pengumuman promo. Kamu bisa atur notifikasi mana yang mau diterima di Pengaturan → Notifikasi & Umpan Balik.',
    },
    {
      'icon': Icons.star_rounded,
      'color': const Color(0xFFFF8C42),
      'category': 'Langganan',
      'q': 'Bedanya paket Free sama Premium apa?',
      'a': 'Paket Free sudah cukup untuk penggunaan sehari-hari, tersedia text to speech dasar, AI Trixie versi terbatas, akses marketplace, dan dukungan komunitas. Kalau upgrade ke Premium kamu dapat AI Trixie lengkap tanpa batas, mode offline, tanpa iklan, video edukasi lengkap, dan support prioritas 24/7. Harga mulai Rp 34.000/bulan.',
    },
    {
      'icon': Icons.volume_up_rounded,
      'color': const Color(0xFF00838F),
      'category': 'Fitur Suara',
      'q': 'Perintah suara apa saja yang bisa digunakan?',
      'a': 'Banyak! Navigasi: "Beranda", "Toko", "Video", "Trixie", "Profil", "Notif", "Pengaturan", "Langganan". Pencarian: "Cari", "Cari kacamata", "Cari tongkat", "Cari dengar". Tampilan: "Gelap", "Terang", "Teks besar", "Teks normal". Dan lainnya kayak "Bantuan" untuk lihat panduan lengkap.',
    },
    {
      'icon': Icons.headset_mic_rounded,
      'color': const Color(0xFFE53935),
      'category': 'Dukungan',
      'q': 'Kalau ada masalah atau pertanyaan, bisa hubungi siapa?',
      'a': 'Bisa hubungi tim TUNA lewat email di support@tuna.id. Untuk pengguna Premium, ada jalur support prioritas 24/7. Fitur Call & Chat langsung di dalam aplikasi juga sedang dalam pengembangan dan akan segera hadir.',
    },
  ];

  @override Widget build(BuildContext context) {
    final r = context.r;
    final d = widget.isDark;
    final bg = d ? TC.bgDark : TC.bgLight;
    final card = d ? TC.cardDark : TC.cardLight;
    final brd = d ? TC.borderDark : TC.borderLight;
    final txt = d ? TC.txtDark : TC.txtLight;
    final sub = d ? TC.subDark : TC.subLight;

    // Group by category
    final categories = <String, List<Map<String, dynamic>>>{};
    for (final faq in _faqs) {
      final cat = faq['category'] as String;
      categories.putIfAbsent(cat, () => []);
      categories[cat]!.add(faq);
    }

    return Scaffold(
      backgroundColor: bg,
      body: Column(children: [
        // Header
        Container(
          padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.spLg),
          decoration: BoxDecoration(gradient: d ? null : TC.hdrGrad, color: d ? TC.primaryDark : null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _PressBtn(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: r.iconSm)),
              SizedBox(width: r.isSmall ? 10 : 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Bantuan & FAQ', style: TextStyle(color: Colors.white, fontSize: r.sp(22), fontWeight: FontWeight.w900)),
                Text('Ada yang bisa kami bantu?', style: TextStyle(color: Colors.white70, fontSize: r.sp(12))),
              ])),
            ]),
            SizedBox(height: r.spMd),
            // Voice guide banner
            Container(
              padding: EdgeInsets.all(r.isSmall ? 12 : 14),
              decoration: BoxDecoration(
                color: Color(0x26FFFFFF),
                border: Border.all(color: Color(0x33FFFFFF)),
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              child: Row(children: [
                Container(
                  width: r.isSmall ? 36 : 42, height: r.isSmall ? 36 : 42,
                  decoration: BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
                  child: Icon(Icons.record_voice_over_rounded, color: Colors.white, size: r.isSmall ? 18 : 22),
                ),
                SizedBox(width: r.isSmall ? 10 : 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Panduan Suara Tersedia', style: TextStyle(color: Colors.white, fontSize: r.sp(13), fontWeight: FontWeight.w700)),
                  Text('Ucapkan "Bantuan" kapan saja untuk membuka halaman ini', style: TextStyle(color: Colors.white70, fontSize: r.sp(11), height: 1.4)),
                ])),
              ]),
            ),
          ]),
        ),

        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: EdgeInsets.fromLTRB(r.hPad, r.spMd, r.hPad, 100),
            children: [
              // Quick tips row
              Container(
                margin: EdgeInsets.only(bottom: r.spLg),
                padding: EdgeInsets.all(r.isSmall ? 12 : 16),
                decoration: BoxDecoration(
                  color: d ? Color(0x1A1E88FF) : Color(0xFFEBF4FF),
                  border: Border.all(color: Color(0x331E88FF)),
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.lightbulb_rounded, color: TC.amber, size: r.isSmall ? 16 : 18),
                    SizedBox(width: 8),
                    Text('Tips Cepat', style: TextStyle(color: txt, fontSize: r.sp(13), fontWeight: FontWeight.w700)),
                  ]),
                  SizedBox(height: r.isSmall ? 8 : 10),
                  _quickTip('🎙', 'Ucapkan "Bantuan" untuk buka panduan suara', sub, r),
                  _quickTip('🔍', 'Ucapkan "Cari [nama produk]" untuk cari langsung', sub, r),
                  _quickTip('🌙', 'Ucapkan "Gelap" atau "Terang" untuk ganti tema', sub, r),
                  _quickTip('🤖', 'Ucapkan "Trixie" untuk buka asisten AI', sub, r),
                ]),
              ),

              // Categories and FAQs
              ...categories.entries.map((entry) {
                final catName = entry.key;
                final items = entry.value;
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: r.spSm, top: r.spSm),
                    child: Row(children: [
                      Container(width: 4, height: 16, decoration: BoxDecoration(color: TC.primary, borderRadius: BorderRadius.circular(2))),
                      SizedBox(width: 8),
                      Text(catName.toUpperCase(), style: TextStyle(color: TC.primary, fontSize: r.sp(11), fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                    ]),
                  ),
                  ...items.asMap().entries.map((e) {
                    final globalIndex = e.key;
                    final faq = e.value;
                    final isExpanded = _expanded == globalIndex;
                    final iconColor = faq['color'] as Color;
                    return Container(
                      margin: EdgeInsets.only(bottom: r.isSmall ? 8 : 10),
                      decoration: BoxDecoration(
                        color: card,
                        border: Border.all(
                          color: isExpanded ? TC.primary.withAlpha(80) : brd,
                          width: isExpanded ? 1.5 : 1.5,
                        ),
                        borderRadius: BorderRadius.circular(r.radiusMd),
                        boxShadow: isExpanded ? [BoxShadow(color: TC.primary.withAlpha(20), blurRadius: 12, offset: const Offset(0, 4))] : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(r.radiusMd),
                        child: Column(children: [
                          _PressBtn(
                            onTap: () => setState(() => _expanded = isExpanded ? null : globalIndex),
                            child: Padding(
                              padding: EdgeInsets.all(r.isSmall ? 12 : 16),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(
                                  width: r.isSmall ? 36 : 42, height: r.isSmall ? 36 : 42,
                                  decoration: BoxDecoration(
                                    color: Color.fromRGBO(iconColor.red, iconColor.green, iconColor.blue, 0.12),
                                    borderRadius: BorderRadius.circular(r.radiusSm),
                                  ),
                                  child: Icon(faq['icon'] as IconData, color: iconColor, size: r.isSmall ? 17 : 20),
                                ),
                                SizedBox(width: r.isSmall ? 10 : 14),
                                Expanded(
                                  child: Text(
                                    faq['q'] as String,
                                    style: TextStyle(
                                      color: txt,
                                      fontSize: r.sp(r.isSmall ? 13 : 14),
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8),
                                AnimatedRotation(
                                  turns: isExpanded ? 0.5 : 0.0,
                                  duration: const Duration(milliseconds: 250),
                                  child: Icon(Icons.keyboard_arrow_down_rounded, color: isExpanded ? TC.primary : sub, size: r.isSmall ? 20 : 22),
                                ),
                              ]),
                            ),
                          ),
                          AnimatedCrossFade(
                            firstChild: const SizedBox.shrink(),
                            secondChild: Container(
                              width: double.infinity,
                              padding: EdgeInsets.fromLTRB(
                                r.isSmall ? 12 : 16,
                                0,
                                r.isSmall ? 12 : 16,
                                r.isSmall ? 14 : 16,
                              ),
                              decoration: BoxDecoration(
                                border: Border(top: BorderSide(color: brd, width: 1)),
                              ),
                              child: Padding(
                                padding: EdgeInsets.only(top: r.isSmall ? 10 : 12),
                                child: Text(
                                  faq['a'] as String,
                                  style: TextStyle(
                                    color: sub,
                                    fontSize: r.sp(r.isSmall ? 12 : 13),
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ),
                            crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                            duration: const Duration(milliseconds: 250),
                          ),
                        ]),
                      ),
                    );
                  }),
                  SizedBox(height: r.spSm),
                ]);
              }),

              // Contact section
              Container(
                padding: EdgeInsets.all(r.isSmall ? 14 : 18),
                decoration: BoxDecoration(
                  gradient: TC.blueGrad,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                  boxShadow: [BoxShadow(color: TC.primary.withAlpha(60), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Masih ada pertanyaan?', style: TextStyle(color: Colors.white, fontSize: r.sp(15), fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text('Hubungi tim kami dan kami akan bantu secepat mungkin.', style: TextStyle(color: Colors.white70, fontSize: r.sp(12), height: 1.4)),
                  SizedBox(height: r.spMd),
                  _PressBtn(
                    onTap: () => widget.onSnack('Email: support@tuna.id'),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 14 : 18, vertical: r.isSmall ? 10 : 12),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.email_rounded, color: TC.primaryDark, size: r.isSmall ? 16 : 18),
                        SizedBox(width: 8),
                        Text('support@tuna.id', style: TextStyle(color: TC.primaryDark, fontSize: r.sp(13), fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _quickTip(String emoji, String text, Color sub, R r) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.isSmall ? 4 : 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: TextStyle(fontSize: r.sp(13))),
        SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: sub, fontSize: r.sp(12), height: 1.4))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SEARCH PAGE
// ═══════════════════════════════════════════════════════════════

class _SearchPage extends StatefulWidget {
  final bool isDark; final Function(String) onSnack; final String initialQuery;
  const _SearchPage({super.key, required this.isDark, required this.onSnack, this.initialQuery = ''});
  @override State<_SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<_SearchPage> {
  final _ctrl = TextEditingController(); final _focus = FocusNode(); String _q = '';
  final _all = [
    {'cat':'PENGLIHATAN','name':'Kacamata Braille Digital','price':'Rp 2,45 jt','best':true,'icon':Icons.visibility,'ic':const Color(0xFF1E88FF)},
    {'cat':'PENDENGARAN','name':'Alat Bantu Dengar Premium','price':'Rp 1,85 jt','best':false,'icon':Icons.hearing,'ic':const Color(0xFF00838F)},
    {'cat':'MOBILITAS','name':'Tongkat Pintar Ultrasonik','price':'Rp 980 rb','best':true,'icon':Icons.accessibility_new,'ic':const Color(0xFF7B1FA2)},
    {'cat':'TUNAWICARA','name':'Speech Generator Pro','price':'Rp 1,2 jt','best':false,'icon':Icons.record_voice_over,'ic':const Color(0xFFE65100)},
    {'cat':'TUNAWICARA','name':'AAC Tablet App','price':'Rp 450 rb','best':true,'icon':Icons.tablet_android,'ic':const Color(0xFFE65100)},
    {'cat':'PENGLIHATAN','name':'Keyboard Braille BT','price':'Rp 3,2 jt','best':false,'icon':Icons.keyboard,'ic':const Color(0xFF1E88FF)},
  ];
  List<Map<String,dynamic>> get _filtered => _q.trim().isEmpty ? [] : _all.where((p)=>(p['name']as String).toLowerCase().contains(_q.toLowerCase())||(p['cat']as String).toLowerCase().contains(_q.toLowerCase())).toList().cast();
  @override void initState(){ super.initState(); if (widget.initialQuery.isNotEmpty) { _q = widget.initialQuery; _ctrl.text = widget.initialQuery; } WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus()); }
  @override void dispose(){ _ctrl.dispose(); _focus.dispose(); super.dispose(); }

  @override Widget build(BuildContext context){
    final r = context.r;
    final d = widget.isDark; final bg = d?TC.bgDark:TC.bgLight; final card = d?TC.cardDark:TC.cardLight;
    final brd = d?TC.borderDark:TC.borderLight; final txt = d?TC.txtDark:TC.txtLight; final sub = d?TC.subDark:TC.subLight;
    return Scaffold(backgroundColor: bg, body: Column(children:[
      Container(padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.isSmall ? 10 : 14),
        decoration: BoxDecoration(gradient: d?null:TC.hdrGrad, color: d?TC.primaryDark:null),
        child: Row(children:[
          _PressBtn(onTap:()=>Navigator.pop(context), child: Icon(Icons.arrow_back_ios_new_rounded, color:Colors.white, size: r.iconSm)),
          SizedBox(width: r.isSmall ? 8 : 12),
          Expanded(child: Container(height: r.isSmall ? 44 : 52, padding: const EdgeInsets.symmetric(horizontal:16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(r.radiusMd)),
            child: Row(children:[
              Icon(Icons.search, color:TC.subLight, size: r.iconSm),
              SizedBox(width: r.isSmall ? 8 : 12),
              Expanded(child: TextField(controller:_ctrl, focusNode:_focus, onChanged:(v)=>setState(()=>_q=v),
                style: TextStyle(color:TC.txtLight, fontSize: r.sp(14)),
                decoration: InputDecoration(hintText:'Cari produk...', hintStyle: TextStyle(color:TC.subLight, fontSize: r.sp(13)), border:InputBorder.none, isDense:true, contentPadding:EdgeInsets.zero))),
              if(_q.isNotEmpty) _PressBtn(onTap:(){ _ctrl.clear(); setState(()=>_q=''); }, child: Icon(Icons.close, color:TC.subLight, size: r.iconSm)),
            ]),
          )),
        ])),
      Expanded(child: _q.isEmpty
        ? _SearchEmpty(sub:sub, txt:txt, r:r, onTap:(query){ setState(()=>_q=query); _ctrl.text=query; })
        : _filtered.isEmpty
          ? _SearchNoResult(query:_q, sub:sub, txt:txt, r:r)
          : ListView.separated(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), padding: EdgeInsets.fromLTRB(r.hPad, r.spSm, r.hPad, 100),
            itemCount: _filtered.length, separatorBuilder: (_,__) => SizedBox(height: r.isSmall ? 8 : 12),
            itemBuilder: (_,i){ final p = _filtered[i]; final ic = p['ic'] as Color;
              return _PressBtn(onTap:()=>widget.onSnack('Detail produk ${p['name']} akan segera hadir!'), child: Container(
                padding: EdgeInsets.all(r.isSmall ? 12 : 16),
                decoration: BoxDecoration(color:card, border:Border.all(color:brd, width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)),
                child: Row(children:[
                  Container(width: r.isSmall ? 52 : 64, height: r.isSmall ? 52 : 64, decoration:BoxDecoration(color:ic.withAlpha(26), borderRadius: BorderRadius.circular(r.radiusSm)), child:Icon(p['icon']as IconData, color:ic, size: r.isSmall ? 26 : 32)),
                  SizedBox(width: r.isSmall ? 10 : 16),
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
                    Text(p['cat']as String, style:TextStyle(color:sub, fontSize: r.sp(10), fontWeight:FontWeight.w700, letterSpacing:0.6)),
                    SizedBox(height:3),
                    Text(p['name']as String, style:TextStyle(color:txt, fontSize: r.sp(13), fontWeight:FontWeight.w700)),
                    SizedBox(height:4),
                    Text(p['price']as String, style:TextStyle(color:ic, fontSize: r.sp(14), fontWeight:FontWeight.w800)),
                  ])),
                  if(p['best']==true) Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 8 : 10, vertical:4),
                    decoration:BoxDecoration(gradient:TC.blueGrad, borderRadius: BorderRadius.circular(8)),
                    child:Text('Terlaris', style:TextStyle(color:Colors.white, fontSize: r.sp(10), fontWeight:FontWeight.w700))),
                ]),
              ));},
          )),
    ]));
  }
}

class _SearchEmpty extends StatelessWidget {
  final Color sub, txt; final R r;
  final Function(String)? onTap;
  const _SearchEmpty({required this.sub, required this.txt, required this.r, this.onTap});
  @override Widget build(BuildContext ctx) => Padding(padding: EdgeInsets.all(r.hPad), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
    Text('Pencarian Populer', style: TextStyle(color: txt, fontSize: r.sp(15), fontWeight: FontWeight.w700)),
    SizedBox(height: r.spSm),
    Wrap(spacing: r.isSmall ? 8 : 10, runSpacing: r.isSmall ? 8 : 10, children: ['Kacamata','Alat Bantu Dengar','Tongkat','Speech Generator','AAC'].map((s) => GestureDetector(
      onTap: () => onTap?.call(s),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 8 : 10),
        decoration: BoxDecoration(color: Color(0x141E88FF), border: Border.all(color: Color(0x261E88FF)), borderRadius: BorderRadius.circular(22)),
        child: Text(s, style: TextStyle(color: TC.primary, fontSize: r.sp(13), fontWeight: FontWeight.w600))))).toList()),
  ]));
}

class _SearchNoResult extends StatelessWidget {
  final String query; final Color sub, txt; final R r;
  const _SearchNoResult({required this.query, required this.sub, required this.txt, required this.r});
  @override Widget build(BuildContext ctx) => Center(child: Column(mainAxisSize: MainAxisSize.min, children:[
    Icon(Icons.search_off_rounded, color: sub, size: r.isSmall ? 52 : 64),
    SizedBox(height: r.spMd),
    Text('Tidak ada hasil untuk "$query"', style: TextStyle(color: txt, fontSize: r.sp(15), fontWeight: FontWeight.w700)),
    SizedBox(height: r.isSmall ? 6 : 8),
    Text('Coba kata kunci lain', style: TextStyle(color: sub, fontSize: r.sp(13))),
  ]));
}

// ═══════════════════════════════════════════════════════════════
// NOTIF PAGE
// ═══════════════════════════════════════════════════════════════

class _NotifPage extends StatefulWidget {
  final bool isDark; final Function(String) onSnack; final VoidCallback? onVibrate;
  const _NotifPage({super.key, required this.isDark, required this.onSnack, this.onVibrate});
  @override State<_NotifPage> createState() => _NotifPageState();
}

class _NotifPageState extends State<_NotifPage> {
  late List<Map<String,dynamic>> items;
  @override void initState(){ super.initState(); items=[
    {'icon':Icons.local_shipping_rounded,'color':TC.primary,'title':'Pesanan dikirim!','body':'Tongkat Pintar Ultrasonik dalam perjalanan.','time':'5 mnt lalu','read':false},
    {'icon':Icons.star_rounded,'color':TC.amber,'title':'Promo Premium!','body':'Diskon 20% untuk paket Premium Tahunan.','time':'1 jam lalu','read':false},
    {'icon':Icons.auto_awesome,'color':TC.primary,'title':'Trixie siap!','body':'AI Trixie kini mendukung deteksi objek real-time.','time':'3 jam lalu','read':false},
    {'icon':Icons.record_voice_over,'color':TC.teal,'title':'Produk baru: AAC App','body':'Speech Generator Pro tersedia.','time':'Kemarin','read':true},
    {'icon':Icons.check_circle_rounded,'color':TC.green,'title':'Pembayaran berhasil','body':'Speech Generator Pro telah dibayar.','time':'Kemarin','read':true},
  ];}
  void _readAll(){ setState(()=>items=items.map((n){final m=Map<String,dynamic>.from(n);m['read']=true;return m;}).toList()); widget.onSnack('Semua notifikasi telah dibaca'); widget.onVibrate?.call(); }
  void _readOne(int i){ setState((){final m=Map<String,dynamic>.from(items[i]);m['read']=true;items[i]=m;}); widget.onSnack('Notifikasi dibaca'); widget.onVibrate?.call(); }

  @override Widget build(BuildContext context){
    final r = context.r;
    final d = widget.isDark; final bg = d?TC.bgDark:TC.bgLight; final card = d?TC.cardDark:TC.cardLight;
    final brd = d?TC.borderDark:TC.borderLight; final txt = d?TC.txtDark:TC.txtLight; final sub = d?TC.subDark:TC.subLight;
    return Scaffold(backgroundColor: bg, body: Column(children:[
      Container(padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.isSmall ? 14 : 20),
        decoration: BoxDecoration(gradient: d?null:TC.hdrGrad, color: d?TC.primaryDark:null),
        child: Row(children:[
          _PressBtn(onTap:()=>Navigator.pop(context), child: Icon(Icons.arrow_back_ios_new_rounded, color:Colors.white, size: r.iconSm)),
          SizedBox(width: r.isSmall ? 10 : 14),
          Expanded(child: Text('Notifikasi', style: TextStyle(color: Colors.white, fontSize: r.sp(22), fontWeight: FontWeight.w900))),
          _PressBtn(onTap: _readAll, child: Container(
            padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 10 : 14, vertical: r.isSmall ? 6 : 8),
            decoration: BoxDecoration(color: Color(0x33FFFFFF), border: Border.all(color: Color(0x4CFFFFFF)), borderRadius: BorderRadius.circular(22)),
            child: Text('Baca Semua', style: TextStyle(color: Colors.white, fontSize: r.sp(12), fontWeight: FontWeight.w700)))),
        ])),
      Expanded(child: ListView.separated(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), padding: EdgeInsets.fromLTRB(r.hPad, r.spSm, r.hPad, 100),
        itemCount: items.length, separatorBuilder: (_,__) => SizedBox(height: r.isSmall ? 8 : 12),
        itemBuilder: (_,i){ final n=items[i]; final isRead=n['read']as bool; final col=n['color']as Color;
          return _PressBtn(onTap:()=>_readOne(i), child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: EdgeInsets.all(r.isSmall ? 12 : 16),
            decoration: BoxDecoration(
              color: isRead?card:(d?Color(0x801E2D3D):Color(0x0A1E88FF)),
              border: Border.all(color: isRead?brd:Color(0x331E88FF), width:1.5),
              borderRadius: BorderRadius.circular(r.radiusMd)),
            child: Row(crossAxisAlignment:CrossAxisAlignment.start, children:[
              Container(width: r.isSmall ? 44 : 52, height: r.isSmall ? 44 : 52,
                decoration: BoxDecoration(color: Color.fromRGBO(col.red,col.green,col.blue,isRead?0.08:0.15), borderRadius: BorderRadius.circular(r.radiusSm)),
                child: Icon(n['icon']as IconData, color: isRead?col.withAlpha(128):col, size: r.isSmall ? 22 : 26)),
              SizedBox(width: r.isSmall ? 10 : 14),
              Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
                Row(children:[
                  Expanded(child: Text(n['title']as String, style: TextStyle(color: isRead?sub:txt, fontSize: r.sp(14), fontWeight: isRead?FontWeight.w600:FontWeight.w800))),
                  if(!isRead) Container(width:9, height:9, decoration: const BoxDecoration(shape:BoxShape.circle, color:TC.primary)),
                ]),
                SizedBox(height:4),
                Text(n['body']as String, style: TextStyle(color: sub, fontSize: r.sp(12), height:1.4), maxLines:2, overflow:TextOverflow.ellipsis),
                SizedBox(height:5),
                Text(n['time']as String, style: TextStyle(color: sub, fontSize: r.sp(11))),
              ])),
            ]),
          ));},
      )),
    ]));
  }
}

// ═══════════════════════════════════════════════════════════════
// MARKET PAGE
// ═══════════════════════════════════════════════════════════════

class _MarketPage extends StatefulWidget {
  final Function(String) onSnack; final bool isDark; final VoidCallback? onVibrate;
  final Future<void> Function() onRefresh;
  const _MarketPage({super.key, required this.onSnack, required this.isDark, this.onVibrate, required this.onRefresh});
  @override State<_MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<_MarketPage> with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;

  int _f = 0;
  String _searchQ = '';
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  bool _showSearch = false;

  final _filters = ['Semua','Penglihatan','Pendengaran','Tunawicara','Mobilitas'];
  final _prods = [
    {'cat':'PENGLIHATAN','name':'Kacamata Braille Digital','price':'Rp 2,45 jt','rating':'4.8','rev':'234','best':true,'icon':Icons.visibility,'ic':const Color(0xFF1E88FF)},
    {'cat':'PENDENGARAN','name':'Alat Bantu Dengar Premium','price':'Rp 1,85 jt','rating':'4.7','rev':'189','best':false,'icon':Icons.hearing,'ic':const Color(0xFF00838F)},
    {'cat':'MOBILITAS','name':'Tongkat Pintar Ultrasonik','price':'Rp 980 rb','rating':'4.9','rev':'412','best':true,'icon':Icons.accessibility_new,'ic':const Color(0xFF7B1FA2)},
    {'cat':'TUNAWICARA','name':'Speech Generator Pro','price':'Rp 1,2 jt','rating':'4.7','rev':'87','best':false,'icon':Icons.record_voice_over,'ic':const Color(0xFFE65100)},
    {'cat':'TUNAWICARA','name':'AAC Tablet App','price':'Rp 450 rb','rating':'4.8','rev':'143','best':true,'icon':Icons.tablet_android,'ic':const Color(0xFFE65100)},
    {'cat':'PENGLIHATAN','name':'Keyboard Braille BT','price':'Rp 3,2 jt','rating':'4.6','rev':'98','best':false,'icon':Icons.keyboard,'ic':const Color(0xFF1E88FF)},
  ];

  List<Map<String,dynamic>> get _filtered {
    var list = _f == 0 ? _prods : _prods.where((p) => (p['cat']as String).contains(_filters[_f].toUpperCase())).toList();
    if (_searchQ.trim().isNotEmpty) {
      list = list.where((p) =>
        (p['name'] as String).toLowerCase().contains(_searchQ.toLowerCase()) ||
        (p['cat'] as String).toLowerCase().contains(_searchQ.toLowerCase())
      ).toList();
    }
    return list;
  }

  @override void dispose() { _searchCtrl.dispose(); _searchFocus.dispose(); super.dispose(); }

  @override Widget build(BuildContext context){
    super.build(context);
    final r = context.r;
    final d = widget.isDark; final bg = d?TC.bgDark:TC.bgLight; final card = d?TC.cardDark:TC.cardLight;
    final brd = d?TC.borderDark:TC.borderLight; final txt = d?TC.txtDark:TC.txtLight; final sub = d?TC.subDark:TC.subLight;
    final fil = _filtered;
    return Container(color: bg, child: RefreshIndicator(
      onRefresh: widget.onRefresh, color: TC.primary, backgroundColor: d?TC.cardDark:Colors.white, displacement: 60,
      child: CustomScrollView(physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), slivers: [
        SliverToBoxAdapter(child: Container(
          padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.spMd),
          decoration: BoxDecoration(gradient: d?null:TC.hdrGrad, color: d?TC.primaryDark:null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
            Text('Marketplace', style: TextStyle(color: Colors.white, fontSize: r.sp(24), fontWeight: FontWeight.w900)),
            SizedBox(height:3),
            Text('Produk aksesibilitas terpercaya', style: TextStyle(color: Color(0xA6FFFFFF), fontSize: r.sp(13))),
            SizedBox(height: r.spMd),
            GestureDetector(
              onTap: () { setState(() => _showSearch = true); Future.delayed(const Duration(milliseconds: 100), () => _searchFocus.requestFocus()); },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 10 : 14),
                decoration: BoxDecoration(
                  color: _showSearch ? Colors.white : Color(0x2EFFFFFF),
                  border: Border.all(color: _showSearch ? TC.primary : Color(0x4CFFFFFF)),
                  borderRadius: BorderRadius.circular(r.radiusMd)),
                child: Row(children: [
                  Icon(Icons.search, color: _showSearch ? TC.subLight : Color(0x99FFFFFF), size: r.iconSm),
                  SizedBox(width: r.isSmall ? 8 : 10),
                  Expanded(
                    child: _showSearch
                      ? TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          onChanged: (v) => setState(() => _searchQ = v),
                          style: TextStyle(color: TC.txtLight, fontSize: r.sp(14)),
                          decoration: InputDecoration(
                            hintText: 'Cari produk...', hintStyle: TextStyle(color: TC.subLight, fontSize: r.sp(13)),
                            border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                        )
                      : Text('Cari produk...', style: TextStyle(color: Color(0x80FFFFFF), fontSize: r.sp(14))),
                  ),
                  if (_showSearch && _searchQ.isNotEmpty)
                    GestureDetector(
                      onTap: () { _searchCtrl.clear(); setState(() => _searchQ = ''); },
                      child: Icon(Icons.close, color: TC.subLight, size: r.iconSm),
                    )
                  else if (_showSearch)
                    GestureDetector(
                      onTap: () { setState(() { _showSearch = false; _searchQ = ''; }); _searchCtrl.clear(); _searchFocus.unfocus(); },
                      child: Text('Batal', style: TextStyle(color: TC.primary, fontSize: r.sp(12), fontWeight: FontWeight.w700)),
                    ),
                ]),
              ),
            ),
          ])),
        ),
        SliverToBoxAdapter(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(r.hPad, r.spSm, r.hPad, r.isSmall ? 6 : 10),
          child: Row(children: _filters.asMap().entries.map((e) => Padding(
            padding: EdgeInsets.only(right: r.isSmall ? 7 : 10),
            child: _PressBtn(onTap: ()=>setState(()=>_f=e.key), child: AnimatedContainer(
              duration: const Duration(milliseconds:200),
              padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 14 : 20, vertical: r.isSmall ? 8 : 10),
              decoration: BoxDecoration(gradient: _f==e.key?TC.blueGrad:null, color: _f==e.key?null:(d?TC.cardDark:Colors.white),
                border: Border.all(color: _f==e.key?Colors.transparent:brd, width:1.5), borderRadius: BorderRadius.circular(22)),
              child: Text(e.value, style: TextStyle(color: _f==e.key?Colors.white:sub, fontSize: r.sp(13), fontWeight: FontWeight.w700))))
          )).toList()),
        )),
        if (fil.isEmpty)
          SliverToBoxAdapter(child: Padding(
            padding: EdgeInsets.all(r.hPad * 2),
            child: Column(children: [
              Icon(Icons.search_off_rounded, color: sub, size: 52),
              SizedBox(height: 12),
              Text('Produk tidak ditemukan', style: TextStyle(color: txt, fontSize: r.sp(15), fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('Coba kata kunci lain', style: TextStyle(color: sub, fontSize: r.sp(13))),
            ]),
          ))
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(r.hPad - 2, 4, r.hPad - 2, 110),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: r.isSmall ? 8 : 12, mainAxisSpacing: r.isSmall ? 8 : 12,
                childAspectRatio: r.gridAspect),
              delegate: SliverChildBuilderDelegate((_,i){
                final p = fil[i]; final ic = p['ic']as Color;
                return _PressBtn(onTap:(){widget.onSnack('Detail produk ${p['name']} akan segera hadir!'); widget.onVibrate?.call();}, child: Container(
                  decoration: BoxDecoration(color: card, border: Border.all(color: brd, width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
                    Expanded(child: ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusMd - 1)),
                      child: Container(color: Color.fromRGBO(ic.red,ic.green,ic.blue,d?0.13:0.08),
                        child: Stack(children:[
                          Positioned.fill(child: Center(child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: Color.fromRGBO(ic.red,ic.green,ic.blue,0.10))))),
                          Positioned.fill(child: Center(child: Icon(p['icon']as IconData, color:ic, size: r.isSmall ? 44 : 56))),
                          if(p['best']==true) Positioned(top:8,left:8, child: Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 7 : 9, vertical: r.isSmall ? 3 : 5),
                            decoration: BoxDecoration(gradient: TC.blueGrad, borderRadius: BorderRadius.circular(7)),
                            child: Text('Terlaris', style: TextStyle(color: Colors.white, fontSize: r.sp(10), fontWeight: FontWeight.w700)))),
                        ]),
                      ))),
                    Padding(padding: EdgeInsets.fromLTRB(r.isSmall ? 9 : 12, r.isSmall ? 7 : 10, r.isSmall ? 9 : 12, r.isSmall ? 9 : 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
                        Text(p['cat']as String, style: TextStyle(color:sub, fontSize: r.sp(9), fontWeight:FontWeight.w700, letterSpacing:0.7)),
                        SizedBox(height:3),
                        Text(p['name']as String, style: TextStyle(color:txt, fontSize: r.sp(12), fontWeight:FontWeight.w700, height:1.35), maxLines:2, overflow:TextOverflow.ellipsis),
                        SizedBox(height:5),
                        Text(p['price']as String, style: TextStyle(color:ic, fontSize: r.sp(13), fontWeight:FontWeight.w800)),
                        SizedBox(height:3),
                        Row(children:[const Icon(Icons.star_rounded, color: Color(0xFFFFB347), size:12), SizedBox(width:3),
                          Text(p['rating']as String, style: TextStyle(color:sub, fontSize: r.sp(10), fontWeight:FontWeight.w700)),
                          Text(' (${p['rev']})', style: TextStyle(color:sub, fontSize: r.sp(10)))]),
                      ])),
                  ]),
                ));
              }, childCount: fil.length),
            ),
          ),
      ]),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════
// VIDEO PAGE
// ═══════════════════════════════════════════════════════════════

class _VideoPage extends StatefulWidget {
  final Function(String) onSnack; final bool isDark; final VoidCallback? onVibrate;
  final Future<void> Function() onRefresh;
  final String? initialQuery;
  const _VideoPage({super.key, required this.onSnack, required this.isDark, this.onVibrate, required this.onRefresh, this.initialQuery});
  @override State<_VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<_VideoPage> {
  int _f = 0;
  String _searchQ = '';
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  bool _showSearch = false;

  final _filters = ['Semua','Tunanetra','Tunarungu','Tunawicara','Tips'];
  final _vids = [
    {'tag':'Tunanetra','tc':0xFF1565E8,'tb':0x151E88FF,'title':'Cara Menggunakan Pembaca Layar','views':'12.4K','dur':'8:32','g1':0xFF1565E8,'g2':0xFF29B6FF},
    {'tag':'Tunarungu','tc':0xFFE65100,'tb':0x15FF8C42,'title':'Belajar Bahasa Isyarat Indonesia','views':'28.1K','dur':'15:20','g1':0xFFFF8C42,'g2':0xFFFFB347},
    {'tag':'Tunawicara','tc':0xFF00838F,'tb':0x1500BCD4,'title':'Mengenal Alat Bantu Komunikasi AAC','views':'7.3K','dur':'10:15','g1':0xFF006064,'g2':0xFF00ACC1},
    {'tag':'Tips','tc':0xFF2E7D32,'tb':0x154CAF50,'title':'Tips Navigasi Kota untuk Tunanetra','views':'9.8K','dur':'11:45','g1':0xFF26A69A,'g2':0xFF00897B},
    {'tag':'Teknologi','tc':0xFF7B1FA2,'tb':0x15B06EFF,'title':'Teknologi AI untuk Disabilitas 2024','views':'45.2K','dur':'22:10','g1':0xFF7B1FA2,'g2':0xFF9C27B0},
    {'tag':'Tunawicara','tc':0xFF00838F,'tb':0x1500BCD4,'title':'Cara Menggunakan Text-to-Speech','views':'15.6K','dur':'9:20','g1':0xFF00838F,'g2':0xFF26C6DA},
    {'tag':'Tunanetra','tc':0xFF1565E8,'tb':0x151E88FF,'title':'Aplikasi Screen Reader Terbaik 2024','views':'8.7K','dur':'12:04','g1':0xFF1565E8,'g2':0xFF1E88FF},
    {'tag':'Tunarungu','tc':0xFFE65100,'tb':0x15FF8C42,'title':'Kamus Bahasa Isyarat BISINDO Lengkap','views':'33.5K','dur':'20:15','g1':0xFFFF8C42,'g2':0xFFFFB300},
  ];

  List<Map<String,dynamic>> get _filtered {
    var list = _f == 0 ? _vids : _vids.where((v) => v['tag'] == _filters[_f]).toList();
    if (_searchQ.trim().isNotEmpty) {
      list = list.where((v) =>
        (v['title'] as String).toLowerCase().contains(_searchQ.toLowerCase()) ||
        (v['tag'] as String).toLowerCase().contains(_searchQ.toLowerCase())
      ).toList();
    }
    return list;
  }

  @override void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchQ = widget.initialQuery!;
      _searchCtrl.text = widget.initialQuery!;
      _showSearch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
    }
  }

  @override void dispose() { _searchCtrl.dispose(); _searchFocus.dispose(); super.dispose(); }

  @override Widget build(BuildContext context){
    final r = context.r;
    final d = widget.isDark; final bg = d?TC.bgDark:TC.bgLight;
    final brd = d?TC.borderDark:TC.borderLight; final txt = d?TC.txtDark:TC.txtLight; final sub = d?TC.subDark:TC.subLight;
    final fil = _filtered;
    final thumbW = r.isSmall ? 90.0 : 110.0;
    final thumbH = r.isSmall ? 66.0 : 80.0;
    return Container(color: bg, child: RefreshIndicator(
      onRefresh: widget.onRefresh, color: TC.primary, backgroundColor: d?TC.cardDark:Colors.white, displacement: 60,
      child: CustomScrollView(physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), slivers: [
        SliverToBoxAdapter(child: Container(
          padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.spMd),
          decoration: BoxDecoration(gradient: d?null:TC.hdrGrad, color: d?TC.primaryDark:null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
            Text('Video Edukasi', style: TextStyle(color: Colors.white, fontSize: r.sp(24), fontWeight: FontWeight.w900)),
            Text('Belajar aksesibilitas bersama TUNA', style: TextStyle(color: Color(0xA6FFFFFF), fontSize: r.sp(13))),
            SizedBox(height: r.spMd),
            GestureDetector(
              onTap: () { setState(() => _showSearch = true); Future.delayed(const Duration(milliseconds: 100), () => _searchFocus.requestFocus()); },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 10 : 14),
                decoration: BoxDecoration(
                  color: _showSearch ? Colors.white : Color(0x2EFFFFFF),
                  border: Border.all(color: _showSearch ? TC.primary : Color(0x4CFFFFFF)),
                  borderRadius: BorderRadius.circular(r.radiusMd)),
                child: Row(children: [
                  Icon(Icons.search, color: _showSearch ? TC.subLight : Color(0x99FFFFFF), size: r.iconSm),
                  SizedBox(width: r.isSmall ? 8 : 10),
                  Expanded(
                    child: _showSearch
                      ? TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          onChanged: (v) => setState(() => _searchQ = v),
                          style: TextStyle(color: TC.txtLight, fontSize: r.sp(14)),
                          decoration: InputDecoration(
                            hintText: 'Cari video...', hintStyle: TextStyle(color: TC.subLight, fontSize: r.sp(13)),
                            border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                        )
                      : Text('Cari video...', style: TextStyle(color: Color(0x80FFFFFF), fontSize: r.sp(14))),
                  ),
                  if (_showSearch && _searchQ.isNotEmpty)
                    GestureDetector(
                      onTap: () { _searchCtrl.clear(); setState(() => _searchQ = ''); },
                      child: Icon(Icons.close, color: TC.subLight, size: r.iconSm),
                    )
                  else if (_showSearch)
                    GestureDetector(
                      onTap: () { setState(() { _showSearch = false; _searchQ = ''; }); _searchCtrl.clear(); _searchFocus.unfocus(); },
                      child: Text('Batal', style: TextStyle(color: TC.primary, fontSize: r.sp(12), fontWeight: FontWeight.w700)),
                    ),
                ]),
              ),
            ),
            if (!_showSearch && widget.initialQuery == null)
              Padding(
                padding: EdgeInsets.only(top: r.spMd),
                child: _PressBtn(onTap:(){widget.onSnack('Video player akan segera hadir!'); widget.onVibrate?.call();},
                  child: Container(padding: EdgeInsets.all(r.isSmall ? 12 : 16),
                    decoration: BoxDecoration(color: Color(0x26FFFFFF), border: Border.all(color: Color(0x33FFFFFF)), borderRadius: BorderRadius.circular(r.radiusMd)),
                    child: Row(children:[Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
                      Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 8 : 10, vertical:4),
                        decoration: BoxDecoration(color: Color(0x33FFFFFF), borderRadius: BorderRadius.circular(8)),
                        child: Text('📌 Video Unggulan', style: TextStyle(color: Colors.white, fontSize: r.sp(11), fontWeight: FontWeight.w700))),
                      SizedBox(height: r.isSmall ? 5 : 8),
                      Text('Cara Menggunakan Pembaca Layar', style: TextStyle(color: Colors.white, fontSize: r.sp(14), fontWeight: FontWeight.w800, height:1.4)),
                      Text('12.4K penonton · 8:32', style: TextStyle(color: Colors.white60, fontSize: r.sp(12))),
                    ])),
                    Container(width: r.isSmall ? 44 : 54, height: r.isSmall ? 44 : 54,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                      child: Icon(Icons.play_arrow_rounded, color: Color(0xFF1565E8), size: r.isSmall ? 22 : 28))]),
                  )),
              ),
          ])),
        ),
        SliverToBoxAdapter(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: EdgeInsets.fromLTRB(r.hPad, r.spSm, r.hPad, r.isSmall ? 6 : 10),
          child: Row(children: _filters.asMap().entries.map((e) => Padding(
            padding: EdgeInsets.only(right: r.isSmall ? 7 : 10),
            child: _PressBtn(onTap: ()=>setState(()=>_f=e.key), child: AnimatedContainer(
              duration: const Duration(milliseconds:200),
              padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 14 : 20, vertical: r.isSmall ? 8 : 10),
              decoration: BoxDecoration(gradient: _f==e.key?TC.blueGrad:null, color: _f==e.key?null:(d?TC.cardDark:Colors.white),
                border: Border.all(color: _f==e.key?Colors.transparent:brd, width:1.5), borderRadius: BorderRadius.circular(22)),
              child: Text(e.value, style: TextStyle(color: _f==e.key?Colors.white:sub, fontSize: r.sp(13), fontWeight: FontWeight.w700))))
          )).toList()),
        )),
        if (fil.isEmpty)
          SliverToBoxAdapter(child: Padding(
            padding: EdgeInsets.all(r.hPad * 2),
            child: Column(children: [
              Icon(Icons.videocam_off_rounded, color: sub, size: 52),
              SizedBox(height: 12),
              Text('Video tidak ditemukan', style: TextStyle(color: txt, fontSize: r.sp(15), fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('Coba kata kunci lain', style: TextStyle(color: sub, fontSize: r.sp(13))),
            ]),
          ))
        else
          SliverPadding(padding: EdgeInsets.fromLTRB(r.hPad, 4, r.hPad, 110), sliver: SliverList(delegate: SliverChildBuilderDelegate((_,i){
            final v = fil[i];
            return Padding(padding: EdgeInsets.only(bottom: i<fil.length-1?(r.isSmall ? 8 : 12):0),
              child: _PressBtn(onTap:(){widget.onSnack('Video ${v['title']} akan segera diputar!'); widget.onVibrate?.call();},
                child: Container(padding: EdgeInsets.all(r.isSmall ? 10 : 14),
                  decoration: BoxDecoration(color: d?TC.cardDark:TC.cardLight, border: Border.all(color: brd, width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children:[
                    Container(width:4, height: thumbH, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors:[Color(v['g1']as int),Color(v['g2']as int)]), borderRadius: BorderRadius.circular(3))),
                    SizedBox(width: r.isSmall ? 7 : 10),
                    ClipRRect(borderRadius: BorderRadius.circular(r.radiusSm), child: SizedBox(width: thumbW, height: thumbH, child: Stack(children:[
                      Container(decoration: BoxDecoration(gradient: LinearGradient(colors:[Color(v['g1']as int),Color(v['g2']as int)]))),
                      Center(child: Container(width: r.isSmall ? 28 : 36, height: r.isSmall ? 28 : 36, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), child: Icon(Icons.play_arrow_rounded, color: TC.primary, size: r.isSmall ? 16 : 22))),
                      Positioned(bottom:5,right:5, child: Container(padding: EdgeInsets.symmetric(horizontal:5,vertical:2), decoration: BoxDecoration(color: Color(0xA6000000), borderRadius: BorderRadius.circular(4)), child: Text(v['dur']as String, style: TextStyle(color: Colors.white, fontSize: r.sp(10), fontWeight: FontWeight.w600)))),
                    ]))),
                    SizedBox(width: r.isSmall ? 8 : 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
                      Container(padding: EdgeInsets.symmetric(horizontal:7,vertical:3), decoration: BoxDecoration(color: Color(v['tb']as int), borderRadius: BorderRadius.circular(6)), child: Text(v['tag']as String, style: TextStyle(color: Color(v['tc']as int), fontSize: r.sp(10), fontWeight: FontWeight.w700))),
                      SizedBox(height: r.isSmall ? 4 : 6),
                      Text(v['title']as String, style: TextStyle(color:txt, fontSize: r.sp(13), fontWeight: FontWeight.w700, height:1.4), maxLines:2, overflow: TextOverflow.ellipsis),
                      SizedBox(height:3),
                      Text('${v['views']} penonton', style: TextStyle(color:sub, fontSize: r.sp(12))),
                    ])),
                  ]))));
          }, childCount: fil.length))),
      ]),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════
// SUBSCRIPTION PAGE — UPDATED
// Perubahan:
//   - Layout paket VERTIKAL (kebawah), bukan menyamping
//   - Fitur tiap paket sesuai screenshot
//   - Tabel perbandingan: hapus Dukungan komunitas, Akses marketplace,
//     Video edukasi, Marketplace prioritas
//   - Hapus tombol CTA "Mulai Premium" di bawah tabel perbandingan
//   - Badge "Paling Populer" HANYA di Premium Bulanan
// ═══════════════════════════════════════════════════════════════

class _SubscriptionPage extends StatefulWidget {
  final Function(String) onSnack;
  final bool isDark;
  final VoidCallback? onVibrate;
  final Future<void> Function() onRefresh;

  const _SubscriptionPage({
    super.key,
    required this.onSnack,
    required this.isDark,
    this.onVibrate,
    required this.onRefresh,
  });

  @override
  State<_SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<_SubscriptionPage> {
  // 0 = Free (readonly), 1 = Bulanan, 2 = Tahunan
  int _activeCard = 1;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final d = widget.isDark;
    final bg = d ? TC.bgDark : TC.bgLight;
    final card = d ? TC.cardDark : TC.cardLight;
    final brd = d ? TC.borderDark : TC.borderLight;
    final txt = d ? TC.txtDark : TC.txtLight;
    final sub = d ? TC.subDark : TC.subLight;

    // ── Fitur tiap paket ────────────────────────────────────────
    final freeFeatures = [
      'Text to Speech dasar',
      'Object Detection standar',
      'Navigasi berbasis suara',
      'Akses marketplace',
      'Dukungan komunitas',
    ];

    final premiumBulananFeatures = [
      'Semua fitur Free',
      'AI Trixie lengkap',
      'Offline mode penuh',
      'Tanpa iklan',
      'Prioritas support 24/7',
    ];

    final premiumTahunanFeatures = [
      'Semua fitur Premium',
      'AI Trixie lengkap',
      'Offline mode penuh',
      'Tanpa iklan',
      'Harga paling hemat',
    ];

    // ── Tabel perbandingan (hapus 4 baris) ──────────────────────
    final comparisonFeatures = [
      'Text to Speech dasar',
      'Object Detection standar',
      'Navigasi berbasis suara',
      'AI Trixie lengkap',
      'Mode offline penuh',
      'Tanpa iklan',
      'Prioritas support 24/7',
    ];

    // true = tersedia di Free
    final freeAvailable = [true, true, true, false, false, false, false];

    return Container(
      color: bg,
      child: RefreshIndicator(
        onRefresh: widget.onRefresh,
        color: TC.primary,
        backgroundColor: d ? TC.cardDark : Colors.white,
        displacement: 60,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(children: [

            // ── HEADER ─────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                  r.hPad, r.headerPadTop + 4, r.hPad, r.spLg),
              decoration: BoxDecoration(
                gradient: d ? null : TC.hdrGrad,
                color: d ? TC.primaryDark : null,
              ),
              child: Column(children: [
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: r.isSmall ? 12 : 16, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    border: Border.all(color: const Color(0x40FFFFFF)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: TC.green)),
                    const SizedBox(width: 7),
                    const Text('AKUN AKTIF',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5)),
                  ]),
                ),
                SizedBox(height: r.spMd),
                Text('Pilih Paket Terbaik',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.w900)),
                SizedBox(height: 6),
                Text('Teknologi aksesibilitas\ndijangkau semua orang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: r.sp(13),
                        height: 1.5)),
              ]),
            ),

            // ── PAKET CARDS — VERTIKAL ─────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(r.hPad, r.spLg, r.hPad, 0),
              child: Column(children: [

                // ── CARD 1: FREE ──────────────────────────────
                _buildFreeCard(
                    r, card, brd, txt, sub, freeFeatures),

                SizedBox(height: r.isSmall ? 14 : 18),

                // ── CARD 2: PREMIUM BULANAN (badge Paling Populer) ──
                _buildPremiumCard(
                  r: r, txt: txt, sub: sub,
                  title: 'Premium Bulanan',
                  subtitle:
                      'Akses penuh semua fitur TUNA dengan pembayaran fleksibel setiap bulan.',
                  price: '34.000',
                  priceSuffix: '/bulan · Batalkan kapan saja',
                  icon: Icons.star_rounded,
                  features: premiumBulananFeatures,
                  showPopularBadge: true, // ← badge hanya di sini
                  savingsBadge: null,
                  ctaLabel: 'Mulai Premium →',
                  onTap: () =>
                      widget.onSnack('Fitur pembayaran segera hadir!'),
                ),

                SizedBox(height: r.isSmall ? 14 : 18),

                // ── CARD 3: PREMIUM TAHUNAN (tanpa badge) ─────
                _buildPremiumCard(
                  r: r, txt: txt, sub: sub,
                  title: 'Premium Tahunan',
                  subtitle:
                      'Paket tahunan memberikan penggunaan satu tahun penuh dengan harga yang lebih hemat.',
                  price: '379.000',
                  priceSuffix: '/tahun · Setara Rp 31.583/bulan',
                  icon: Icons.rocket_launch_rounded,
                  features: premiumTahunanFeatures,
                  showPopularBadge: false, // ← tidak ada badge
                  savingsBadge: '🔥 Hemat Rp 29.000/tahun',
                  ctaLabel: 'Pilih Tahunan →',
                  onTap: () =>
                      widget.onSnack('Fitur pembayaran segera hadir!'),
                ),
              ]),
            ),

            // ── TABEL PERBANDINGAN ─────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(r.hPad, r.spLg, r.hPad, 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Perbandingan Paket',
                    style: TextStyle(
                        color: txt,
                        fontSize: r.sp(17),
                        fontWeight: FontWeight.w800)),
                SizedBox(height: 3),
                Text('Semua yang kamu dapat di setiap paket',
                    style: TextStyle(color: sub, fontSize: r.sp(12))),
                SizedBox(height: r.spMd),
                Container(
                  decoration: BoxDecoration(
                    color: card,
                    border: Border.all(color: brd, width: 1.5),
                    borderRadius: BorderRadius.circular(r.radiusMd),
                    boxShadow: [BoxShadow(
                        color: Colors.black.withAlpha(d ? 20 : 8),
                        blurRadius: 12,
                        offset: const Offset(0, 4))],
                  ),
                  child: Column(children: [
                    // Table header
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: r.isSmall ? 14 : 18,
                          vertical: r.isSmall ? 12 : 14),
                      decoration: BoxDecoration(
                        color: d
                            ? const Color(0xFF1A2332)
                            : const Color(0xFFF0F6FF),
                        borderRadius: BorderRadius.vertical(
                            top: Radius.circular(r.radiusMd - 1)),
                      ),
                      child: Row(children: [
                        Expanded(
                            child: Text('Fitur',
                                style: TextStyle(
                                    color: sub,
                                    fontSize: r.sp(12),
                                    fontWeight: FontWeight.w700))),
                        SizedBox(
                            width: r.isSmall ? 44 : 54,
                            child: Center(
                                child: Text('Free',
                                    style: TextStyle(
                                        color: sub,
                                        fontSize: r.sp(12),
                                        fontWeight: FontWeight.w700)))),
                        SizedBox(width: r.isSmall ? 8 : 12),
                        SizedBox(
                          width: r.isSmall ? 72 : 88,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  gradient: TC.blueGrad,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text('Premium',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: r.sp(11),
                                      fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    // Rows
                    ...comparisonFeatures.asMap().entries.map((entry) {
                      final i = entry.key;
                      final feature = entry.value;
                      final inFree = freeAvailable[i];
                      final isLast = i == comparisonFeatures.length - 1;
                      return Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: r.isSmall ? 14 : 18,
                            vertical: r.isSmall ? 11 : 13),
                        decoration: BoxDecoration(
                          border: isLast
                              ? null
                              : Border(
                                  bottom:
                                      BorderSide(color: brd, width: 1)),
                        ),
                        child: Row(children: [
                          Expanded(
                              child: Text(feature,
                                  style: TextStyle(
                                      color: txt,
                                      fontSize: r.sp(13),
                                      fontWeight: FontWeight.w500))),
                          // Free column
                          SizedBox(
                            width: r.isSmall ? 44 : 54,
                            child: Center(
                              child: inFree
                                  ? Container(
                                      width: r.isSmall ? 22 : 26,
                                      height: r.isSmall ? 22 : 26,
                                      decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0x1A1E88FF)),
                                      child: Icon(Icons.check_rounded,
                                          color: TC.primary,
                                          size: r.isSmall ? 13 : 15),
                                    )
                                  : Container(
                                      width: r.isSmall ? 22 : 26,
                                      height: r.isSmall ? 22 : 26,
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: d
                                              ? const Color(0xFF1E2D3D)
                                              : const Color(0xFFF5F5F5)),
                                      child: Icon(Icons.remove_rounded,
                                          color: sub,
                                          size: r.isSmall ? 13 : 15),
                                    ),
                            ),
                          ),
                          SizedBox(width: r.isSmall ? 8 : 12),
                          // Premium column
                          SizedBox(
                            width: r.isSmall ? 72 : 88,
                            child: Center(
                              child: Container(
                                width: r.isSmall ? 22 : 26,
                                height: r.isSmall ? 22 : 26,
                                decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: TC.blueGrad),
                                child: Icon(Icons.check_rounded,
                                    color: Colors.white,
                                    size: r.isSmall ? 13 : 15),
                              ),
                            ),
                          ),
                        ]),
                      );
                    }),
                  ]),
                ),
              ]),
            ),

            // ── Bottom padding (no CTA button) ────────────────
            SizedBox(height: 110 + MediaQuery.of(context).padding.bottom),
          ]),
        ),
      ),
    );
  }

  // ── FREE CARD ────────────────────────────────────────────────
  Widget _buildFreeCard(
    R r,
    Color card,
    Color brd,
    Color txt,
    Color sub,
    List<String> features,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: card,
        border: Border.all(color: brd, width: 1.5),
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      padding: EdgeInsets.all(r.isSmall ? 18 : 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: r.isSmall ? 48 : 56,
            height: r.isSmall ? 48 : 56,
            decoration: BoxDecoration(
              color: const Color(0x1A1E88FF),
              borderRadius: BorderRadius.circular(r.radiusMd),
            ),
            child: Icon(Icons.card_giftcard_rounded,
                color: TC.primary, size: r.isSmall ? 24 : 28),
          ),
          SizedBox(width: r.isSmall ? 12 : 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            Text('Free',
                style: TextStyle(
                    color: txt,
                    fontSize: r.sp(20),
                    fontWeight: FontWeight.w900)),
            SizedBox(height: 2),
            Text('Untuk semua pengguna yang ingin mulai menggunakan TUNA tanpa biaya apapun.',
                style: TextStyle(
                    color: sub, fontSize: r.sp(12), height: 1.4)),
          ])),
        ]),
        SizedBox(height: r.isSmall ? 14 : 18),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
          Text('Gratis',
              style: TextStyle(
                  color: txt,
                  fontSize: r.sp(28),
                  fontWeight: FontWeight.w900)),
        ]),
        Text('Selamanya · Tanpa kartu kredit',
            style: TextStyle(color: sub, fontSize: r.sp(11))),
        SizedBox(height: r.isSmall ? 14 : 18),
        // Feature list
        ...features.map((f) => _featureRow(f, TC.primary, txt, r)),
        SizedBox(height: r.isSmall ? 14 : 18),
        Container(
          width: double.infinity,
          padding:
              EdgeInsets.symmetric(vertical: r.isSmall ? 12 : 14),
          decoration: BoxDecoration(
            border: Border.all(color: TC.primaryDark, width: 1.5),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Center(
              child: Text('Paket Saat Ini',
                  style: TextStyle(
                      color: TC.primaryDark,
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w800))),
        ),
      ]),
    );
  }

  // ── PREMIUM CARD ────────────────────────────────────────────
  Widget _buildPremiumCard({
    required R r,
    required Color txt,
    required Color sub,
    required String title,
    required String subtitle,
    required String price,
    required String priceSuffix,
    required IconData icon,
    required List<String> features,
    required bool showPopularBadge,
    required String? savingsBadge,
    required String ctaLabel,
    required VoidCallback onTap,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: TC.blueGrad,
            borderRadius: BorderRadius.circular(r.radiusLg),
            boxShadow: [BoxShadow(
                color: TC.primary.withAlpha(90),
                blurRadius: 24,
                offset: const Offset(0, 8))],
          ),
          padding: EdgeInsets.fromLTRB(
            r.isSmall ? 18 : 22,
            showPopularBadge
                ? (r.isSmall ? 28 : 34)
                : (r.isSmall ? 18 : 22),
            r.isSmall ? 18 : 22,
            r.isSmall ? 18 : 22,
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(children: [
              Container(
                width: r.isSmall ? 48 : 56,
                height: r.isSmall ? 48 : 56,
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(r.radiusMd),
                  border: Border.all(color: const Color(0x4CFFFFFF)),
                ),
                child: Icon(icon, color: Colors.white,
                    size: r.isSmall ? 24 : 28),
              ),
              SizedBox(width: r.isSmall ? 12 : 16),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                Text(title,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: r.sp(20),
                        fontWeight: FontWeight.w900)),
                SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: r.sp(12),
                        height: 1.4)),
              ])),
            ]),
            SizedBox(height: r.isSmall ? 14 : 18),
            // Price
            Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
              Text('Rp',
                  style: TextStyle(
                      color: const Color(0xCCFFFFFF),
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              Text(price,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: r.sp(r.isSmall ? 28 : 32),
                      fontWeight: FontWeight.w900)),
            ]),
            Text(priceSuffix,
                style: TextStyle(
                    color: Colors.white70, fontSize: r.sp(11))),
            if (savingsBadge != null) ...[
              SizedBox(height: r.isSmall ? 6 : 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(savingsBadge,
                    style: TextStyle(
                        color: const Color(0xFF2E7D32),
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w700)),
              ),
            ],
            SizedBox(height: r.isSmall ? 14 : 18),
            // Feature list
            ...features.map(
                (f) => _featureRowWhite(f, r)),
            SizedBox(height: r.isSmall ? 14 : 18),
            // CTA
            _PressBtn(
              onTap: onTap,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                    vertical: r.isSmall ? 13 : 15),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28)),
                child: Center(
                    child: Text(ctaLabel,
                        style: TextStyle(
                            color: TC.primaryDark,
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w800))),
              ),
            ),
          ]),
        ),
        // "Paling Populer" badge — hanya untuk Premium Bulanan
        if (showPopularBadge)
          Positioned(
            top: -14,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: r.isSmall ? 14 : 18, vertical: 7),
                decoration: BoxDecoration(
                  color: TC.amber,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(
                      color: TC.amber.withAlpha(80),
                      blurRadius: 8,
                      offset: const Offset(0, 2))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('⭐', style: TextStyle(fontSize: r.sp(12))),
                  const SizedBox(width: 5),
                  Text('PALING POPULER',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: r.sp(10),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5)),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _featureRow(String text, Color checkColor, Color txtColor, R r) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.isSmall ? 7 : 9),
      child: Row(children: [
        Container(
          width: r.isSmall ? 20 : 22,
          height: r.isSmall ? 20 : 22,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: checkColor.withAlpha(26)),
          child: Icon(Icons.check_rounded,
              color: checkColor, size: r.isSmall ? 12 : 13),
        ),
        SizedBox(width: r.isSmall ? 8 : 10),
        Expanded(
            child: Text(text,
                style: TextStyle(
                    color: txtColor,
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500))),
      ]),
    );
  }

  Widget _featureRowWhite(String text, R r) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.isSmall ? 7 : 9),
      child: Row(children: [
        Container(
          width: r.isSmall ? 20 : 22,
          height: r.isSmall ? 20 : 22,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withAlpha(40)),
          child: Icon(Icons.check_rounded,
              color: Colors.white, size: r.isSmall ? 12 : 13),
        ),
        SizedBox(width: r.isSmall ? 8 : 10),
        Expanded(
            child: Text(text,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SETTING PAGE — with working dark mode toggle + FAQ added
// ═══════════════════════════════════════════════════════════════

class _SettingPage extends StatefulWidget {
  final bool isDark; final ValueChanged<bool> onToggleDark; final Function(String) onSnack; final VoidCallback? onVibrate;
  final bool voiceMode, bigText, vibrate, highContrast; final double fontScale;
  final String themeColor, language;
  final bool notifPush, promoNotif;
  final void Function({bool? voiceMode, bool? bigText, bool? vibrate, bool? highContrast, double? fontScale, String? themeColor, String? language, bool? notifPush, bool? promoNotif}) onSaveSettings;
  final void Function({String? name, String? email}) onSaveProfile;
  final String userName, userEmail;
  const _SettingPage({super.key, required this.isDark, required this.onToggleDark, required this.onSnack, this.onVibrate,
    required this.voiceMode, required this.bigText, required this.vibrate, required this.highContrast, required this.fontScale,
    required this.themeColor, required this.language, required this.onSaveSettings, required this.onSaveProfile,
    required this.userName, required this.userEmail,
    this.notifPush = true, this.promoNotif = true});
  @override State<_SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<_SettingPage> {
  late bool _voice, _bigText, _vibrate, _highContrast;
  late bool _notifPush, _promoNotif;
  late double _fontScale; late String _theme, _lang;
  // Local dark mode state to keep toggle in sync
  late bool _localDark;

  @override
  void initState(){
    super.initState();
    _voice = widget.voiceMode; _bigText = widget.bigText; _vibrate = widget.vibrate;
    _highContrast = widget.highContrast; _fontScale = widget.fontScale;
    _theme = widget.themeColor; _lang = widget.language;
    _notifPush = widget.notifPush; _promoNotif = widget.promoNotif;
    _localDark = widget.isDark;
  }

  void _save({bool? voiceMode, bool? bigText, bool? vibrate, bool? highContrast, double? fontScale, String? themeColor, String? language, bool? notifPush, bool? promoNotif}){
    setState((){
      if(voiceMode!=null)_voice=voiceMode; if(bigText!=null)_bigText=bigText;
      if(vibrate!=null)_vibrate=vibrate; if(highContrast!=null)_highContrast=highContrast;
      if(fontScale!=null)_fontScale=fontScale; if(themeColor!=null)_theme=themeColor;
      if(language!=null)_lang=language;
      if(notifPush!=null)_notifPush=notifPush;
      if(promoNotif!=null)_promoNotif=promoNotif;
    });
    widget.onSaveSettings(
      voiceMode:voiceMode, bigText:bigText, vibrate:vibrate, highContrast:highContrast,
      fontScale:fontScale, themeColor:themeColor, language:language,
      notifPush:notifPush, promoNotif:promoNotif,
    );
    if(_vibrate&&widget.onVibrate!=null)widget.onVibrate!();
    widget.onSnack('Pengaturan disimpan');
  }

  @override Widget build(BuildContext context){
    final r = context.r;
    final d = _localDark;
    final bg=d?TC.bgDark:TC.bgLight; final card=d?TC.cardDark:TC.cardLight;
    final brd=d?TC.borderDark:TC.borderLight; final txt=d?TC.txtDark:TC.txtLight; final sub=d?TC.subDark:TC.subLight;
    final div=d?const Color(0xFF1A2332):const Color(0xFFF0F6FF);

    Widget grp(List<Widget> items) => Container(margin: EdgeInsets.fromLTRB(r.hPad, 0, r.hPad, r.isSmall ? 8 : 12), decoration: BoxDecoration(color:card, border:Border.all(color:brd,width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)), child: Column(children:items));
    Widget it(IconData icon, String title, String sub2, Widget trailing, {VoidCallback? onTap, bool last=false, Color ic=TC.primary}) =>
      _PressBtn(onTap:onTap, child: Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 12 : 16),
        decoration: BoxDecoration(border: last?null:Border(bottom: BorderSide(color:div,width:1))),
        child: Row(children:[
          Container(width: r.isSmall ? 36 : 42, height: r.isSmall ? 36 : 42, decoration: BoxDecoration(color:ic.withAlpha(26), borderRadius: BorderRadius.circular(r.radiusSm)), child: Icon(icon,color:ic, size: r.isSmall ? 17 : 20)),
          SizedBox(width: r.isSmall ? 10 : 14),
          Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[Text(title, style: TextStyle(color:txt, fontSize: r.sp(14), fontWeight:FontWeight.w700)), Text(sub2, style: TextStyle(color:sub, fontSize: r.sp(12)))])),
          trailing])));

    return Scaffold(backgroundColor:bg, body: Column(children:[
      Container(padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.isSmall ? 16 : 22),
        decoration: BoxDecoration(gradient: d?null:TC.hdrGrad, color: d?TC.primaryDark:null),
        child: Row(children:[_PressBtn(onTap:()=>Navigator.pop(context), child: Icon(Icons.arrow_back_ios_new_rounded,color:Colors.white, size: r.iconSm)), SizedBox(width: r.isSmall ? 10 : 14), Text('Pengaturan', style: TextStyle(color:Colors.white, fontSize: r.sp(22), fontWeight:FontWeight.w900))])),
      Expanded(child: SingleChildScrollView(physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
        Padding(padding: EdgeInsets.fromLTRB(r.hPad, r.spMd, r.hPad, r.isSmall ? 7 : 10), child: Text('AKSESIBILITAS', style: TextStyle(color:sub, fontSize: r.sp(10), fontWeight:FontWeight.w700, letterSpacing:1.4))),
        grp([
          it(Icons.mic,'Mode Suara','Panduan navigasi via audio',
            _AnimToggle(on:_voice, onChange:(v){ _save(voiceMode:v); })),
          it(Icons.text_fields_rounded,'Teks Besar','Perbesar ukuran font',
            _AnimToggle(on:_bigText, onChange:(v){ _save(bigText:v); })),
          it(Icons.zoom_in_rounded,'Skala Font','Atur besar huruf manual', const Icon(Icons.chevron_right_rounded,color:TC.subLight,size:22),
            onTap:(){ showModalBottomSheet(context:context, backgroundColor:card, shape: const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(20))), builder:(_)=>StatefulBuilder(builder:(ctx,setSheetState){
              double tempScale=_fontScale;
              return Container(padding: const EdgeInsets.all(20), child: Column(mainAxisSize:MainAxisSize.min, children:[
                Text('Ukuran Font', style: TextStyle(fontSize: r.sp(17), fontWeight:FontWeight.w700, color: txt)),
                SizedBox(height:10),
                Slider(value:tempScale, min:0.8, max:1.8, divisions:10, onChanged:(v)=>setSheetState(()=>tempScale=v), activeColor:TC.primary),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Skala: ${tempScale.toStringAsFixed(1)}x', style: TextStyle(color: sub, fontSize: r.sp(13))),
                ]),
                SizedBox(height:10),
                _PressBtn(onTap:(){_save(fontScale:tempScale);Navigator.pop(context);}, child: Container(padding: EdgeInsets.symmetric(horizontal:24,vertical:12), decoration: BoxDecoration(gradient:TC.blueGrad, borderRadius: BorderRadius.circular(12)), child: Text('Terapkan', style: TextStyle(color:Colors.white, fontSize: r.sp(14))))),
              ]));
            })); }, last:true),
        ]),
        Padding(padding: EdgeInsets.fromLTRB(r.hPad, r.spMd, r.hPad, r.isSmall ? 7 : 10), child: Text('TAMPILAN', style: TextStyle(color:sub, fontSize: r.sp(10), fontWeight:FontWeight.w700, letterSpacing:1.4))),
        grp([
          // ── DARK MODE TOGGLE — FIXED ──────────────────────────
          it(Icons.dark_mode_outlined,'Mode Gelap','Geser untuk ganti tema',
            _AnimToggle(
              on: _localDark,
              onChange: (v) {
                setState(() => _localDark = v);
                widget.onToggleDark(v);
                widget.onSnack('Mode ${v ? "gelap" : "terang"} diaktifkan');
              },
            )),
          it(Icons.contrast,'Kontras Tinggi','Tingkatkan kontras warna',
            _AnimToggle(on:_highContrast, onChange:(v){ _save(highContrast:v); })),
          it(Icons.language_rounded,'Bahasa',_lang,
            _AnimToggle(on:_lang=='Indonesia', onChange:(v){ _save(language:v?'Indonesia':'English'); }),
            last:true),
        ]),
        Padding(padding: EdgeInsets.fromLTRB(r.hPad, r.spMd, r.hPad, r.isSmall ? 7 : 10), child: Text('NOTIFIKASI & UMPAN BALIK', style: TextStyle(color:sub, fontSize: r.sp(10), fontWeight:FontWeight.w700, letterSpacing:1.4))),
        grp([
          it(Icons.vibration_rounded,'Getaran','Notifikasi via getaran',
            _AnimToggle(on:_vibrate, onChange:(v){ _save(vibrate:v); })),
          it(Icons.notifications_outlined,'Notifikasi Push','Terima pemberitahuan',
            _AnimToggle(on:_notifPush, onChange:(v){ _save(notifPush:v); widget.onSnack('Notifikasi push ${v?"aktif":"nonaktif"}'); })),
          it(Icons.shopping_bag_outlined,'Promo & Penawaran','Notif produk baru',
            _AnimToggle(on:_promoNotif, onChange:(v){ _save(promoNotif:v); widget.onSnack('Promo notif ${v?"aktif":"nonaktif"}'); }),
            last:true),
        ]),
        Padding(padding: EdgeInsets.fromLTRB(r.hPad, r.spMd, r.hPad, r.isSmall ? 7 : 10), child: Text('TENTANG TUNA', style: TextStyle(color:sub, fontSize: r.sp(10), fontWeight:FontWeight.w700, letterSpacing:1.4))),
        grp([
          it(Icons.info_outline_rounded,'Tentang TUNA','Versi 1.1.0 · Untuk Disabilitas', const Icon(Icons.chevron_right_rounded,color:TC.subLight,size:22), onTap:(){widget.onSnack('TUNA - Aksesibilitas untuk Semua\nVersi 1.1.0'); widget.onVibrate?.call();}),
          it(Icons.help_outline_rounded,'Bantuan & FAQ','Panduan penggunaan & pertanyaan', const Icon(Icons.chevron_right_rounded,color:TC.subLight,size:22), 
            onTap:(){ Navigator.push(context, MaterialPageRoute(builder: (_) => _FaqPage(isDark: d, onSnack: widget.onSnack))); }, last:true),
        ]),
        Padding(padding: EdgeInsets.fromLTRB(r.hPad, r.isSmall ? 7 : 10, r.hPad, 110), child: _PressBtn(
          onTap:(){ context.read<AuthProvider>().logout(); Navigator.of(context).pushAndRemoveUntil(PageRouteBuilder(pageBuilder:(_,a,__)=> const SplashScreen(),transitionsBuilder:(_,anim,__,child)=>FadeTransition(opacity:anim,child:child),transitionDuration: const Duration(milliseconds:500)),(route)=>false); },
          child: Container(padding: EdgeInsets.symmetric(vertical: r.isSmall ? 13 : 16), decoration: BoxDecoration(color: const Color(0xFFFFF0F0), borderRadius: BorderRadius.circular(r.radiusSm), border: Border.all(color: const Color(0xFFFFCCCC),width:1.5)),
            child: const Row(mainAxisAlignment:MainAxisAlignment.center, children:[Icon(Icons.logout_rounded,color:TC.red,size:20),SizedBox(width:10),Text('Keluar dari Akun',style:TextStyle(color:TC.red,fontSize:16,fontWeight:FontWeight.w700))]))),
        ),
      ]))),
    ]));
  }
}

// ═══════════════════════════════════════════════════════════════
// EDIT PROFILE PAGE
// ═══════════════════════════════════════════════════════════════

class _EditProfilePage extends StatefulWidget {
  final bool isDark; final Function(String) onSnack;
  final String name, email;
  final void Function({String? name, String? email}) onSave;
  const _EditProfilePage({super.key, required this.isDark, required this.onSnack, required this.name, required this.email, required this.onSave});
  @override State<_EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<_EditProfilePage> {
  late TextEditingController _nameCtrl, _emailCtrl;
  @override void initState(){ super.initState(); _nameCtrl=TextEditingController(text:widget.name); _emailCtrl=TextEditingController(text:widget.email); }
  @override void dispose(){ _nameCtrl.dispose(); _emailCtrl.dispose(); super.dispose(); }

  @override Widget build(BuildContext context){
    final r = context.r;
    final d=widget.isDark; final bg=d?TC.bgDark:TC.bgLight; final card=d?TC.cardDark:TC.cardLight;
    final brd=d?TC.borderDark:TC.borderLight; final txt=d?TC.txtDark:TC.txtLight; final sub=d?TC.subDark:TC.subLight;
    InputDecoration inp(String label,IconData icon) => InputDecoration(
      labelText:label, labelStyle: TextStyle(color:sub, fontSize: r.sp(13)),
      prefixIcon: Icon(icon,color:TC.primary, size: r.isSmall ? 18 : 20),
      filled:true, fillColor:card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(r.radiusSm), borderSide: BorderSide(color:brd,width:1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r.radiusSm), borderSide: BorderSide(color:brd,width:1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r.radiusSm), borderSide: const BorderSide(color:TC.primary,width:2)),
      contentPadding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 12 : 16));
    return Scaffold(backgroundColor:bg, body: Column(children:[
      Container(padding: EdgeInsets.fromLTRB(r.hPad, r.headerPadTop, r.hPad, r.isSmall ? 16 : 22),
        decoration: BoxDecoration(gradient: d?null:TC.hdrGrad, color: d?TC.primaryDark:null),
        child: Row(children:[_PressBtn(onTap:()=>Navigator.pop(context), child: Icon(Icons.arrow_back_ios_new_rounded,color:Colors.white, size: r.iconSm)), SizedBox(width: r.isSmall ? 10 : 14), Text('Edit Profil', style: TextStyle(color:Colors.white, fontSize: r.sp(22), fontWeight:FontWeight.w900))])),
      Expanded(child: SingleChildScrollView(physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), padding: EdgeInsets.all(r.hPad), child: Column(children:[
        Center(child: Column(children:[
          SizedBox(height: r.isSmall ? 5 : 8),
          Container(width: r.isSmall ? 74 : 90, height: r.isSmall ? 74 : 90,
            decoration: BoxDecoration(shape:BoxShape.circle, gradient:TC.blueGrad, border:Border.all(color:d?TC.cardDark:Colors.white, width:4)),
            child: Center(child: Text(_nameCtrl.text.isNotEmpty?_nameCtrl.text[0].toUpperCase():'?', style: TextStyle(color:Colors.white, fontSize: r.sp(28), fontWeight:FontWeight.w900)))),
          SizedBox(height: r.isSmall ? 8 : 12),
          _PressBtn(onTap:()=>widget.onSnack('Ubah foto segera hadir!'), child: Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 6 : 8),
            decoration: BoxDecoration(border: Border.all(color:TC.primary,width:1.5), borderRadius: BorderRadius.circular(20)),
            child: Text('Ubah Foto', style: TextStyle(color:TC.primary, fontSize: r.sp(12), fontWeight:FontWeight.w700)))),
          SizedBox(height: r.isSmall ? 18 : 24),
        ])),
        TextField(controller:_nameCtrl, style: TextStyle(color:txt, fontSize: r.sp(14)), decoration: inp('Nama Lengkap',Icons.person_outline_rounded)),
        SizedBox(height: r.isSmall ? 10 : 14),
        TextField(controller:_emailCtrl, style: TextStyle(color:txt, fontSize: r.sp(14)), keyboardType:TextInputType.emailAddress, decoration: inp('Email',Icons.email_outlined)),
        SizedBox(height: r.isSmall ? 20 : 28),
        _PressBtn(onTap:(){widget.onSave(name:_nameCtrl.text.trim().isNotEmpty?_nameCtrl.text.trim():widget.name, email:_emailCtrl.text.trim().isNotEmpty?_emailCtrl.text.trim():widget.email); Navigator.pop(context); widget.onSnack('Profil berhasil diperbarui!');},
          child: Container(width:double.infinity, padding: EdgeInsets.symmetric(vertical: r.isSmall ? 13 : 16), decoration: BoxDecoration(gradient:TC.blueGrad, borderRadius: BorderRadius.circular(r.radiusSm)),
            child: Center(child: Text('Simpan Perubahan', style: TextStyle(color:Colors.white, fontSize: r.sp(15), fontWeight:FontWeight.w800))))),
      ]))),
    ]));
  }
}

// ═══════════════════════════════════════════════════════════════
// PROFILE SHEET — FAQ removed, only Settings + EditProfile + Sub
// ═══════════════════════════════════════════════════════════════

class _ProfileSheet extends StatelessWidget {
  final bool isDark; final VoidCallback onClose, onSettings, onSub, onEditProfile;
  final Function(String) onSnack;
  final String userName, userEmail, disabilityType, initials;
  const _ProfileSheet({required this.isDark, required this.onClose, required this.onSnack, required this.onSettings, required this.onSub, required this.onEditProfile, required this.userName, required this.userEmail, required this.disabilityType, required this.initials});

  @override Widget build(BuildContext context){
    final r = context.r;
    final bg = isDark?TC.cardDark:Colors.white; final txt = isDark?TC.txtDark:TC.txtLight;
    final sub = isDark?TC.subDark:TC.subLight; final div = isDark?TC.borderDark:TC.borderLight; final brd = isDark?TC.cardDark:Colors.white;
    final displayEmail = userEmail.isNotEmpty?userEmail:'${userName.toLowerCase().replaceAll(' ','_')}@tuna.id';
    final avatarSize = r.isSmall ? 64.0 : 76.0;

    Widget mi(IconData icon, String title, String subtitle, VoidCallback onTap, {Color ic=TC.primary}) => _PressBtn(onTap:onTap, child: Container(
      padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 10 : 14), margin: EdgeInsets.only(bottom:3),
      child: Row(children:[
        Container(width: r.isSmall ? 38 : 44, height: r.isSmall ? 38 : 44, decoration: BoxDecoration(color:ic.withAlpha(26), borderRadius: BorderRadius.circular(r.radiusSm)), child: Icon(icon,color:ic, size: r.isSmall ? 17 : 20)),
        SizedBox(width: r.isSmall ? 10 : 14),
        Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[Text(title, style: TextStyle(color:txt, fontSize: r.sp(14), fontWeight:FontWeight.w700)), Text(subtitle, style: TextStyle(color:sub, fontSize: r.sp(12)))])),
        Icon(Icons.chevron_right_rounded, color:sub, size:20)])));

    return Container(
      decoration: BoxDecoration(color:bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(mainAxisSize:MainAxisSize.min, children:[
        Container(height: r.isSmall ? 74 : 96, decoration: const BoxDecoration(gradient:TC.blueGrad, borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
        Padding(padding: EdgeInsets.fromLTRB(r.hPad, 0, r.hPad, MediaQuery.of(context).padding.bottom + 10), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
          Transform.translate(offset: Offset(0, -(avatarSize * 0.5)), child: Container(width:avatarSize, height:avatarSize,
            decoration: BoxDecoration(shape:BoxShape.circle, gradient:TC.blueGrad, border:Border.all(color:brd, width:4)),
            child: Stack(alignment:Alignment.center, children:[
              Text(initials, style: TextStyle(color:Colors.white, fontSize: r.sp(r.isSmall ? 22 : 26), fontWeight:FontWeight.w900)),
              Positioned(bottom:2,right:2, child: Container(width:18,height:18, decoration: BoxDecoration(shape:BoxShape.circle, color:TC.green, border:Border.all(color:brd,width:3)))),
            ]))),
          Transform.translate(offset: Offset(0, -(avatarSize * 0.36)), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
            Text(userName, style: TextStyle(color:txt, fontSize: r.sp(r.isSmall ? 18 : 22), fontWeight:FontWeight.w900)),
            Text('$displayEmail · TUNA', style: TextStyle(color:sub, fontSize: r.sp(12)), overflow: TextOverflow.ellipsis),
            SizedBox(height: r.isSmall ? 8 : 12),
            Wrap(spacing: r.isSmall ? 6 : 8, runSpacing:6, children:[
              Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 9 : 12, vertical: r.isSmall ? 4 : 6), decoration: BoxDecoration(color:Color(0x1F1E88FF), border:Border.all(color:Color(0x331E88FF)), borderRadius: BorderRadius.circular(22)),
                child: Row(mainAxisSize:MainAxisSize.min, children:[Container(width:7,height:7, decoration: const BoxDecoration(shape:BoxShape.circle,color:TC.green)), SizedBox(width:5), Text('Online', style: TextStyle(color:TC.primary, fontSize: r.sp(12), fontWeight:FontWeight.w700))])),
              Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 9 : 12, vertical: r.isSmall ? 4 : 6), decoration: BoxDecoration(color:Color(0x1F1E88FF), border:Border.all(color:Color(0x331E88FF)), borderRadius: BorderRadius.circular(22)),
                child: Text(disabilityType, style: TextStyle(color:TC.primary, fontSize: r.sp(12), fontWeight:FontWeight.w700))),
            ]),
            Divider(height: r.spMd, color:div),
            mi(Icons.edit_outlined,'Edit Profil','Ubah nama dan informasi',onEditProfile),
            mi(Icons.settings_outlined,'Pengaturan','Aksesibilitas & preferensi',onSettings),
            mi(Icons.star_rounded,'Kelola Langganan','Akun Free · Upgrade ke Premium',onSub, ic: const Color(0xFFFFB347)),
            Divider(height: r.isSmall ? 12 : 18, color:div),
            _PressBtn(onTap:(){
              onClose();
              Future.delayed(const Duration(milliseconds:300),(){
                if(context.mounted){ context.read<AuthProvider>().logout(); Navigator.of(context).pushAndRemoveUntil(PageRouteBuilder(pageBuilder:(_,a,__)=> const SplashScreen(),transitionsBuilder:(_,anim,__,child)=>FadeTransition(opacity:anim,child:child),transitionDuration: const Duration(milliseconds:500)),(route)=>false); }
              });
            },
              child: Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 12 : 16, vertical: r.isSmall ? 11 : 14),
                decoration: BoxDecoration(color:Color(0x14E53935), border:Border.all(color:Color(0x26E53935)), borderRadius: BorderRadius.circular(r.radiusSm)),
                child: const Row(mainAxisAlignment:MainAxisAlignment.center, children:[Icon(Icons.logout_rounded,color:TC.red,size:20),SizedBox(width:10),Text('Keluar dari Akun',style:TextStyle(color:TC.red,fontSize:16,fontWeight:FontWeight.w700))]))),
          ])),
        ])),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// VOICE GUIDE SHEET
// ═══════════════════════════════════════════════════════════════

class _VoiceGuideSheet extends StatelessWidget {
  final bool isDark; final VoidCallback onClose; final Function(String) onCmd;
  const _VoiceGuideSheet({required this.isDark, required this.onClose, required this.onCmd});

  @override Widget build(BuildContext context){
    final r = context.r;
    final bg = isDark?TC.cardDark:Colors.white; final txt = isDark?TC.txtDark:TC.txtLight; final sub = isDark?TC.subDark:TC.subLight;
    final cmds = [
      {'l':'"Beranda"','s':'Halaman utama','k':'beranda','c':TC.primary},
      {'l':'"Toko"','s':'Marketplace','k':'toko','c':TC.primary},
      {'l':'"Video"','s':'Video Edukasi','k':'video','c':TC.primary},
      {'l':'"Trixie"','s':'AI Asisten','k':'trixie','c':TC.primary},
      {'l':'"Cari"','s':'Buka pencarian','k':'cari','c':const Color(0xFF10B981)},
      {'l':'"Profil"','s':'Buka profil','k':'profil','c':TC.primary},
      {'l':'"Notif"','s':'Cek notifikasi','k':'notifikasi','c':TC.red},
      {'l':'"Setelan"','s':'Buka pengaturan','k':'pengaturan','c':TC.subLight},
      {'l':'"Gelap"','s':'Mode gelap','k':'mode gelap','c':TC.primary},
      {'l':'"Terang"','s':'Mode terang','k':'mode terang','c':TC.amber},
      {'l':'"Besar"','s':'Teks besar','k':'teks besar','c':TC.green},
      {'l':'"Normal"','s':'Teks normal','k':'teks normal','c':TC.teal},
      {'l':'"Getaran On"','s':'Aktifkan getaran','k':'getaran hidup','c':TC.teal},
      {'l':'"Getaran Off"','s':'Matikan getaran','k':'getaran mati','c':TC.subLight},
      {'l':'"Kontras"','s':'Kontras tinggi','k':'kontras tinggi','c':TC.orange},
      {'l':'"Bahasa ID"','s':'Bahasa Indonesia','k':'bahasa indonesia','c':TC.green},
      {'l':'"Cari Kacamata"','s':'Cari produk kacamata','k':'cari kacamata','c':TC.primary},
      {'l':'"Cari Tongkat"','s':'Cari produk tongkat','k':'cari tongkat','c':TC.primary},
      {'l':'"Cari Dengar"','s':'Cari alat bantu dengar','k':'cari dengar','c':TC.primary},
      {'l':'"Video Tunanetra"','s':'Video untuk tunanetra','k':'video tunanetra','c':TC.primary},
      {'l':'"Video Tunarungu"','s':'Video untuk tunarungu','k':'video tunarungu','c':TC.primary},
      {'l':'"Bantuan"','s':'Panduan suara','k':'bantuan','c':TC.teal},
    ];
    final gridAspect = r.isSmall ? 2.2 : r.isMedium ? 2.5 : 2.8;
    return Container(
      decoration: BoxDecoration(color:bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
      padding: EdgeInsets.fromLTRB(r.hPad, r.isSmall ? 14 : 20, r.hPad, 30),
      child: Column(mainAxisSize:MainAxisSize.min, children:[
        Container(width:46,height:5,margin: EdgeInsets.only(bottom: r.isSmall ? 10 : 16), decoration: BoxDecoration(color:sub.withAlpha(76), borderRadius: BorderRadius.circular(3))),
        Row(children:[
          Container(width: r.isSmall ? 38 : 44, height: r.isSmall ? 38 : 44, decoration: const BoxDecoration(gradient:TC.blueGrad, borderRadius:BorderRadius.all(Radius.circular(14))), child: Icon(Icons.mic, color:Colors.white, size: r.isSmall ? 18 : 22)),
          SizedBox(width: r.isSmall ? 10 : 14),
          Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
            Text('Panduan Perintah Suara', style: TextStyle(color:txt, fontSize: r.sp(15), fontWeight:FontWeight.w800)),
            Text('Mikrofon selalu aktif otomatis', style: TextStyle(color:sub, fontSize: r.sp(12))),
          ])),
          _PressBtn(onTap:onClose, child: Container(width:32,height:32, decoration: BoxDecoration(shape:BoxShape.circle, color:Color(0x1A1E88FF)), child: const Icon(Icons.close,color:TC.primary,size:15))),
        ]),
        SizedBox(height: r.isSmall ? 10 : 16),
        Align(alignment:Alignment.centerLeft, child: Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 9 : 12, vertical: r.isSmall ? 5 : 7), decoration: BoxDecoration(color:Color(0x141E88FF), borderRadius: BorderRadius.circular(r.radiusSm)), child: Text('🗺 PERINTAH SUARA', style: TextStyle(color:txt, fontSize: r.sp(12), fontWeight:FontWeight.w700)))),
        SizedBox(height: r.isSmall ? 7 : 10),
        GridView.count(crossAxisCount:2, shrinkWrap:true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: r.isSmall ? 6 : 8, crossAxisSpacing: r.isSmall ? 6 : 8, childAspectRatio:gridAspect,
          children:cmds.map((c) => _PressBtn(onTap:(){ onClose(); onCmd(c['k']as String); },
            child: Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 8 : 12, vertical: r.isSmall ? 6 : 10),
              decoration: BoxDecoration(color:Color(0x121E88FF), border:Border.all(color:Color(0x261E88FF)), borderRadius: BorderRadius.circular(r.radiusSm)),
              child: Row(children:[
                Container(width: r.isSmall ? 26 : 32, height: r.isSmall ? 26 : 32, decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), color: Color.fromRGBO((c['c']as Color).red,(c['c']as Color).green,(c['c']as Color).blue,0.15)),
                  child: Icon(Icons.keyboard_voice_rounded, color:c['c']as Color, size: r.isSmall ? 13 : 16)),
                SizedBox(width: r.isSmall ? 6 : 10),
                Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, mainAxisAlignment:MainAxisAlignment.center, children:[
                  Text(c['l']as String, style: TextStyle(color:txt, fontSize: r.sp(r.isSmall ? 10 : 12), fontWeight:FontWeight.w700), overflow:TextOverflow.ellipsis),
                  Text(c['s']as String, style: TextStyle(color:sub, fontSize: r.sp(r.isSmall ? 9 : 10)), overflow:TextOverflow.ellipsis),
                ])),
              ])))).toList()),
        SizedBox(height: r.isSmall ? 10 : 16),
        Container(padding: EdgeInsets.all(r.isSmall ? 10 : 14), decoration: BoxDecoration(color:Color(0x144CAF50), border:Border.all(color:Color(0x334CAF50)), borderRadius: BorderRadius.circular(r.radiusSm)),
          child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
            Row(children:[Icon(Icons.auto_fix_high_rounded,color:TC.green, size: r.isSmall ? 17 : 20), SizedBox(width:7), Text('Mode Auto-Aktif', style: TextStyle(color:txt, fontSize: r.sp(12), fontWeight:FontWeight.w700))]),
            SizedBox(height: r.isSmall ? 5 : 8),
            Text('🎙 Mikrofon selalu aktif sejak buka app.', style: TextStyle(color:sub, fontSize: r.sp(11), height:1.5)),
            Text('⏳ Jika 8 detik senyap, Trixie bertanya.', style: TextStyle(color:sub, fontSize: r.sp(11), height:1.5)),
            Text('🔇 Ketuk tombol mikrofon untuk jeda/aktifkan.', style: TextStyle(color:sub, fontSize: r.sp(11), height:1.5)),
          ])),
        SizedBox(height: MediaQuery.of(context).padding.bottom),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// MIC FAB — No mute state, just pause/resume by button
// ═══════════════════════════════════════════════════════════════

enum MicState { idle, listening, hearing }

class _MicFab extends StatefulWidget {
  final MicState state;
  final bool speechAvailable, isDark, isTtsSpeaking;
  final String voiceOutput;
  final ValueNotifier<int> silenceNotifier;
  final VoidCallback onTap, onOpenGuide;
  final Function(String) onVoiceCmd;
  const _MicFab({required this.state, required this.speechAvailable, required this.isDark, required this.voiceOutput, required this.isTtsSpeaking, required this.silenceNotifier, required this.onTap, required this.onVoiceCmd, required this.onOpenGuide});
  @override State<_MicFab> createState() => _MicFabState();
}

class _MicFabState extends State<_MicFab> with TickerProviderStateMixin {
  late AnimationController _ripple, _wave, _pulse;
  bool _showPanel = false;

  @override
  void initState(){
    super.initState();
    _ripple = AnimationController(vsync:this, duration: const Duration(seconds:2))..repeat();
    _wave   = AnimationController(vsync:this, duration: const Duration(milliseconds:800))..repeat(reverse:true);
    _pulse  = AnimationController(vsync:this, duration: const Duration(milliseconds:1200))..repeat(reverse:true);
  }
  @override
  void dispose(){ _ripple.dispose(); _wave.dispose(); _pulse.dispose(); super.dispose(); }

  Color get _col {
    if (widget.isTtsSpeaking) return TC.amber;
    switch (widget.state) {
      case MicState.idle:      return TC.primaryDark;
      case MicState.listening: return TC.green;
      case MicState.hearing:   return TC.green;
    }
  }

  @override
  Widget build(BuildContext context){
    final r = context.r;
    final isActive = widget.state != MicState.idle && !widget.isTtsSpeaking;
    final isPaused = widget.state == MicState.idle && !widget.isTtsSpeaking;
    final panelW = r.isSmall ? 220.0 : 260.0;
    final fabSize = r.fabSize;
    final fabIconSize = r.fabIconSize;

    return Column(mainAxisSize:MainAxisSize.min, crossAxisAlignment:CrossAxisAlignment.end, children:[
      if (_showPanel && !isActive)
        Container(width:panelW, margin: EdgeInsets.only(bottom: r.isSmall ? 7 : 10),
          padding: EdgeInsets.all(r.isSmall ? 12 : 16),
          decoration: BoxDecoration(color: const Color(0xEE0D1117), border: Border.all(color: Color(0x591E88FF)), borderRadius: BorderRadius.circular(r.radiusMd)),
          child: Column(crossAxisAlignment:CrossAxisAlignment.start, mainAxisSize:MainAxisSize.min, children:[
            Row(children:[Container(width:9,height:9, decoration: BoxDecoration(shape:BoxShape.circle, color: widget.speechAvailable?TC.green:TC.red)), SizedBox(width:7),
              Expanded(child: Text(widget.speechAvailable?'Mikrofon aktif terus-menerus':'Mikrofon tidak tersedia',
                style: TextStyle(color: widget.speechAvailable?TC.green:TC.red, fontSize: r.sp(11), fontWeight:FontWeight.w700))),
              _PressBtn(onTap:()=>setState(()=>_showPanel=false), child: const Icon(Icons.close,color:Colors.white38,size:15)),
            ]),
            SizedBox(height: r.isSmall ? 7 : 10),
            Text('CONTOH PERINTAH:', style: TextStyle(color:Colors.white38, fontSize: r.sp(10), fontWeight:FontWeight.w700, letterSpacing:0.5)),
            SizedBox(height: r.isSmall ? 6 : 8),
            Wrap(spacing:5,runSpacing:5,children:['beranda','toko','video','trixie','profil','cari','gelap','terang','bantuan'].map((c)=>_PressBtn(onTap:(){setState(()=>_showPanel=false);widget.onVoiceCmd(c);},
              child:Container(padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 8 : 12, vertical:5),
                decoration:BoxDecoration(color:Color(0x331E88FF),border:Border.all(color:Color(0x4C1E88FF)),borderRadius:BorderRadius.circular(9)),
                child:Text('"$c"',style:TextStyle(color:Colors.white,fontSize:r.sp(11),fontWeight:FontWeight.w700))))).toList()),
            SizedBox(height: r.isSmall ? 6 : 8),
            _PressBtn(onTap:(){setState(()=>_showPanel=false);widget.onOpenGuide();},
              child:Container(width:double.infinity, padding: EdgeInsets.symmetric(vertical: r.isSmall ? 7 : 9),
                decoration:BoxDecoration(color:Color(0x261E88FF),border:Border.all(color:Color(0x401E88FF)),borderRadius:BorderRadius.circular(9)),
                child:Center(child:Text('Lihat semua perintah →',style:TextStyle(color:TC.primaryLight,fontSize:r.sp(11),fontWeight:FontWeight.w700))))),
          ])),

      if (isActive && !widget.isTtsSpeaking)
        Container(width: r.isSmall ? 195.0 : 240.0, margin: EdgeInsets.only(bottom: r.isSmall ? 7 : 10),
          padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 10 : 14, vertical: r.isSmall ? 9 : 12),
          decoration: BoxDecoration(color: const Color(0xEE0D1117), border: Border.all(color: _col.withAlpha(102)), borderRadius: BorderRadius.circular(r.radiusSm)),
          child: Column(crossAxisAlignment:CrossAxisAlignment.start, mainAxisSize:MainAxisSize.min, children:[
            Row(children:[Container(width:7,height:7, decoration: BoxDecoration(shape:BoxShape.circle,color:_col)), SizedBox(width:7),
              Text(widget.state==MicState.listening?'Mendengarkan terus...':'Memproses...', style: TextStyle(color:_col,fontSize:r.sp(11),fontWeight:FontWeight.w700))]),
            SizedBox(height:4),
            Text(widget.voiceOutput, style: TextStyle(color:widget.state==MicState.hearing?TC.green:Colors.white,fontSize:r.sp(12),fontWeight:FontWeight.w600), maxLines:3, overflow:TextOverflow.ellipsis),
          ])),

      if (widget.isTtsSpeaking)
        Container(width: r.isSmall ? 195.0 : 240.0, margin: EdgeInsets.only(bottom: r.isSmall ? 7 : 10),
          padding: EdgeInsets.symmetric(horizontal: r.isSmall ? 10 : 14, vertical: r.isSmall ? 9 : 12),
          decoration: BoxDecoration(color: const Color(0xEE0D1117), border: Border.all(color: TC.amber.withAlpha(102)), borderRadius: BorderRadius.circular(r.radiusSm)),
          child: Column(crossAxisAlignment:CrossAxisAlignment.start, mainAxisSize:MainAxisSize.min, children:[
            Row(children:[Container(width:7,height:7, decoration: const BoxDecoration(shape:BoxShape.circle,color:TC.amber)), SizedBox(width:7), Text('Panduan suara berbicara...', style: TextStyle(color:TC.amber,fontSize:r.sp(11),fontWeight:FontWeight.w700))]),
            SizedBox(height:4),
            Text(widget.voiceOutput, style: TextStyle(color:Colors.white70,fontSize:r.sp(11)), maxLines:2, overflow:TextOverflow.ellipsis),
          ])),

      Row(mainAxisSize:MainAxisSize.min, children:[
        _PressBtn(onTap:()=>setState(()=>_showPanel=!_showPanel),
          child: AnimatedContainer(duration: const Duration(milliseconds:200),
            width: r.isSmall ? 34 : 40, height: r.isSmall ? 34 : 40, margin: EdgeInsets.only(right: r.isSmall ? 7 : 10),
            decoration: BoxDecoration(shape:BoxShape.circle, color: _showPanel?Color(0x4C1E88FF): const Color(0xEE0D1117), border: Border.all(color:Color(0x661E88FF))),
            child: Icon(Icons.record_voice_over_outlined, color:TC.primaryLight, size: r.isSmall ? 16 : 20))),
        _PressBtn(onTap:widget.onTap,
          child: SizedBox(width:fabSize+10, height:fabSize+10, child: Stack(alignment:Alignment.center, children:[
            if (widget.state==MicState.listening && !widget.isTtsSpeaking)
              ...[1,2,3].map((d) => AnimatedBuilder(animation:_ripple, builder:(_,__){
                final t=(_ripple.value-(d-1)*0.33).abs()%1.0;
                final sz = fabSize + t * 22;
                return Container(width:sz,height:sz, decoration: BoxDecoration(shape:BoxShape.circle, border:Border.all(color:Color.fromRGBO(76,175,80,(1-t)*0.45),width:1.5)));
              })),
            AnimatedBuilder(animation:_pulse, builder:(_,__){
              final scale = widget.state==MicState.listening&&!widget.isTtsSpeaking?1.0+_pulse.value*0.04:1.0;
              return Transform.scale(scale:scale, child: AnimatedContainer(duration: const Duration(milliseconds:300),
                width:fabSize, height:fabSize,
                decoration: BoxDecoration(shape:BoxShape.circle,
                  gradient: LinearGradient(begin:Alignment.topLeft, end:Alignment.bottomRight,
                    colors: [Color.fromARGB(_col.alpha, min(_col.red+30,255), _col.green, _col.blue), _col]),
                  boxShadow:[BoxShadow(color:_col.withAlpha(115), blurRadius:20, offset: const Offset(0,5))]),
                child: isPaused
                  ? Icon(Icons.mic_off_rounded, color:Colors.white, size:fabIconSize)
                  : (widget.state==MicState.listening && !widget.isTtsSpeaking
                    ? AnimatedBuilder(animation:_wave, builder:(_,__)=>Row(mainAxisAlignment:MainAxisAlignment.center, crossAxisAlignment:CrossAxisAlignment.center,
                        children:[6.0,11.0,8.0,11.0,6.0].map((h)=>Container(width:r.isSmall?3:4, height:h*(0.4+0.6*_wave.value),
                          margin: EdgeInsets.symmetric(horizontal:r.isSmall?1.0:1.5),
                          decoration: BoxDecoration(color: const Color(0xD9FFFFFF), borderRadius: BorderRadius.circular(2)))).toList()))
                    : Icon(widget.state==MicState.hearing?Icons.check_rounded:Icons.mic, color:Colors.white, size:fabIconSize)),
              ));
            }),
          ]))),
      ]),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════
// REUSABLE WIDGETS
// ═══════════════════════════════════════════════════════════════

class _WaveBars extends StatefulWidget { @override State<_WaveBars> createState() => _WaveBarsState(); }
class _WaveBarsState extends State<_WaveBars> with TickerProviderStateMixin {
  late AnimationController _c;
  @override void initState(){super.initState();_c=AnimationController(vsync:this,duration: const Duration(milliseconds:800))..repeat(reverse:true);}
  @override void dispose(){_c.dispose();super.dispose();}
  @override Widget build(BuildContext ctx)=>AnimatedBuilder(animation:_c,builder:(_,__)=>Row(crossAxisAlignment:CrossAxisAlignment.center,
    children:[8.0,14.0,10.0,14.0,8.0].map((h)=>Container(width:3,height:h*(0.4+0.6*_c.value),margin: const EdgeInsets.symmetric(horizontal:1),decoration:BoxDecoration(color:Color(0xCCFFFFFF),borderRadius:BorderRadius.circular(2)))).toList()));
}

class _HeaderChip extends StatelessWidget {
  final String label;
  final double fontSize;
  const _HeaderChip(this.label, {this.fontSize = 12});
  @override Widget build(BuildContext ctx)=>Container(padding: const EdgeInsets.symmetric(horizontal:14,vertical:8),decoration:BoxDecoration(color:Color(0x33FFFFFF),border:Border.all(color:Color(0x66FFFFFF)),borderRadius:BorderRadius.circular(20)),child:Text(label,style:TextStyle(color:Colors.white,fontSize:fontSize,fontWeight:FontWeight.w700)));
}

class _ServiceCard extends StatelessWidget {
  final IconData icon; final String label; final Color txt, cardBg, brd; final VoidCallback onTap; final R r;
  const _ServiceCard(this.icon, this.label, this.txt, this.cardBg, this.brd, this.onTap, this.r);
  @override Widget build(BuildContext ctx) => Semantics(
    button: true,
    label: label.replaceAll('\n', ' '),
    child: _PressBtn(onTap:onTap, child: Container(
    padding: EdgeInsets.all(r.isSmall ? 13 : 18),
    decoration: BoxDecoration(color:cardBg, border:Border.all(color:brd,width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)),
    child: Row(children:[
      Container(width: r.isSmall ? 40 : 48, height: r.isSmall ? 40 : 48, decoration: BoxDecoration(gradient:TC.blueGrad, borderRadius:BorderRadius.all(Radius.circular(r.radiusSm))), child: Icon(icon, color:Colors.white, size: r.isSmall ? 18 : 22)),
      SizedBox(width: r.isSmall ? 8 : 12),
      Expanded(child: Text(label, style: TextStyle(color:txt, fontSize: r.sp(13), fontWeight:FontWeight.w700, height:1.3), overflow:TextOverflow.ellipsis)),
    ]))));
}

class _ProductCardHome extends StatelessWidget {
  final String cat, name, price; final bool isBest; final IconData icon; final bool isDark; final Color iconColor; final R r;
  const _ProductCardHome(this.cat, this.name, this.price, this.isBest, this.icon, this.isDark, {required this.iconColor, required this.r});
  @override Widget build(BuildContext ctx){
    final card=isDark?TC.cardDark:Colors.white; final brd=isDark?TC.borderDark:TC.borderLight;
    final txt=isDark?TC.txtDark:TC.txtLight; final sub=isDark?TC.subDark:TC.subLight;
    return Container(width: r.productCardW,
      decoration: BoxDecoration(color:card, border:Border.all(color:brd,width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)),
      child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
        SizedBox(height: r.productImgH, child: Container(width:double.infinity,
          decoration: BoxDecoration(color: Color.fromRGBO(iconColor.red,iconColor.green,iconColor.blue,isDark?0.13:0.08), borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusMd - 1))),
          child: Stack(alignment:Alignment.center, children:[
            Container(width: r.isSmall ? 105 : 125, height: r.isSmall ? 105 : 125, decoration: BoxDecoration(shape:BoxShape.circle, color: Color.fromRGBO(iconColor.red,iconColor.green,iconColor.blue,0.06))),
            Container(width: r.isSmall ? 78 : 95, height: r.isSmall ? 78 : 95, decoration: BoxDecoration(shape:BoxShape.circle, color: Color.fromRGBO(iconColor.red,iconColor.green,iconColor.blue,0.09))),
            Icon(icon, color:iconColor, size: r.isSmall ? 66 : 80),
            if(isBest) Positioned(top:8,left:8, child: Container(padding: EdgeInsets.symmetric(horizontal:8,vertical:4), decoration: BoxDecoration(gradient:TC.blueGrad, borderRadius: BorderRadius.circular(7)), child: Text('Terlaris', style: TextStyle(color:Colors.white, fontSize:r.sp(10), fontWeight:FontWeight.w700)))),
          ]))),
        Padding(padding: EdgeInsets.fromLTRB(r.isSmall ? 9 : 13, r.isSmall ? 7 : 10, r.isSmall ? 9 : 13, r.isSmall ? 9 : 12), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
          Text(cat, style: TextStyle(color:sub, fontSize:r.sp(9), fontWeight:FontWeight.w700, letterSpacing:0.8), maxLines:1, overflow:TextOverflow.ellipsis),
          SizedBox(height:2),
          Text(name, style: TextStyle(color:txt, fontSize:r.sp(12), fontWeight:FontWeight.w700, height:1.3), maxLines:2, overflow:TextOverflow.ellipsis),
          SizedBox(height:4),
          Text(price, style: TextStyle(color:iconColor, fontSize:r.sp(13), fontWeight:FontWeight.w800)),
        ])),
      ]));
  }
}

class _VCard extends StatelessWidget {
  final String tag, title, views, dur; final Color tc, tb; final bool dk; final R r;
  const _VCard({required this.tag, required this.tc, required this.tb, required this.title, required this.views, required this.dur, required this.dk, required this.r});
  @override Widget build(BuildContext ctx){
    final card=dk?TC.cardDark:Colors.white; final brd=dk?TC.borderDark:TC.borderLight;
    final txt=dk?TC.txtDark:TC.txtLight; final sub=dk?TC.subDark:TC.subLight;
    final thumbW = r.isSmall ? 88.0 : 108.0;
    final thumbH = r.isSmall ? 62.0 : 76.0;
    return _PressBtn(onTap:(){}, child: Container(
      padding: EdgeInsets.all(r.isSmall ? 10 : 14),
      decoration: BoxDecoration(color:card, border:Border.all(color:brd,width:1.5), borderRadius: BorderRadius.circular(r.radiusMd)),
      child: Row(crossAxisAlignment:CrossAxisAlignment.start, children:[
        Container(width:4, height:thumbH, decoration: BoxDecoration(gradient: LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[tc.withAlpha(204),tc]), borderRadius: BorderRadius.circular(3))),
        SizedBox(width: r.isSmall ? 7 : 10),
        ClipRRect(borderRadius: BorderRadius.circular(r.radiusSm), child: SizedBox(width:thumbW, height:thumbH, child: Stack(children:[
          Container(decoration: BoxDecoration(gradient: LinearGradient(colors:[tc, tc.withAlpha(128)]))),
          Center(child: Container(width: r.isSmall ? 28 : 36, height: r.isSmall ? 28 : 36, decoration: const BoxDecoration(shape:BoxShape.circle,color:Colors.white), child: Icon(Icons.play_arrow_rounded, color:TC.primary, size: r.isSmall ? 16 : 20))),
          Positioned(bottom:5,right:5, child: Container(padding: EdgeInsets.symmetric(horizontal:5,vertical:2), decoration: BoxDecoration(color:Color(0xA6000000), borderRadius: BorderRadius.circular(4)), child: Text(dur, style: TextStyle(color:Colors.white, fontSize:r.sp(10), fontWeight:FontWeight.w600)))),
        ]))),
        SizedBox(width: r.isSmall ? 8 : 13),
        Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
          Container(padding: EdgeInsets.symmetric(horizontal:7,vertical:3), decoration: BoxDecoration(color:tb, borderRadius: BorderRadius.circular(6)), child: Text(tag, style: TextStyle(color:tc, fontSize:r.sp(10), fontWeight:FontWeight.w700))),
          SizedBox(height: r.isSmall ? 4 : 5),
          Text(title, style: TextStyle(color:txt, fontSize:r.sp(12), fontWeight:FontWeight.w700, height:1.4), maxLines:2, overflow:TextOverflow.ellipsis),
          SizedBox(height:3),
          Text('$views penonton', style: TextStyle(color:sub, fontSize:r.sp(11))),
        ])),
      ]),
    ));
  }
}

class _Snack extends StatelessWidget {
  final String text; const _Snack({required this.text});
  @override Widget build(BuildContext ctx) => Container(padding: const EdgeInsets.symmetric(horizontal:18,vertical:14),
    decoration: BoxDecoration(gradient:TC.blueGrad, borderRadius: BorderRadius.circular(16)),
    child: Text(text, style: const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.w600), textAlign:TextAlign.center));
}

// ═══════════════════════════════════════════════════════════════
// VOICE MAP — removed diam/nyala/mute commands
// ═══════════════════════════════════════════════════════════════

const Map<String,Map<String,String>> voiceMap = {
  // Navigasi
  'beranda':          {'target':'home',         'say':'Membuka Beranda'},
  'home':             {'target':'home',         'say':'Membuka Beranda'},
  'toko':             {'target':'market',       'say':'Membuka Marketplace'},
  'market':           {'target':'market',       'say':'Membuka Marketplace'},
  'belanja':          {'target':'market',       'say':'Membuka Marketplace'},
  'video':            {'target':'video',        'say':'Membuka Video Edukasi'},
  'tonton':           {'target':'video',        'say':'Membuka Video Edukasi'},
  'trixie':           {'target':'trixie',       'say':'Membuka AI Trixie'},
  'cari':             {'target':'search',       'say':'Membuka Pencarian'},
  'mencari':          {'target':'search',       'say':'Membuka Pencarian'},
  'profil':           {'target':'__profile',    'say':'Membuka Profil'},
  'akun':             {'target':'__profile',    'say':'Membuka Profil'},
  'pengaturan':       {'target':'setting',      'say':'Membuka Pengaturan'},
  'setelan':          {'target':'setting',      'say':'Membuka Pengaturan'},
  'setting':          {'target':'setting',      'say':'Membuka Pengaturan'},
  'notif':            {'target':'notif',        'say':'Membuka Notifikasi'},
  'notifikasi':       {'target':'notif',        'say':'Membuka Notifikasi'},
  'pemberitahuan':    {'target':'notif',        'say':'Membuka Notifikasi'},
  'langganan':        {'target':'subscription', 'say':'Membuka Langganan'},
  'premium':          {'target':'subscription', 'say':'Membuka Langganan'},
  'subscribe':        {'target':'subscription', 'say':'Membuka Langganan'},
  'bantuan':          {'target':'__faq',        'say':'Membuka Bantuan'},
  'faq':              {'target':'__faq',        'say':'Membuka Bantuan'},

  // Tema
  'gelap':            {'target':'darkmode',     'say':'Mengaktifkan Mode Gelap'},
  'mode gelap':       {'target':'darkmode',     'say':'Mengaktifkan Mode Gelap'},
  'tema gelap':       {'target':'darkmode',     'say':'Mengaktifkan Mode Gelap'},
  'terang':           {'target':'lightmode',    'say':'Mengaktifkan Mode Terang'},
  'mode terang':      {'target':'lightmode',    'say':'Mengaktifkan Mode Terang'},
  'tema terang':      {'target':'lightmode',    'say':'Mengaktifkan Mode Terang'},

  // Teks
  'besar':            {'target':'bigtext_on',   'say':'Mengaktifkan Teks Besar'},
  'teks besar':       {'target':'bigtext_on',   'say':'Mengaktifkan Teks Besar'},
  'perbesar':         {'target':'bigtext_on',   'say':'Mengaktifkan Teks Besar'},
  'normal':           {'target':'bigtext_off',  'say':'Menonaktifkan Teks Besar'},
  'teks normal':      {'target':'bigtext_off',  'say':'Menonaktifkan Teks Besar'},
  'kecil':            {'target':'bigtext_off',  'say':'Menonaktifkan Teks Besar'},

  // Aksesibilitas
  'mode suara':       {'target':'voice_on',     'say':'Mengaktifkan Mode Suara'},
  'suara aktif':      {'target':'voice_on',     'say':'Mengaktifkan Mode Suara'},
  'nonaktif suara':   {'target':'voice_off',    'say':'Menonaktifkan Mode Suara'},
  'getaran hidup':    {'target':'vibrate_on',   'say':'Mengaktifkan Getaran'},
  'aktifkan getaran': {'target':'vibrate_on',   'say':'Mengaktifkan Getaran'},
  'getaran mati':     {'target':'vibrate_off',  'say':'Menonaktifkan Getaran'},
  'matikan getaran':  {'target':'vibrate_off',  'say':'Menonaktifkan Getaran'},
  'kontras tinggi':   {'target':'contrast_on',  'say':'Mengaktifkan Kontras Tinggi'},
  'kontras normal':   {'target':'contrast_off', 'say':'Menonaktifkan Kontras Tinggi'},
  'bahasa indonesia': {'target':'lang_id',      'say':'Bahasa Indonesia Diaktifkan'},
  'bahasa inggris':   {'target':'lang_en',      'say':'Language Changed to English'},
  'english':          {'target':'lang_en',      'say':'Language Changed to English'},

  // Pencarian Produk
  'cari kacamata':              {'target':'cari_kacamata', 'say':'Mencari produk kacamata'},
  'cari tongkat':               {'target':'cari_tongkat',  'say':'Mencari produk tongkat pintar'},
  'cari tongkat pintar':        {'target':'cari_tongkat',  'say':'Mencari produk tongkat pintar'},
  'cari dengar':                {'target':'cari_dengar',   'say':'Mencari alat bantu dengar'},
  'cari alat bantu dengar':     {'target':'cari_dengar',   'say':'Mencari alat bantu dengar'},
  'cari aac':                   {'target':'cari_aac',      'say':'Mencari produk AAC'},
  'cari braille':               {'target':'cari_braille',  'say':'Mencari produk braille'},
  'cari speech':                {'target':'cari_speech',   'say':'Mencari speech generator'},
  'cari speech generator':      {'target':'cari_speech',   'say':'Mencari speech generator'},

  // Pencarian Video
  'video tunanetra':  {'target':'video_tunanetra',  'say':'Mencari video untuk tunanetra'},
  'video tunarungu':  {'target':'video_tunarungu',  'say':'Mencari video untuk tunarungu'},
  'video tunawicara': {'target':'video_tunawicara', 'say':'Mencari video untuk tunawicara'},
  'video tips':       {'target':'video_tips',       'say':'Mencari video tips aksesibilitas'},

  // Kamera & Chat
  'kamera':   {'target':'camera', 'say':'Camera On Point'},
  'foto':     {'target':'camera', 'say':'Camera On Point'},
  'chat':     {'target':'chat',   'say':'Call dan Chat'},
  'obrolan':  {'target':'chat',   'say':'Call dan Chat'},
  'pesan':    {'target':'chat',   'say':'Call dan Chat'},
  'telepon':  {'target':'chat',   'say':'Call dan Chat'},
};