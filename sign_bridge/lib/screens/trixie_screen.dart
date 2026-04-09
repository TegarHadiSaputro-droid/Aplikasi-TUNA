import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ═══════════════════════════════════════════════════════════════
// TRIXIE AI SCREEN — TUNA App
// File: lib/screens/trixie_screen.dart
// UPDATE:
//   - Mikrofon bebas: pengguna ngomong apa saja, AI yang menjawab
//   - Auto-send setelah 5–10 detik pengguna berhenti bicara
//   - 3 perintah tersembunyi (tidak masuk chat):
//       "hapus semua"  → clear chat history
//       "tutup trixie" → close screen
//       "ulangi"       → resend last user message
// ═══════════════════════════════════════════════════════════════

class _TC {
  static const Color primary      = Color(0xFF1E88FF);
  static const Color primaryDark  = Color(0xFF1565E8);
  static const Color primaryLight = Color(0xFF29B6FF);
  static const Color amber        = Color(0xFFFFB300);
  static const Color bgLight      = Color(0xFFF8FBFF);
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

enum _Sender { user, trixie }

class _Message {
  final String text;
  final _Sender sender;
  final DateTime time;
  final bool isTyping;
  _Message({
    required this.text,
    required this.sender,
    required this.time,
    this.isTyping = false,
  });
}

// ── 3 Perintah tersembunyi (tidak masuk chat) ───────────────────
// "hapus semua"  → clear seluruh riwayat chat
// "tutup trixie" → Navigator.pop (tutup layar)
// "ulangi"       → kirim ulang pesan user terakhir
const List<String> _hiddenCommands = [
  'hapus semua',
  'tutup trixie',
  'ulangi',
];

class TrixieScreen extends StatefulWidget {
  final bool isDark;
  final String userName;
  const TrixieScreen({
    super.key,
    required this.isDark,
    this.userName = 'Pengguna',
  });
  @override
  State<TrixieScreen> createState() => _TrixieScreenState();
}

class _TrixieScreenState extends State<TrixieScreen>
    with TickerProviderStateMixin {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final List<_Message> _messages = [];
  bool _showSuggestions = true;

  // ── Mic state ────────────────────────────────────────────────
  bool _micActive = false;
  bool _micListening = false; // sedang merekam suara user
  String _interimText = ''; // teks sementara selama bicara
  Timer? _silenceTimer; // timer auto-send saat diam
  Timer? _idleTimer; // timer aktivasi mic saat idle
  Timer? _voiceGuideDismissTimer;
  bool _voiceGuideShown = false;
  String _voiceGuideText = '';

  // Durasi diam sebelum auto-send (5–10 detik)
  int get _silenceSeconds => 5 + Random().nextInt(6);
  // Durasi idle sebelum mic otomatis aktif (5–10 detik)
  int get _idleSeconds => 5 + Random().nextInt(6);

  late AnimationController _logoAnim, _orbitAnim, _pulseAnim, _micAnim,
      _micRippleAnim;
  late Animation<double> _logoScale, _logoBob, _micScale, _micRipple;

  final List<Map<String, dynamic>> _suggestions = [
    {
      'icon': Icons.accessibility_new_outlined,
      'text': 'Bagaimana TUNA bisa membantu saya sehari-hari?',
      'color': Color(0xFF1E88FF),
    },
    {
      'icon': Icons.hearing_outlined,
      'text': 'Apakah ada fitur untuk penyandang tunarungu?',
      'color': Color(0xFF00838F),
    },
    {
      'icon': Icons.visibility_outlined,
      'text': 'Bagaimana cara menggunakan fitur baca teks?',
      'color': Color(0xFF7B1FA2),
    },
    {
      'icon': Icons.record_voice_over_outlined,
      'text': 'Apa itu komunikasi AAC dan cara pakainya?',
      'color': Color(0xFFE65100),
    },
    {
      'icon': Icons.emoji_people_outlined,
      'text': 'Tips interaksi sosial untuk penyandang disabilitas',
      'color': Color(0xFF2E7D32),
    },
    {
      'icon': Icons.support_agent_outlined,
      'text': 'Bagaimana cara menghubungi dukungan TUNA?',
      'color': Color(0xFFAD1457),
    },
  ];

  final List<String> _voiceGuides = [
    'Halo! Saya Trixie 👋\nNgomong aja, saya siap mendengarkan!',
    'Trixie siap membantu!\nCeritakan apa yang Anda butuhkan.',
    'Ada yang bisa saya bantu? 😊\nBicara bebas, saya akan menjawab.',
  ];

  @override
  void initState() {
    super.initState();
    _logoAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..forward();
    _orbitAnim = AnimationController(
        vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
    _pulseAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _micAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _micRippleAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat();

    _logoScale =
        CurvedAnimation(parent: _logoAnim, curve: Curves.elasticOut);
    _logoBob = Tween<double>(begin: -4.0, end: 4.0).animate(
        CurvedAnimation(parent: _pulseAnim, curve: Curves.easeInOut));
    _micScale = Tween<double>(begin: 1.0, end: 1.18).animate(
        CurvedAnimation(parent: _micAnim, curve: Curves.easeInOut));
    _micRipple = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _micRippleAnim, curve: Curves.easeOut));

    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
    _inputCtrl.addListener(_onTextChanged);
    _startIdleTimer();
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _idleTimer?.cancel();
    _voiceGuideDismissTimer?.cancel();
    _inputCtrl.removeListener(_onTextChanged);
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    _logoAnim.dispose();
    _orbitAnim.dispose();
    _pulseAnim.dispose();
    _micAnim.dispose();
    _micRippleAnim.dispose();
    super.dispose();
  }

