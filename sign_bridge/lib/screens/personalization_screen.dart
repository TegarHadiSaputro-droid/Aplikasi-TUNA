import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constant/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'completion_screen.dart';

class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});
  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen>
    with TickerProviderStateMixin {

  final FlutterTts       _tts = FlutterTts();
  final stt.SpeechToText _stt = stt.SpeechToText();

  int  _step      = 0;
  bool _loading   = false;
  bool _listening = false;
  bool _sttReady  = false;

  // ── FIX: flag eksplisit apakah TTS sedang bicara ──────────
  bool _ttsSpeaking = false;

  String? _disabilityType;
  String? _severity;
  String? _duration;
  String? _commPref;
  final Set<String> _features = {};

  static const int      _idleSeconds  = 7;
  // ── FIX: delay lebih panjang supaya echo speaker hilang ───
  static const Duration _micOpenDelay = Duration(milliseconds: 1200);

  Timer? _idleTimer;
  int    _lastAutoStep = -1;

  static const _voiceKeys = <String, List<String>>{
    'Tunanetra' : ['tunanetra','buta','penglihatan','netra'],
    'Tunarungu' : ['tunarungu','tuli','pendengaran','rungu'],
    'Tunawicara': ['tunawicara','bisu','bicara','wicara'],
    'Kombinasi' : ['kombinasi','campuran','lebih dari satu','dua'],
    'Ringan'    : ['ringan','sedikit','kecil'],
    'Sedang'    : ['sedang','cukup','menengah'],
    'Berat'     : ['berat','parah','sangat','ekstrem'],
    'Sejak lahir'    : ['lahir','bawaan','sejak lahir'],
    'Kurang 1 tahun' : ['kurang satu','baru','sebentar','setahun'],
    '1 – 3 tahun'    : ['satu sampai tiga','satu tiga','beberapa tahun'],
    'Lebih 3 tahun'  : ['lebih tiga','tiga tahun','lama','sudah lama'],
    'Panduan Suara'  : ['suara','audio','dengar','panduan suara'],
    'Teks & Visual'  : ['teks','visual','tulisan','baca'],
    'Suara + Teks'   : ['kombinasi','keduanya','suara teks','gabungan'],
    'Getar & Visual' : ['getar','vibrate','tanpa suara'],
  };

  @override
  void initState() {
    super.initState();
    _setupTts();
    _setupStt();
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _speakQuestionThenListen();
    });
  }

  Future<void> _setupTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(0.9);
    await _tts.setPitch(1.0);

    // ── FIX: lacak state TTS dengan handler ───────────────
    _tts.setStartHandler(() {
      if (mounted) setState(() => _ttsSpeaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _ttsSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _ttsSpeaking = false);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _ttsSpeaking = false);
    });
  }

  Future<void> _setupStt() async {
    _sttReady = await _stt.initialize(
      onStatus: (s) {
        if (!mounted) return;
        if (s == 'done' || s == 'notListening')
          setState(() => _listening = false);
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _listening = false);
      },
    );
    if (mounted) setState(() {});
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    if (_answered) return;
    _idleTimer = Timer(const Duration(seconds: _idleSeconds), () {
      if (!mounted || _listening || _answered || _ttsSpeaking) return;
      if (_lastAutoStep == _step) return;
      _lastAutoStep = _step;
      _openMicNow();
    });
  }

  void _cancelIdleTimer() => _idleTimer?.cancel();

  Future<void> _speakQuestionThenListen() async {
    final sd   = _steps[_step];
    final opts = sd.options.map((o) => o.label).join(', ');
    final text = '${sd.question} Pilihan: $opts. Ucapkan pilihan Anda.';
    await _speakAndWait(text);
    if (mounted) {
      _resetIdleTimer();
      _openMicNow();
    }
  }

  /// ── FIX: Pastikan mic TIDAK dibuka sebelum TTS benar-benar selesai ──
  Future<void> _speakAndWait(String text) async {
    // Hentikan STT dulu
    if (_stt.isListening) {
      await _stt.stop();
      setState(() => _listening = false);
    }

    // Tunggu sedikit agar mic pipeline benar-benar tutup
    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;
    setState(() => _ttsSpeaking = true);

    final completer = Completer<void>();

    // Override completion handler sementara untuk completer ini
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _ttsSpeaking = false);
      if (!completer.isCompleted) completer.complete();
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _ttsSpeaking = false);
      if (!completer.isCompleted) completer.complete();
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _ttsSpeaking = false);
      if (!completer.isCompleted) completer.complete();
    });

    final fallback = Timer(const Duration(seconds: 20), () {
      if (mounted) setState(() => _ttsSpeaking = false);
      if (!completer.isCompleted) completer.complete();
    });

    await _tts.speak(text);
    await completer.future;
    fallback.cancel();

    // ── FIX: Buffer ekstra setelah TTS selesai sebelum buka mic ──
    // Ini mencegah echo/resonansi speaker terekam
    await Future.delayed(_micOpenDelay);
    if (mounted) setState(() => _ttsSpeaking = false);
  }

  /// ── FIX: Cek _ttsSpeaking sebelum buka mic ────────────────
  Future<void> _openMicNow() async {
    if (!_sttReady || !mounted) return;
    if (_stt.isListening) return;
    // Jangan buka mic jika TTS masih bicara
    if (_ttsSpeaking) return;

    await _tts.stop();
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted || _ttsSpeaking) return;

    setState(() => _listening = true);

    await _stt.listen(
      localeId:       'id_ID',
      listenFor:      const Duration(seconds: 15),
      pauseFor:       const Duration(seconds: 3),
      partialResults: false,
      cancelOnError:  true,
      onResult: (r) {
        if (!mounted || !r.finalResult) return;
        _handleVoice(r.recognizedWords.toLowerCase().trim());
      },
    );
  }

  Future<void> _toggleListen() async {
    _cancelIdleTimer();
    if (_stt.isListening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    // ── FIX: Jika TTS sedang jalan, hentikan dulu ──
    if (_ttsSpeaking) {
      await _tts.stop();
      setState(() => _ttsSpeaking = false);
      await Future.delayed(const Duration(milliseconds: 500));
    }
    await _openMicNow();
  }

  void _handleVoice(String words) async {
    setState(() => _listening = false);
    await _stt.stop();

    final opts = _steps[_step].options.map((o) => o.label).toList();
    for (final opt in opts) {
      final keys = _voiceKeys[opt] ?? [];
      for (final k in keys) {
        if (words.contains(k)) {
          _select(opt);
          await _speakAndWait('Dipilih: $opt');
          if (mounted) {
            await Future.delayed(const Duration(milliseconds: 300));
            _next();
          }
          return;
        }
      }
    }
    await _speakAndWait(
        'Maaf, tidak dikenali. Coba ucapkan lagi atau pilih dengan layar.');
    if (mounted) _openMicNow();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _tts.stop();
    _stt.stop();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // STEP DATA
  // ═══════════════════════════════════════════════════════════
  List<_StepData> get _steps => [
    _StepData(
      icon: Icons.accessibility_new_rounded,
      tag: 'JENIS DISABILITAS',
      question: 'Apa jenis disabilitas yang Anda miliki?',
      subtitle: 'Pilih kondisi yang paling menggambarkan Anda',
      options: [
        _Opt('Tunanetra',  Icons.visibility_off_outlined,    const Color(0xFF6B8CFF), 'Gangguan penglihatan'),
        _Opt('Tunarungu',  Icons.hearing_disabled_outlined,  const Color(0xFFFF8C42), 'Gangguan pendengaran'),
        _Opt('Tunawicara', Icons.record_voice_over_outlined, const Color(0xFF4CAF7D), 'Gangguan bicara'),
        _Opt('Kombinasi',  Icons.diversity_3_outlined,       const Color(0xFFB06EFF), 'Lebih dari satu kondisi'),
      ],
    ),
    _StepData(
      icon: Icons.bar_chart_rounded,
      tag: 'TINGKAT KEPARAHAN',
      question: 'Seberapa parah kondisi yang Anda alami?',
      subtitle: 'Indikasi warna menunjukkan tingkat dampak pada aktivitas harian',
      isSeverity: true,
      options: [
        _Opt('Ringan', Icons.circle, const Color(0xFF4CAF50),
            'Sedikit mempengaruhi aktivitas sehari-hari'),
        _Opt('Sedang', Icons.circle, const Color(0xFFFFB347),
            'Cukup mempengaruhi, membutuhkan beberapa bantuan'),
        _Opt('Berat',  Icons.circle, const Color(0xFFFF6B6B),
            'Sangat mempengaruhi, memerlukan banyak bantuan'),
      ],
    ),
    _StepData(
      icon: Icons.schedule_rounded,
      tag: 'DURASI KONDISI',
      question: 'Sudah berapa lama Anda mengalami kondisi ini?',
      subtitle: 'Membantu kami menyesuaikan fitur dengan lebih tepat',
      options: [
        _Opt('Sejak lahir',    Icons.child_friendly_outlined,  const Color(0xFF6B8CFF), 'Kondisi bawaan lahir'),
        _Opt('Kurang 1 tahun', Icons.fiber_new_rounded,        const Color(0xFF4CAF7D), 'Baru mengalami'),
        _Opt('1 – 3 tahun',    Icons.hourglass_bottom_rounded, const Color(0xFFFFB347), 'Beberapa tahun terakhir'),
        _Opt('Lebih 3 tahun',  Icons.history_rounded,          const Color(0xFFB06EFF), 'Sudah lama dialami'),
      ],
    ),
    _StepData(
      icon: Icons.forum_outlined,
      tag: 'PREFERENSI KOMUNIKASI',
      question: 'Bagaimana cara Anda ingin aplikasi berkomunikasi?',
      subtitle: 'Kami sesuaikan tampilan dan interaksi aplikasi untuk Anda',
      options: [
        _Opt('Panduan Suara',  Icons.volume_up_rounded,    const Color(0xFF6B8CFF), 'Semua informasi lewat audio'),
        _Opt('Teks & Visual',  Icons.text_fields_rounded,  const Color(0xFF4CAF7D), 'Tampilan teks yang jelas'),
        _Opt('Suara + Teks',   Icons.sync_alt_rounded,     const Color(0xFFFFB347), 'Kombinasi keduanya'),
        _Opt('Getar & Visual', Icons.vibration_rounded,    const Color(0xFFFF6B6B), 'Notifikasi tanpa suara'),
      ],
    ),
  ];

  // ═══════════════════════════════════════════════════════════
  bool get _answered {
    switch (_step) {
      case 0: return _disabilityType != null;
      case 1: return _severity != null;
      case 2: return _duration != null;
      case 3: return _commPref != null;
      default: return false;
    }
  }

  String? get _currentAnswer {
    switch (_step) {
      case 0: return _disabilityType;
      case 1: return _severity;
      case 2: return _duration;
      case 3: return _commPref;
      default: return null;
    }
  }

  void _select(String label) {
    _cancelIdleTimer();
    setState(() {
      switch (_step) {
        case 0: _disabilityType = label; break;
        case 1: _severity       = label; break;
        case 2: _duration       = label; break;
        case 3: _commPref       = label; break;
      }
    });
  }

  void _back() {
    if (_step > 0) {
      _cancelIdleTimer();
      _stt.stop();
      setState(() { _step--; _listening = false; });
      _speakQuestionThenListen();
    }
  }

  double _calcAccuracy() {
    int score = 0;
    if (_disabilityType != null) score += 10;
    if (_severity       != null) score += 10;
    if (_duration       != null) score += 10;
    if (_commPref       != null) score += 10;
    if (_duration == 'Sejak lahir' && (_severity == 'Berat' || _severity == 'Sedang')) score += 15;
    if (_duration == 'Sejak lahir' &&  _severity == 'Ringan') score += 8;
    if (_disabilityType == 'Kombinasi' && _severity == 'Berat')  score += 15;
    if (_disabilityType == 'Kombinasi' && _severity == 'Sedang') score += 10;
    if (_disabilityType != 'Kombinasi' && _severity != null)     score += 12;
    if (_disabilityType == 'Tunanetra'  && _commPref == 'Panduan Suara') score += 13;
    if (_disabilityType == 'Tunarungu'  && (_commPref == 'Teks & Visual' || _commPref == 'Getar & Visual')) score += 13;
    if (_disabilityType == 'Tunawicara' && _commPref == 'Teks & Visual') score += 13;
    if (_disabilityType == 'Kombinasi'  && _commPref == 'Suara + Teks')  score += 13;
    return (score.clamp(0, 100)).toDouble();
  }

  void _buildFeatures() {
    _features.clear();
    if (_disabilityType == 'Tunanetra' || _disabilityType == 'Kombinasi') {
      _features.addAll(['Mode Suara', 'Teks Besar', 'Kontras Tinggi']);
    }
    if (_disabilityType == 'Tunarungu' || _disabilityType == 'Kombinasi') {
      _features.add('Getaran');
    }
    if (_disabilityType == 'Tunawicara') _features.add('Teks Besar');
    if (_severity == 'Berat') _features.add('Kontras Tinggi');
  }

  Future<void> _next() async {
    if (!_answered) {
      await _speakAndWait('Silakan pilih salah satu pilihan terlebih dahulu.');
      if (mounted) _openMicNow();
      return;
    }
    if (_step < _steps.length - 1) {
      _cancelIdleTimer();
      await _stt.stop();
      setState(() { _step++; _listening = false; });
      await _speakQuestionThenListen();
    } else {
      _buildFeatures();
      await _submit();
    }
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    final commMap = {
      'Panduan Suara' : 'suara',
      'Teks & Visual' : 'teks',
      'Suara + Teks'  : 'kombinasi',
      'Getar & Visual': 'visual',
    };
    final auth     = context.read<AuthProvider>();
    final accuracy = _calcAccuracy();
    await auth.savePersonalization({
      'disability_type'         : _disabilityType?.toLowerCase() ?? 'normal',
      'severity'                : _severity?.toLowerCase() ?? 'ringan',
      'duration'                : _duration ?? '-',
      'use_voice_mode'          : _features.contains('Mode Suara'),
      'use_large_text'          : _features.contains('Teks Besar'),
      'use_high_contrast'       : _features.contains('Kontras Tinggi'),
      'use_vibration'           : _features.contains('Getaran'),
      'communication_preference': commMap[_commPref] ?? 'kombinasi',
    });
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pushReplacement(context, PageRouteBuilder(
      pageBuilder: (_, a, __) => CompletionScreen(
        disabilityType: _disabilityType ?? 'Normal',
        severity      : _severity       ?? 'Ringan',
        duration      : _duration       ?? '-',
        commPref      : _commPref        ?? 'Kombinasi',
        accuracy      : accuracy,
        features      : _features.toList(),
      ),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 600),
    ));
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD — semua ukuran pakai LayoutBuilder + MediaQuery
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final sd       = _steps[_step];
    final progress = (_step + 1) / _steps.length;

    return Scaffold(
      // ── FIX: resizeToAvoidBottomInset mencegah overflow saat keyboard muncul
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        onTapDown: (_) => _cancelIdleTimer(),
        child: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGrad),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Ukuran responsif berdasarkan tinggi layar
                final screenH = constraints.maxHeight;
                final isSmall = screenH < 600;  // HP layar kecil (< 5.5")
                final isTall  = screenH > 800;  // HP layar besar (> 6.5")

                return Column(children: [
                  _buildHeader(sd, progress, isSmall),
                  SizedBox(height: isSmall ? 8 : 14),
                  Expanded(child: _buildCard(sd, isSmall, isTall)),
                ]);
              },
            ),
          ),
        ),
      ),
    );
  }

  // ── HEADER ──────────────────────────────────────────────────
  Widget _buildHeader(_StepData sd, double progress, bool isSmall) {
    // Ukuran adaptif
    final iconBox  = isSmall ? 32.0 : 36.0;
    final iconSize = isSmall ? 15.0 : 17.0;
    final tagFs    = isSmall ? 8.0  : 9.0;
    final stepFs   = isSmall ? 10.0 : 11.0;
    final pctFs    = isSmall ? 10.0 : 11.0;
    final micBox   = isSmall ? 34.0 : 38.0;
    final micIcon  = isSmall ? 16.0 : 18.0;
    final listenFs = isSmall ? 10.0 : 11.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, isSmall ? 10 : 14, 16, 0),
      child: Column(children: [
        Row(children: [
          if (_step > 0)
            GestureDetector(
              onTap: _back,
              child: Container(
                width: iconBox, height: iconBox,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(11)),
                child: Icon(Icons.arrow_back_rounded,
                    color: Colors.white, size: iconSize),
              ),
            ),
          Container(
            width: iconBox, height: iconBox,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(11)),
            child: Icon(sd.icon, color: Colors.white, size: iconSize),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sd.tag, style: GoogleFonts.sora(fontSize: tagFs,
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.6), letterSpacing: 1.5)),
              Text('Langkah ${_step + 1} dari ${_steps.length}',
                style: GoogleFonts.sora(fontSize: stepFs,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.8))),
            ]),
          ),
          GestureDetector(
            onTap: _toggleListen,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: micBox, height: micBox,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: _listening
                    ? Colors.white
                    : Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                boxShadow: _listening
                    ? [BoxShadow(color: Colors.white.withOpacity(0.4),
                        blurRadius: 12)]
                    : null,
              ),
              child: Icon(
                _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                color: _listening ? AppColors.primary : Colors.white,
                size: micIcon,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20)),
            child: Text('${(progress * 100).round()}%',
              style: GoogleFonts.sora(fontSize: pctFs,
                fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ]),
        SizedBox(height: isSmall ? 8 : 12),
        // Progress bar
        Stack(children: [
          Container(height: 5,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(5))),
          AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            widthFactor: progress,
            child: Container(height: 5,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
                boxShadow: [BoxShadow(
                  color: Colors.white.withOpacity(0.5), blurRadius: 5)]))),
        ]),
        // Listening indicator
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _listening
            ? Padding(
                key: const ValueKey('listen'),
                padding: EdgeInsets.only(top: isSmall ? 6 : 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(width: 6, height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Mendengarkan... ucapkan pilihan Anda',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.sora(fontSize: listenFs,
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w500)),
                  ),
                ]),
              )
            : const SizedBox.shrink(key: ValueKey('idle')),
        ),
      ]),
    );
  }

  // ── CARD ────────────────────────────────────────────────────
  Widget _buildCard(_StepData sd, bool isSmall, bool isTall) {
    final hPad    = isSmall ? 16.0 : 22.0;
    final vPadTop = isSmall ? 18.0 : 26.0;
    final iconBox = isSmall ? 38.0 : 46.0;
    final iconSz  = isSmall ? 18.0 : 22.0;
    final qFs     = isSmall ? 13.0 : 16.0;
    final subFs   = isSmall ? 11.0 : 12.0;
    final gap1    = isSmall ? 10.0 : 14.0;
    final gap2    = isSmall ? 14.0 : 22.0;
    final gap3    = isSmall ? 10.0 : 14.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, vPadTop, hPad, isSmall ? 14 : 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Icon badge
          FadeIn(
            key: ValueKey('icon$_step'),
            child: Container(
              width: iconBox, height: iconBox,
              decoration: BoxDecoration(
                gradient: AppColors.mainGrad,
                borderRadius: BorderRadius.circular(14)),
              child: Icon(sd.icon, color: Colors.white, size: iconSz),
            ),
          ),
          SizedBox(height: gap1),
          // Question
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Column(
              key: ValueKey('q$_step'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sd.question, style: GoogleFonts.sora(fontSize: qFs,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark, height: 1.4)),
                const SizedBox(height: 4),
                Text(sd.subtitle, style: GoogleFonts.sora(fontSize: subFs,
                  color: AppColors.textLight, height: 1.5)),
              ],
            ),
          ),
          SizedBox(height: gap2),
          // Options list
          Expanded(
            child: sd.isSeverity
                ? _buildSeverityOptions(sd, isSmall)
                : _buildNormalOptions(sd, isSmall)),
          SizedBox(height: gap3),
          _buildNextBtn(isSmall),
        ]),
      ),
    );
  }

  // ── SEVERITY OPTIONS ────────────────────────────────────────
  Widget _buildSeverityOptions(_StepData sd, bool isSmall) {
    final pad      = isSmall ? 13.0 : 18.0;
    final iconBox  = isSmall ? 42.0 : 50.0;
    final dotSize  = isSmall ? 18.0 : 22.0;
    final labelFs  = isSmall ? 13.0 : 15.0;
    final descFs   = isSmall ? 10.0 : 11.0;
    final radius   = isSmall ? 14.0 : 18.0;
    final gap      = isSmall ? 8.0  : 12.0;

    return Column(
      children: sd.options.asMap().entries.map((e) {
        final opt = e.value;
        final sel = _currentAnswer == opt.label;
        return FadeInUp(
          key: ValueKey('sev${_step}_${e.key}'),
          delay: Duration(milliseconds: 60 * e.key),
          child: GestureDetector(
            onTap: () { _cancelIdleTimer(); _select(opt.label); },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: EdgeInsets.only(bottom: gap),
              padding: EdgeInsets.all(pad),
              decoration: BoxDecoration(
                color: sel ? opt.color.withOpacity(0.1) : AppColors.bgInput,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: sel ? opt.color : AppColors.borderLight,
                  width: sel ? 2 : 1.5),
                boxShadow: sel
                    ? [BoxShadow(color: opt.color.withOpacity(0.18),
                        blurRadius: 14, offset: const Offset(0, 5))]
                    : null),
              child: Row(children: [
                Container(
                  width: iconBox, height: iconBox,
                  decoration: BoxDecoration(
                    color: opt.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Container(
                    width: dotSize, height: dotSize,
                    decoration: BoxDecoration(
                      color: opt.color, shape: BoxShape.circle,
                      boxShadow: [BoxShadow(
                        color: opt.color.withOpacity(0.45),
                        blurRadius: 8, spreadRadius: 2)]),
                  )),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(opt.label, style: GoogleFonts.sora(fontSize: labelFs,
                      fontWeight: FontWeight.w800,
                      color: sel ? opt.color : AppColors.textDark)),
                    const SizedBox(height: 3),
                    Text(opt.desc, style: GoogleFonts.sora(fontSize: descFs,
                      color: AppColors.textLight, height: 1.45),
                      // FIX: overflow handling
                      overflow: TextOverflow.ellipsis, maxLines: 2),
                  ],
                )),
                if (sel)
                  Icon(Icons.check_circle_rounded, color: opt.color,
                      size: isSmall ? 18 : 22),
              ]),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── NORMAL OPTIONS ──────────────────────────────────────────
  Widget _buildNormalOptions(_StepData sd, bool isSmall) {
    final hPad    = isSmall ? 12.0 : 16.0;
    final vPad    = isSmall ? 11.0 : 14.0;
    final iconBox = isSmall ? 34.0 : 40.0;
    final iconSz  = isSmall ? 17.0 : 20.0;
    final labelFs = isSmall ? 12.0 : 13.0;
    final descFs  = isSmall ? 10.0 : 11.0;
    final radius  = isSmall ? 13.0 : 16.0;
    final checkSz = isSmall ? 18.0 : 22.0;
    final checkIs = isSmall ? 11.0 : 13.0;
    final sepH    = isSmall ? 7.0  : 10.0;

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: sd.options.length,
      separatorBuilder: (_, __) => SizedBox(height: sepH),
      itemBuilder: (_, i) {
        final opt = sd.options[i];
        final sel = _currentAnswer == opt.label;
        return FadeInUp(
          key: ValueKey('opt${_step}_$i'),
          delay: Duration(milliseconds: 50 * i),
          child: GestureDetector(
            onTap: () { _cancelIdleTimer(); _select(opt.label); },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
              decoration: BoxDecoration(
                gradient: sel ? AppColors.mainGrad : null,
                color: sel ? null : AppColors.bgInput,
                borderRadius: BorderRadius.circular(radius),
                border: sel ? null : Border.all(
                  color: AppColors.borderLight, width: 1.5),
                boxShadow: sel
                    ? [BoxShadow(color: AppColors.primary.withOpacity(0.22),
                        blurRadius: 14, offset: const Offset(0, 5))]
                    : null),
              child: Row(children: [
                Container(
                  width: iconBox, height: iconBox,
                  decoration: BoxDecoration(
                    color: sel
                        ? Colors.white.withOpacity(0.2)
                        : opt.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12)),
                  child: Icon(opt.icon,
                    color: sel ? Colors.white : opt.color, size: iconSz),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(opt.label, style: GoogleFonts.sora(fontSize: labelFs,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : AppColors.textDark),
                      overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(opt.desc, style: GoogleFonts.sora(fontSize: descFs,
                      color: sel
                          ? Colors.white.withOpacity(0.75)
                          : AppColors.textLight),
                      overflow: TextOverflow.ellipsis, maxLines: 2),
                  ],
                )),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: checkSz, height: checkSz,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sel
                        ? Colors.white.withOpacity(0.25)
                        : Colors.transparent,
                    border: Border.all(
                      color: sel ? Colors.white : AppColors.borderMid,
                      width: 2)),
                  child: sel
                      ? Icon(Icons.check_rounded,
                          color: Colors.white, size: checkIs)
                      : null,
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  // ── NEXT BUTTON ─────────────────────────────────────────────
  Widget _buildNextBtn(bool isSmall) {
    final btnH = isSmall ? 46.0 : 54.0;
    final btnFs = isSmall ? 13.0 : 14.0;
    final arrowSz = isSmall ? 16.0 : 18.0;

    return GestureDetector(
      onTap: _loading ? null : _next,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        width: double.infinity, height: btnH,
        decoration: BoxDecoration(
          gradient: _answered ? AppColors.mainGrad : null,
          color: _answered ? null : AppColors.borderLight,
          borderRadius: BorderRadius.circular(16),
          boxShadow: _answered
              ? [BoxShadow(color: AppColors.primary.withOpacity(0.28),
                  blurRadius: 18, offset: const Offset(0, 7))]
              : null),
        child: Center(child: _loading
          ? SizedBox(width: isSmall ? 18 : 22, height: isSmall ? 18 : 22,
              child: const CircularProgressIndicator(
                strokeWidth: 2.5, color: Colors.white))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                _step < _steps.length - 1 ? 'Lanjut' : 'Selesai',
                style: GoogleFonts.sora(fontSize: btnFs,
                  fontWeight: FontWeight.w700,
                  color: _answered ? Colors.white : AppColors.textLight)),
              if (_answered) ...[
                const SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded,
                    color: Colors.white, size: arrowSz),
              ],
            ])),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// MODEL
// ═══════════════════════════════════════════════════════════════════
class _StepData {
  final IconData icon;
  final String tag, question, subtitle;
  final List<_Opt> options;
  final bool isSeverity;
  const _StepData({required this.icon, required this.tag,
    required this.question, required this.subtitle,
    required this.options, this.isSeverity = false});
}

class _Opt {
  final String label, desc;
  final IconData icon;
  final Color color;
  const _Opt(this.label, this.icon, this.color, this.desc);
}