  // ── IDLE TIMER (aktivasi mic otomatis jika belum ada chat) ────
  void _startIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(Duration(seconds: _idleSeconds), () {
      if (!mounted) return;
      if (_messages.isNotEmpty) return;
      _activateMic();
    });
  }

  void _onTextChanged() {
    if (_micListening) _stopListening(autoSend: false);
    _startIdleTimer();
  }

  // ── MIC ACTIVATION ───────────────────────────────────────────
  void _activateMic() {
    if (!mounted) return;
    final guide = _voiceGuides[Random().nextInt(_voiceGuides.length)];
    setState(() {
      _micActive = true;
      _micListening = true;
      _interimText = '';
      _voiceGuideShown = true;
      _voiceGuideText = guide;
    });
    HapticFeedback.mediumImpact();
    // Dalam implementasi nyata: mulai speech-to-text di sini
    // speech.listen(onResult: _onSpeechResult, onPartialResults: _onPartialResult)

    // Dismiss guide otomatis setelah 4 detik
    _voiceGuideDismissTimer?.cancel();
    _voiceGuideDismissTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _voiceGuideShown = false);
    });

    // Mulai silence timer
    _resetSilenceTimer();
  }

  void _deactivateMic() {
    if (!mounted) return;
    _silenceTimer?.cancel();
    _voiceGuideDismissTimer?.cancel();
    setState(() {
      _micActive = false;
      _micListening = false;
      _interimText = '';
      _voiceGuideShown = false;
    });
  }

  // ── SILENCE TIMER (auto-send setelah diam 5–10 detik) ────────
  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    if (!_micListening) return;
    _silenceTimer = Timer(Duration(seconds: _silenceSeconds), () {
      if (!mounted) return;
      _stopListening(autoSend: true);
    });
  }

  /// Dipanggil setiap kali ada kata baru dari speech recognition
  void _onPartialResult(String partial) {
    if (!mounted) return;
    setState(() => _interimText = partial);
    _resetSilenceTimer(); // reset timer setiap ada suara baru
  }

  /// Dipanggil setelah speech recognition selesai (final result)
  void _onFinalResult(String text) {
    if (!mounted) return;
    _stopListening(autoSend: true, overrideText: text);
  }

  void _stopListening({required bool autoSend, String? overrideText}) {
    if (!_micListening) return;
    final textToSend = overrideText ?? _interimText;
    _silenceTimer?.cancel();
    setState(() {
      _micListening = false;
      _interimText = '';
    });
    if (autoSend && textToSend.trim().isNotEmpty) {
      _processSpeechText(textToSend.trim());
    }
  }

  /// Proses teks dari mic — cek perintah tersembunyi dulu,
  /// kalau bukan perintah tersembunyi baru masuk chat
  void _processSpeechText(String text) {
    final lower = text.toLowerCase().trim();

    // ── Cek 3 perintah tersembunyi ──────────────────────────
    if (lower.contains('hapus semua')) {
      // Hapus seluruh riwayat chat, tidak kirim ke chat
      setState(() {
        _messages.clear();
        _showSuggestions = true;
      });
      HapticFeedback.mediumImpact();
      _deactivateMic();
      _startIdleTimer();
      return;
    }
    if (lower.contains('tutup trixie')) {
      // Tutup layar Trixie, tidak kirim ke chat
      _deactivateMic();
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (lower.contains('ulangi')) {
      // Kirim ulang pesan user terakhir, tidak masuk sebagai pesan baru
      final lastUserMsg = _messages.lastWhere(
        (m) => m.sender == _Sender.user && !m.isTyping,
        orElse: () => _Message(
          text: '', sender: _Sender.user, time: DateTime.now()),
      );
      _deactivateMic();
      if (lastUserMsg.text.isNotEmpty) {
        _sendMessage(lastUserMsg.text, fromMic: true);
      }
      return;
    }

    // ── Bukan perintah tersembunyi → kirim ke chat ──────────
    _deactivateMic();
    _sendMessage(text, fromMic: true);
  }

  void _onMicTap() {
    HapticFeedback.lightImpact();
    if (_micActive) {
      if (_micListening) {
        // Berhenti dan langsung kirim apa yang sudah didengar
        _stopListening(autoSend: true);
      } else {
        _deactivateMic();
        _startIdleTimer();
      }
    } else {
      _idleTimer?.cancel();
      _activateMic();
    }
  }

  // ── SCROLL & SEND ────────────────────────────────────────────
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage(String text, {bool fromMic = false}) {
    if (text.trim().isEmpty) return;
    if (!fromMic) _inputCtrl.clear();
    _deactivateMic();
    _idleTimer?.cancel();

    setState(() {
      _showSuggestions = false;
      _messages.add(_Message(
          text: text.trim(), sender: _Sender.user, time: DateTime.now()));
      _messages.add(_Message(
          text: '', sender: _Sender.trixie, time: DateTime.now(),
          isTyping: true));
    });
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() {
        _messages.removeLast();
        _messages.add(_Message(
          text:
              'Halo! Saya Trixie, asisten AI TUNA 🌟\n\nFitur AI sedang dalam pengembangan dan akan segera hadir. Terima kasih telah menggunakan TUNA! 💙',
          sender: _Sender.trixie,
          time: DateTime.now(),
        ));
      });
      _scrollToBottom();
    });
  }

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  bool get d => widget.isDark;
  Color get bg => d ? _TC.bgDark : _TC.bgLight;
  Color get card => d ? _TC.cardDark : Colors.white;
  Color get brd => d ? _TC.borderDark : _TC.borderLight;
  Color get txt => d ? _TC.txtDark : _TC.txtLight;
  Color get sub => d ? _TC.subDark : _TC.subLight;

  @override
  Widget build(BuildContext context) {
    final tp = MediaQuery.of(context).padding.top;
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: bg,
      resizeToAvoidBottomInset: true,
      body: Column(children: [
        _header(context, tp),
        Expanded(
            child: _messages.isEmpty ? _emptyState(w) : _msgList(w)),
        if (_voiceGuideShown) _voiceGuideBanner(),
        if (_micListening && _interimText.isNotEmpty) _interimBanner(),
        _inputArea(context, w),
      ]),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────
  Widget _header(BuildContext context, double tp) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, tp + 10, 16, 14),
      decoration: BoxDecoration(
        gradient: d ? null : _TC.hdrGrad,
        color: d ? _TC.primaryDark : null,
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 16),
          ),
        ),
        const SizedBox(width: 12),
        AnimatedBuilder(
          animation: _logoBob,
          builder: (_, __) => Transform.translate(
            offset: Offset(0, _logoBob.value * 0.3),
            child: _avatar(size: 40),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(children: [
                const Text('Trixie',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3)),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(6)),
                  child: const Text('AI Beta',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5)),
                ),
              ]),
              Row(children: [
                Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFF69F0AE))),
                const SizedBox(width: 5),
                const Text('Asisten AI Aksesibilitas TUNA',
                    style: TextStyle(
                        color: Color(0xCCFFFFFF), fontSize: 11)),
              ]),
            ])),
        // Info hidden commands button
        GestureDetector(
          onTap: _showHiddenCommandsInfo,
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: const Icon(Icons.info_outline_rounded,
                color: Colors.white, size: 18),
          ),
        ),
      ]),
    );
  }

  void _showHiddenCommandsInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 40, height: 40,
              decoration: BoxDecoration(gradient: _TC.blueGrad, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20)),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Perintah Suara Trixie', style: TextStyle(color: txt, fontSize: 16, fontWeight: FontWeight.w800)),
              Text('Ngomong bebas, atau gunakan perintah khusus', style: TextStyle(color: sub, fontSize: 12)),
            ]),
          ]),
          const SizedBox(height: 20),
          Text('CARA BICARA', style: TextStyle(color: sub, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          _infoRow(Icons.mic_none_rounded, 'Ngomong apa saja', 'Trixie akan menjawab percakapan Anda secara bebas tanpa perlu perintah tertentu.', _TC.primary),
          const SizedBox(height: 8),
          _infoRow(Icons.timer_outlined, 'Auto-kirim otomatis', 'Setelah 5–10 detik berhenti bicara, pesan dikirim otomatis.', const Color(0xFF00838F)),
          const SizedBox(height: 16),
          Text('PERINTAH KHUSUS (tidak masuk chat)', style: TextStyle(color: sub, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          _infoRow(Icons.delete_outline_rounded, '"Hapus semua"', 'Menghapus seluruh riwayat percakapan.', const Color(0xFFE53935)),
          const SizedBox(height: 8),
          _infoRow(Icons.close_rounded, '"Tutup Trixie"', 'Menutup layar Trixie dan kembali ke beranda.', const Color(0xFFE65100)),
          const SizedBox(height: 8),
          _infoRow(Icons.replay_rounded, '"Ulangi"', 'Mengirim ulang pesan terakhir yang Anda kirim.', const Color(0xFF7B1FA2)),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(gradient: _TC.blueGrad, borderRadius: BorderRadius.circular(14)),
              child: const Center(child: Text('Mengerti!', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)))),
          ),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String desc, Color color) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 36, height: 36,
        decoration: BoxDecoration(color: Color.fromRGBO(color.red, color.green, color.blue, 0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 18)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(color: txt, fontSize: 13, fontWeight: FontWeight.w700)),
        Text(desc, style: TextStyle(color: sub, fontSize: 12, height: 1.4)),
      ])),
    ]);
  }

  // ── AVATAR ──────────────────────────────────────────────────
  Widget _avatar({double size = 52}) {
    return Stack(alignment: Alignment.center, children: [
      AnimatedBuilder(
        animation: _orbitAnim,
        builder: (_, __) => Transform.rotate(
          angle: _orbitAnim.value * 2 * pi,
          child: Container(
            width: size + 14, height: size + 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x401E88FF), width: 1.5),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: 6, height: 6,
                margin: const EdgeInsets.only(top: 2),
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Color(0xFF29B6FF)),
              ),
            ),
          ),
        ),
      ),
      Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
              colors: [Color(0xFF42A5F5), Color(0xFF1565E8)]),
          boxShadow: [BoxShadow(
              color: const Color(0xFF1E88FF).withAlpha(100),
              blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: ClipOval(
          child: Image.asset('project/assets/tuna.png', fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 24)),
        ),
      ),
    ]);
  }

  // ── VOICE GUIDE BANNER (saat mic aktif pertama kali) ────────
  Widget _voiceGuideBanner() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565E8), Color(0xFF29B6FF)],
          begin: Alignment.centerLeft, end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: _TC.primary.withAlpha(80),
            blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        AnimatedBuilder(
          animation: _micScale,
          builder: (_, __) => Transform.scale(
            scale: _micScale.value,
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(40),
                border: Border.all(color: Colors.white.withAlpha(100), width: 1.5),
              ),
              child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(_voiceGuideText,
            style: const TextStyle(
                color: Colors.white, fontSize: 13,
                fontWeight: FontWeight.w600, height: 1.45))),
        GestureDetector(
          onTap: () => setState(() => _voiceGuideShown = false),
          child: Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(30)),
            child: const Icon(Icons.close_rounded, color: Colors.white, size: 15),
          ),
        ),
      ]),
    );
  }

  // ── INTERIM TEXT BANNER (teks sementara saat bicara) ────────
  Widget _interimBanner() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: d ? _TC.cardDark : Colors.white,
        border: Border.all(color: _TC.primary.withAlpha(80), width: 1.5),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(
            color: _TC.primary.withAlpha(30),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(children: [
        // Ripple mic indicator
        AnimatedBuilder(
          animation: _micRipple,
          builder: (_, __) => SizedBox(
            width: 32, height: 32,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                width: 32 * _micRipple.value,
                height: 32 * _micRipple.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _TC.primary.withAlpha((80 * (1 - _micRipple.value)).round()),
                ),
              ),
              Container(
                width: 24, height: 24,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: _TC.primary),
                child: const Icon(Icons.mic_rounded, color: Colors.white, size: 14),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(
          _interimText,
          style: TextStyle(
              color: txt, fontSize: 13, fontWeight: FontWeight.w500,
              fontStyle: FontStyle.italic),
          maxLines: 2, overflow: TextOverflow.ellipsis,
        )),
        // Tombol kirim manual
        GestureDetector(
          onTap: () => _stopListening(autoSend: true),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                gradient: _TC.blueGrad,
                borderRadius: BorderRadius.circular(10)),
            child: const Text('Kirim',
                style: TextStyle(
                    color: Colors.white, fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }

  // ── EMPTY STATE ──────────────────────────────────────────────
  Widget _emptyState(double w) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          const SizedBox(height: 32),
          ScaleTransition(
            scale: _logoScale,
            child: AnimatedBuilder(
              animation: _logoBob,
              builder: (_, __) => Transform.translate(
                  offset: Offset(0, _logoBob.value),
                  child: _largeLogo()),
            ),
          ),
          const SizedBox(height: 24),
          Text('Halo! Saya Trixie ✨',
              style: TextStyle(
                  color: txt, fontSize: 24,
                  fontWeight: FontWeight.w900, letterSpacing: -0.5),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('Ngomong aja langsung, saya selalu siap\nmendengarkan dan membantu Anda!',
              style: TextStyle(color: sub, fontSize: 14, height: 1.5),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          // Mic hint
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1565E8), Color(0xFF29B6FF)],
                begin: Alignment.centerLeft, end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(
                  color: _TC.primary.withAlpha(60),
                  blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Row(children: [
              AnimatedBuilder(
                animation: _micRipple,
                builder: (_, __) => SizedBox(
                  width: 36, height: 36,
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 36 * _micRipple.value,
                      height: 36 * _micRipple.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withAlpha(
                            (60 * (1 - _micRipple.value)).round()),
                      ),
                    ),
                    Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(40),
                          border: Border.all(
                              color: Colors.white.withAlpha(120), width: 1.5)),
                      child: const Icon(Icons.mic_rounded,
                          color: Colors.white, size: 15),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bicara Bebas',
                        style: TextStyle(
                            color: Colors.white, fontSize: 14,
                            fontWeight: FontWeight.w800)),
                    Text('Ketuk mikrofon atau bicara langsung.\nAuto-kirim 5–10 detik setelah diam.',
                        style: TextStyle(
                            color: Color(0xCCFFFFFF),
                            fontSize: 11, height: 1.4)),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: const Color(0x141E88FF),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lightbulb_outline_rounded,
                    color: _TC.primary, size: 13),
                const SizedBox(width: 5),
                Text('ATAU COBA TANYA INI',
                    style: TextStyle(
                      color: d ? _TC.primaryLight : _TC.primaryDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    )),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          ..._suggestions.map((s) => _suggestionTile(s)),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _largeLogo() {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, __) => Stack(alignment: Alignment.center, children: [
        Container(
          width: 150, height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle, color: const Color(0x081E88FF),
            border: Border.all(
                color: Color.fromRGBO(
                    30, 136, 255, 0.15 + 0.1 * _pulseAnim.value),
                width: 1.5),
          ),
        ),
        Container(
          width: 120, height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle, color: const Color(0x101E88FF),
            border: Border.all(
                color: Color.fromRGBO(
                    30, 136, 255, 0.2 + 0.15 * _pulseAnim.value),
                width: 1.5),
          ),
        ),
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
                center: Alignment(-0.3, -0.3),
                colors: [Color(0xFF5AB4FF), Color(0xFF1565E8)]),
            boxShadow: [BoxShadow(
                color: Color.fromRGBO(
                    30, 136, 255, 0.35 + 0.15 * _pulseAnim.value),
                blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: ClipOval(
            child: Image.asset('project/assets/tuna.png', fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.auto_awesome, color: Colors.white, size: 40)),
          ),
        ),
        AnimatedBuilder(
          animation: _orbitAnim,
          builder: (_, __) {
            final angle = _orbitAnim.value * 2 * pi;
            return Transform.translate(
              offset: Offset(55 * cos(angle), 55 * sin(angle)),
              child: Container(
                width: 12, height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle, color: _TC.primaryLight,
                  boxShadow: [BoxShadow(
                      color: _TC.primaryLight.withAlpha(150), blurRadius: 8)],
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _orbitAnim,
          builder: (_, __) {
            final angle = (_orbitAnim.value + 0.5) * 2 * pi;
            return Transform.translate(
              offset: Offset(55 * cos(angle), 55 * sin(angle)),
              child: Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle, color: _TC.amber,
                  boxShadow: [BoxShadow(
                      color: _TC.amber.withAlpha(120), blurRadius: 6)],
                ),
              ),
            );
          },
        ),
      ]),
    );
  }

  Widget _suggestionTile(Map<String, dynamic> s) {
    final color = s['color'] as Color;
    return GestureDetector(
      onTap: () {
        _idleTimer?.cancel();
        _sendMessage(s['text'] as String);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: d ? _TC.cardDark : Colors.white,
          border: Border.all(
              color: d ? _TC.borderDark : _TC.borderLight, width: 1.5),
          borderRadius: BorderRadius.circular(14),
          boxShadow: d
              ? []
              : [BoxShadow(
                  color: const Color(0x0A1E88FF),
                  blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Color.fromRGBO(
                  color.red, color.green, color.blue, 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(s['icon'] as IconData, color: color, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(s['text'] as String,
              style: TextStyle(
                  color: txt, fontSize: 13, fontWeight: FontWeight.w600))),
          Icon(Icons.arrow_forward_ios_rounded, color: sub, size: 12),
        ]),
      ),
    );
  }

  // ── MESSAGE LIST ─────────────────────────────────────────────
  Widget _msgList(double w) {
    return ListView.builder(
      controller: _scrollCtrl,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: _messages.length,
      itemBuilder: (ctx, i) {
        final msg = _messages[i];
        if (msg.isTyping) return _typingIndicator();
        return _bubble(msg, msg.sender == _Sender.user, w);
      },
    );
  }

  Widget _bubble(_Message msg, bool isUser, double w) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Transform.translate(
        offset: Offset(isUser ? 30 * (1 - v) : -30 * (1 - v), 0),
        child: Opacity(opacity: v, child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: isUser
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isUser) ...[
              Container(
                width: 30, height: 30,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                      colors: [Color(0xFF42A5F5), Color(0xFF1565E8)]),
                ),
                child: ClipOval(
                  child: Image.asset('project/assets/tuna.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.auto_awesome, color: Colors.white, size: 14)),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
                child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.only(bottom: 4, left: 2, right: 2),
                  child: Text(isUser ? 'Anda' : 'Trixie AI',
                      style: TextStyle(
                          color: sub,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3)),
                ),
                Container(
                  constraints: BoxConstraints(maxWidth: w * 0.72),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    gradient: isUser ? _TC.blueGrad : null,
                    color: isUser
                        ? null
                        : (d ? _TC.cardDark : Colors.white),
                    border: isUser
                        ? null
                        : Border.all(color: brd, width: 1.5),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: isUser
                        ? [BoxShadow(
                            color: _TC.primary.withAlpha(60),
                            blurRadius: 12, offset: const Offset(0, 4))]
                        : (d
                            ? []
                            : [BoxShadow(
                                color: const Color(0x0A000000),
                                blurRadius: 6,
                                offset: const Offset(0, 2))]),
                  ),
                  child: Text(msg.text,
                      style: TextStyle(
                          color: isUser ? Colors.white : txt,
                          fontSize: 14, height: 1.5,
                          fontWeight: FontWeight.w500)),
                ),
                Padding(
                  padding:
                      const EdgeInsets.only(top: 4, left: 2, right: 2),
                  child: Text(_fmt(msg.time),
                      style: TextStyle(color: sub, fontSize: 10)),
                ),
              ],
            )),
            if (isUser) ...[
              const SizedBox(width: 8),
              Container(
                width: 30, height: 30,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [Color(0xFF90CAF9), Color(0xFF1565E8)]),
                ),
                child: const Icon(Icons.person_rounded,
                    color: Colors.white, size: 16),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _typingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Container(
          width: 30, height: 30,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
                colors: [Color(0xFF42A5F5), Color(0xFF1565E8)]),
          ),
          child: ClipOval(
            child: Image.asset('project/assets/tuna.png', fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.auto_awesome, color: Colors.white, size: 14)),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: d ? _TC.cardDark : Colors.white,
            border: Border.all(color: brd, width: 1.5),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(18),
            ),
          ),
          child: _TypingDots(),
        ),
      ]),
    );
  }

  // ── INPUT AREA ───────────────────────────────────────────────
  Widget _inputArea(BuildContext context, double w) {
    return Container(
      decoration: BoxDecoration(
        color: d ? _TC.cardDark : Colors.white,
        border: Border(top: BorderSide(color: brd, width: 1)),
        boxShadow: [BoxShadow(
            color: d
                ? const Color(0x40000000)
                : const Color(0x0A000000),
            blurRadius: 12, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Info bar
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0x141E88FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x201E88FF)),
              ),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                const Icon(Icons.construction_rounded,
                    color: _TC.primary, size: 12),
                const SizedBox(width: 6),
                Text('AI Trixie sedang dikembangkan · Segera hadir!',
                    style: TextStyle(
                      color: d ? _TC.primaryLight : _TC.primaryDark,
                      fontSize: 11, fontWeight: FontWeight.w600,
                    )),
              ]),
            ),
            // Input row
            Row(children: [
              // Mic button
              GestureDetector(
                onTap: _onMicTap,
                child: AnimatedBuilder(
                  animation: _micScale,
                  builder: (_, __) => Transform.scale(
                    scale: _micActive ? _micScale.value : 1.0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _micActive
                            ? const LinearGradient(
                                colors: [Color(0xFF1E88FF), Color(0xFF1565E8)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: _micActive
                            ? null
                            : (d ? _TC.borderDark : _TC.borderLight),
                        boxShadow: _micActive
                            ? [BoxShadow(
                                color: _TC.primary.withAlpha(100),
                                blurRadius: 14,
                                offset: const Offset(0, 4))]
                            : [],
                      ),
                      child: Stack(alignment: Alignment.center, children: [
                        if (_micListening)
                          AnimatedBuilder(
                            animation: _micRipple,
                            builder: (_, __) => Container(
                              width: 48 * _micRipple.value,
                              height: 48 * _micRipple.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _TC.primary.withAlpha(
                                    (60 * (1 - _micRipple.value)).round()),
                              ),
                            ),
                          ),
                        Icon(
                          _micListening
                              ? Icons.mic_rounded
                              : (_micActive
                                  ? Icons.mic_rounded
                                  : Icons.mic_none_rounded),
                          color: _micActive ? Colors.white : sub,
                          size: 22,
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Text input
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 120),
                  decoration: BoxDecoration(
                    color: d ? _TC.bgDark : const Color(0xFFF0F6FF),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _focusNode.hasFocus ? _TC.primary : brd,
                      width: _focusNode.hasFocus ? 2 : 1.5,
                    ),
                  ),
                  child: TextField(
                    controller: _inputCtrl,
                    focusNode: _focusNode,
                    maxLines: null,
                    style: TextStyle(
                        color: txt, fontSize: 14,
                        fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: 'Ketik atau bicara langsung...',
                      hintStyle:
                          TextStyle(color: sub, fontSize: 13),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      prefixIcon: Padding(
                        padding:
                            const EdgeInsets.only(left: 12, right: 4),
                        child: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: _focusNode.hasFocus
                                ? _TC.primary
                                : sub,
                            size: 18),
                      ),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 44),
                    ),
                    onTap: () {
                      _idleTimer?.cancel();
                    },
                    onSubmitted: (t) => _sendMessage(t),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Send button
              ValueListenableBuilder(
                valueListenable: _inputCtrl,
                builder: (_, __, ___) {
                  final hasText = _inputCtrl.text.trim().isNotEmpty;
                  return GestureDetector(
                    onTap: () => _sendMessage(_inputCtrl.text),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        gradient: hasText ? _TC.blueGrad : null,
                        color: hasText
                            ? null
                            : (d ? _TC.borderDark : _TC.borderLight),
                        shape: BoxShape.circle,
                        boxShadow: hasText
                            ? [BoxShadow(
                                color: _TC.primary.withAlpha(80),
                                blurRadius: 12,
                                offset: const Offset(0, 4))]
                            : [],
                      ),
                      child: Icon(Icons.send_rounded,
                          color: hasText ? Colors.white : sub, size: 20),
                    ),
                  );
                },
              ),
            ]),
            // Silence countdown indicator saat mic aktif
            if (_micListening)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  Container(
                    width: 6, height: 6,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: _TC.primary),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _interimText.isEmpty
                        ? 'Mendengarkan... bicara sekarang'
                        : 'Otomatis kirim saat Anda berhenti bicara',
                    style: TextStyle(
                        color: _TC.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

// ─── TYPING DOTS ──────────────────────────────────────────────────
class _TypingDots extends StatefulWidget {
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (i) {
      final c = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 500));
      Future.delayed(Duration(milliseconds: i * 160), () {
        if (mounted) c.repeat(reverse: true);
      });
      return c;
    });
    _anims = _controllers
        .map((c) => Tween<double>(begin: 0.0, end: -7.0).animate(
            CurvedAnimation(parent: c, curve: Curves.easeInOut)))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
          3,
          (i) => AnimatedBuilder(
                animation: _anims[i],
                builder: (_, __) => Transform.translate(
                  offset: Offset(0, _anims[i].value),
                  child: Container(
                    width: 8, height: 8,
                    margin:
                        EdgeInsets.only(right: i < 2 ? 5 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1E88FF)
                          .withAlpha(160 + (i * 30)),
                    ),
                  ),
                ),
              )),
    );
  }
}