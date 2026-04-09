import 'dart:async';
import 'package:flutter/material.dart';
import 'personalization_screen.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constant/app_colors.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'login_screen.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {

  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _nameFocus  = FocusNode();
  final _emailFocus = FocusNode();
  final _passFocus  = FocusNode();

  final FlutterTts   _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  bool _sttReady    = false;
  bool _isVoiceMode = false;
  bool _isListening = false;
  int  _voiceStep   = 0;
  String _preview   = '';
  late AnimationController _pulseCtrl;

  static const int _idleSeconds = 7;
  Timer? _idleTimer;
  bool _autoVoiceTriggered = false;

  static const Duration _micOpenDelay = Duration(milliseconds: 600);

  bool _obscurePass = true;
  int  _pwStrength  = 0;

  final _voicePrompts = const [
    'Sebutkan nama lengkap Anda.',
    'Sebutkan alamat email Anda.',
    'Buat kata sandi, minimal enam karakter.',
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _tts.setLanguage('id-ID');
    _tts.setSpeechRate(0.48);
    _setupStt();
    _passCtrl.addListener(() => _updatePwStrength(_passCtrl.text));
    _resetIdleTimer();
    _nameFocus.addListener(_onUserInteraction);
    _emailFocus.addListener(_onUserInteraction);
    _passFocus.addListener(_onUserInteraction);
    _nameCtrl.addListener(_onUserInteraction);
    _emailCtrl.addListener(_onUserInteraction);
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    if (_autoVoiceTriggered || _isVoiceMode) return;
    _idleTimer = Timer(const Duration(seconds: _idleSeconds), () {
      if (!mounted || _isVoiceMode || _autoVoiceTriggered) return;
      _autoVoiceTriggered = true;
      _activateVoice();
    });
  }

  void _onUserInteraction() {
    _idleTimer?.cancel();
    _autoVoiceTriggered = true;
  }

  Future<void> _setupStt() async {
    _sttReady = await _stt.initialize(
      onStatus: (s) {
        if (!mounted) return;
        if (s == 'done' || s == 'notListening')
          setState(() => _isListening = false);
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _isListening = false);
      },
    );
    if (mounted) setState(() {});
  }

  Future<void> _activateVoice() async {
    if (!_sttReady) { _snack('Mikrofon tidak tersedia.'); return; }
    setState(() { _isVoiceMode = true; _voiceStep = 0; _preview = ''; });
    await _speakAndWait('Mode suara aktif. ${_voicePrompts[0]}');
    if (mounted) _listenStep();
  }

  Future<void> _speakAndWait(String text) async {
    if (_stt.isListening) await _stt.stop();
    final completer = Completer<void>();
    _tts.setCompletionHandler(() {
      if (!completer.isCompleted) completer.complete();
    });
    final fallback = Timer(const Duration(seconds: 10), () {
      if (!completer.isCompleted) completer.complete();
    });
    await _tts.speak(text);
    await completer.future;
    fallback.cancel();
    await Future.delayed(_micOpenDelay);
  }

  Future<void> _listenStep() async {
    if (!_sttReady || !mounted) return;
    setState(() { _isListening = true; _preview = ''; });
    await _tts.stop();
    await Future.delayed(_micOpenDelay);
    if (!mounted) return;
    await _stt.listen(
      localeId: 'id_ID',
      listenFor: const Duration(seconds: 15),
      pauseFor:  const Duration(seconds: 3),
      partialResults: true,
      cancelOnError: true,
      onResult: (r) {
        if (!mounted) return;
        setState(() => _preview = r.recognizedWords.trim());
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty)
          _onResult(r.recognizedWords.trim());
      },
    );
  }

  void _onResult(String words) async {
    setState(() { _isListening = false; _preview = ''; });
    await _stt.stop();
    switch (_voiceStep) {
      case 0:
        _nameCtrl.text = words;
        setState(() => _voiceStep = 1);
        await _speakAndWait('Nama diterima. ${_voicePrompts[1]}');
        if (mounted) _listenStep();
        break;
      case 1:
        final email = words.toLowerCase()
            .replaceAll(' at ', '@').replaceAll(' et ', '@')
            .replaceAll(' titik ', '.').replaceAll(' dot ', '.')
            .replaceAll(' ', '');
        _emailCtrl.text = email;
        setState(() => _voiceStep = 2);
        await _speakAndWait('Email diterima. ${_voicePrompts[2]}');
        if (mounted) _listenStep();
        break;
      case 2:
        final pass = words.replaceAll(' ', '');
        _passCtrl.text = pass;
        _updatePwStrength(pass);
        await _speakAndWait('Mendaftarkan akun.');
        if (mounted) _submit();
        break;
    }
  }

  void _deactivateVoice() {
    _tts.stop(); _stt.stop();
    setState(() { _isVoiceMode = false; _isListening = false; _preview = ''; });
  }

  void _updatePwStrength(String v) {
    int s = 0;
    if (v.length >= 6)  s++;
    if (v.length >= 10) s++;
    if (RegExp(r'[A-Z]').hasMatch(v)) s++;
    if (RegExp(r'[0-9]').hasMatch(v)) s++;
    setState(() => _pwStrength = s.clamp(0, 4));
  }

  Color _sColor(int i) {
    if (_pwStrength == 0) return AppColors.borderLight;
    if (_pwStrength == 1)
      return i <= _pwStrength ? const Color(0xFFFF6B6B) : AppColors.borderLight;
    if (_pwStrength == 2)
      return i <= _pwStrength ? const Color(0xFFFFB347) : AppColors.borderLight;
    return i <= _pwStrength ? const Color(0xFF4CAF50) : AppColors.borderLight;
  }

  String get _sLabel =>
      ['', 'Lemah', 'Sedang', 'Kuat', 'Sangat Kuat'][_pwStrength];

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    if (name.isEmpty)  { _snack('Nama lengkap wajib diisi'); return; }
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      _snack('Format email tidak valid'); return;
    }
    if (pass.length < 6) { _snack('Kata sandi minimal 6 karakter'); return; }
    final auth = context.read<AuthProvider>();
    final ok   = await auth.register(name, email, pass);
    if (!mounted) return;
    if (ok) {
      if (_isVoiceMode) await _speakAndWait('Registrasi berhasil!');
      Navigator.pushReplacement(context, PageRouteBuilder(
        pageBuilder: (_, a, __) => const PersonalizationScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ));
    } else {
      final msg = auth.errorMessage ?? 'Registrasi gagal, coba lagi';
      _snack(msg);
      if (_isVoiceMode) await _speakAndWait(msg);
    }
  }

  void _snack(String msg, {bool isError = true}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg, style: GoogleFonts.sora(
          fontSize: 13, fontWeight: FontWeight.w500)),
        backgroundColor: isError ? const Color(0xFFE53935) : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));

  @override
  void dispose() {
    _idleTimer?.cancel();
    _pulseCtrl.dispose();
    _tts.stop(); _stt.stop();
    _nameFocus.removeListener(_onUserInteraction);
    _emailFocus.removeListener(_onUserInteraction);
    _passFocus.removeListener(_onUserInteraction);
    _nameCtrl.removeListener(_onUserInteraction);
    _emailCtrl.removeListener(_onUserInteraction);
    for (final c in [_nameCtrl, _emailCtrl, _passCtrl]) c.dispose();
    for (final f in [_nameFocus, _emailFocus, _passFocus]) f.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD — Responsive
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    resizeToAvoidBottomInset: true,
    body: GestureDetector(
      onTapDown: (_) { if (!_autoVoiceTriggered) _resetIdleTimer(); },
      child: Stack(children: [
        _buildMain(),
        if (_isVoiceMode) _buildVoiceOverlay(),
      ]),
    ),
  );

  Widget _buildMain() {
    final mq      = MediaQuery.of(context);
    final sh      = mq.size.height;
    final isSmall = sh < 650;

    // Ukuran header
    final headerPadTop    = mq.padding.top + (isSmall ? 20.0 : 28.0);
    final headerPadBottom = isSmall ? 22.0 : 32.0;
    final headerHPad      = isSmall ? 20.0 : 26.0;
    final titleFs         = isSmall ? 22.0 : 28.0;
    final subFs           = isSmall ? 12.0 : 13.0;
    final labelFs         = isSmall ? 10.0 : 11.0;

    // Ukuran form
    final fieldVPad = isSmall ? 13.0 : 16.0;
    final secGap    = isSmall ? 14.0 : 20.0;
    final btnH      = isSmall ? 48.0 : 56.0;
    final btnFs     = isSmall ? 14.0 : 16.0;
    final voiceBtnV = isSmall ? 10.0 : 12.0;
    final formHPad  = isSmall ? 18.0 : 24.0;
    final formBotPad= isSmall ? 20.0 : 32.0;

    InputDecoration dec(String hint) => InputDecoration(
      hintText:  hint,
      hintStyle: GoogleFonts.sora(fontSize: 13, color: AppColors.textLight),
      filled: true, fillColor: AppColors.bgInput,
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: fieldVPad),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2)),
    );

    return Column(children: [
      // ── Header gradient ──────────────────────────────────
      Container(
        padding: EdgeInsets.fromLTRB(
          headerHPad, headerPadTop, headerHPad, headerPadBottom),
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.heroGrad,
          borderRadius: BorderRadius.only(
            bottomLeft:  Radius.circular(40),
            bottomRight: Radius.circular(40))),
        child: Stack(children: [
          Positioned(top: -40, right: -50, child: Container(
            width: 160, height: 160,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.07)))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SELAMAT DATANG', style: GoogleFonts.sora(fontSize: labelFs,
              fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(0.75), letterSpacing: 1.4)),
            SizedBox(height: isSmall ? 5 : 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('Buat akun baru', style: GoogleFonts.sora(
                fontSize: titleFs, fontWeight: FontWeight.w900,
                color: Colors.white, height: 1.15))),
            SizedBox(height: isSmall ? 5 : 8),
            Text('Isi data untuk mulai menggunakan TUNA',
              style: GoogleFonts.sora(fontSize: subFs,
                color: Colors.white.withOpacity(0.8))),
          ]),
        ]),
      ),

      // ── Form ─────────────────────────────────────────────
      Expanded(child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(formHPad, isSmall ? 18 : 28, formHPad, formBotPad),
        child: FadeInUp(
          delay: const Duration(milliseconds: 100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            _label('NAMA LENGKAP', labelFs),
            SizedBox(height: isSmall ? 6 : 8),
            TextField(
              controller: _nameCtrl, focusNode: _nameFocus,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              onTap: _onUserInteraction, onChanged: (_) => _onUserInteraction(),
              onSubmitted: (_) => FocusScope.of(context).requestFocus(_emailFocus),
              style: GoogleFonts.sora(fontSize: 14, fontWeight: FontWeight.w500,
                color: AppColors.textDark),
              decoration: dec('Masukkan nama lengkap')),

            SizedBox(height: secGap),
            _label('ALAMAT EMAIL', labelFs),
            SizedBox(height: isSmall ? 6 : 8),
            TextField(
              controller: _emailCtrl, focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onTap: _onUserInteraction, onChanged: (_) => _onUserInteraction(),
              onSubmitted: (_) => FocusScope.of(context).requestFocus(_passFocus),
              style: GoogleFonts.sora(fontSize: 14, fontWeight: FontWeight.w500,
                color: AppColors.textDark),
              decoration: dec('nama@email.com')),

            SizedBox(height: secGap),
            _label('KATA SANDI', labelFs),
            SizedBox(height: isSmall ? 6 : 8),
            TextField(
              controller: _passCtrl, focusNode: _passFocus,
              obscureText: _obscurePass,
              textInputAction: TextInputAction.done,
              onTap: _onUserInteraction, onChanged: (_) => _onUserInteraction(),
              onSubmitted: (_) => _submit(),
              style: GoogleFonts.sora(fontSize: 14, fontWeight: FontWeight.w500,
                color: AppColors.textDark),
              decoration: dec('Minimal 6 karakter').copyWith(
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePass ? Icons.visibility_off_outlined
                                 : Icons.visibility_outlined,
                    color: AppColors.textLight, size: 20),
                  onPressed: () =>
                      setState(() => _obscurePass = !_obscurePass)))),

            SizedBox(height: isSmall ? 6 : 10),

            // Strength bar
            Row(children: [
              ...List.generate(4, (i) => Expanded(child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 3, margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                decoration: BoxDecoration(color: _sColor(i + 1),
                  borderRadius: BorderRadius.circular(4))))),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(_sLabel, key: ValueKey(_sLabel),
                  style: GoogleFonts.sora(fontSize: 10,
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w500))),
            ]),

            SizedBox(height: isSmall ? 18 : 28),

            // ── Tombol Buat Akun ─────────────────────────
            Consumer<AuthProvider>(
              builder: (_, auth, __) => GestureDetector(
                onTap: auth.isLoading ? null : _submit,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: double.infinity, height: btnH,
                  decoration: BoxDecoration(
                    gradient:   auth.isLoading ? null : AppColors.mainGrad,
                    color:      auth.isLoading ? AppColors.borderLight : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow:  auth.isLoading ? null : [BoxShadow(
                      color: AppColors.primary.withOpacity(0.32),
                      blurRadius: 20, offset: const Offset(0, 8))]),
                  child: Center(child: auth.isLoading
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                    : Text('Buat Akun', style: GoogleFonts.sora(fontSize: btnFs,
                        fontWeight: FontWeight.w700, color: Colors.white)))))),

            SizedBox(height: isSmall ? 10 : 14),

            // ── Tombol Suara ─────────────────────────────
            GestureDetector(
              onTap: () { _onUserInteraction(); _activateVoice(); },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: voiceBtnV),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withOpacity(0.22))),
                child: Row(children: [
                  const Icon(Icons.mic_none_rounded, color: AppColors.primary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Isi formulir dengan suara',
                    style: GoogleFonts.sora(fontSize: isSmall ? 12 : 13,
                      color: AppColors.primary, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis)),
                  const Icon(Icons.arrow_forward_ios_rounded,
                    color: AppColors.primary, size: 13),
                ]))),

            SizedBox(height: isSmall ? 12 : 16),

            // ── Divider OR ───────────────────────────────
            Row(children: [
              Expanded(child: Container(height: 1, color: AppColors.borderLight)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('atau daftar dengan', style: GoogleFonts.sora(
                  fontSize: 11, color: AppColors.textLight))),
              Expanded(child: Container(height: 1, color: AppColors.borderLight)),
            ]),
            SizedBox(height: isSmall ? 10 : 14),

            Row(children: [
              _SocialBtn(label: 'Google', icon: Icons.g_mobiledata_rounded,
                onTap: () {
                  _onUserInteraction();
                  _snack('Google login belum tersedia', isError: false);
                }),
              const SizedBox(width: 12),
              _SocialBtn(label: 'Apple', icon: Icons.phone_iphone_rounded,
                onTap: () {
                  _onUserInteraction();
                  _snack('Apple login belum tersedia', isError: false);
                }),
            ]),

            SizedBox(height: isSmall ? 14 : 18),

            Center(child: GestureDetector(
              onTap: () {
                _onUserInteraction();
                Navigator.pushReplacement(context, PageRouteBuilder(
                  pageBuilder: (_, a, __) => const LoginScreen(),
                  transitionsBuilder: (_, anim, __, child) =>
                      FadeTransition(opacity: anim, child: child)));
              },
              child: RichText(text: TextSpan(
                text: 'Sudah punya akun? ',
                style: GoogleFonts.sora(fontSize: 13, color: AppColors.textLight),
                children: [TextSpan(text: 'Masuk di sini',
                  style: GoogleFonts.sora(fontSize: 13,
                    fontWeight: FontWeight.w700, color: AppColors.primary))])))),

          ]),
        ),
      )),
    ]);
  }

  Widget _label(String t, double fs) => Text(t, style: GoogleFonts.sora(
    fontSize: fs, fontWeight: FontWeight.w700,
    color: AppColors.textLight, letterSpacing: 1.2));

  // ═══════════════════════════════════════════════════════════
  // VOICE OVERLAY — Responsive
  // ═══════════════════════════════════════════════════════════
  Widget _buildVoiceOverlay() {
    final sh      = MediaQuery.of(context).size.height;
    final isSmall = sh < 650;

    const icons = [
      Icons.person_outline_rounded,
      Icons.email_outlined,
      Icons.lock_outline_rounded,
    ];
    final step    = _voiceStep.clamp(0, 2);
    final preview = _preview.isEmpty ? '...'
        : step == 2
            ? '●' * _preview.replaceAll(' ', '').length.clamp(0, 22)
            : _preview;

    final micOuter = isSmall ? 120.0 : 148.0;
    final micInner = isSmall ? 86.0  : 108.0;
    final micIcon  = isSmall ? 36.0  : 48.0;
    final statusFs = isSmall ? 14.0  : 17.0;
    final promptFs = isSmall ? 12.0  : 13.0;

    return Positioned.fill(child: Container(
      color: Colors.black.withOpacity(0.82),
      child: SafeArea(child: Column(children: [
        // Tutup
        Align(alignment: Alignment.topRight,
          child: Padding(padding: const EdgeInsets.only(top: 16, right: 20),
            child: GestureDetector(onTap: _deactivateVoice,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.25))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.close_rounded, color: Colors.white, size: 14),
                  const SizedBox(width: 6),
                  Text('Matikan', style: GoogleFonts.sora(
                    fontSize: 12, color: Colors.white)),
                ]))))),

        const Spacer(),

        // Dots
        Row(mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: i == step ? 28 : 9, height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: i == step ? Colors.white : Colors.white.withOpacity(0.35),
              borderRadius: BorderRadius.circular(6))))),
        const SizedBox(height: 6),
        Text('Langkah ${step + 1} dari 3',
          style: GoogleFonts.sora(fontSize: 11,
            color: Colors.white.withOpacity(0.45))),

        SizedBox(height: isSmall ? 14 : 20),

        // Mic
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) {
            final pulse = _isListening ? _pulseCtrl.value : 0.0;
            return Container(
              width:  micOuter + pulse * 16,
              height: micOuter + pulse * 16,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.10 + pulse * 0.08)),
              child: Center(child: Container(
                width: micInner, height: micInner,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: _isListening
                      ? AppColors.mainGrad
                      : const LinearGradient(colors: [
                          Color(0xFF90A4AE), Color(0xFF607D8B)])),
                child: Icon(
                  _isListening ? Icons.mic_rounded : Icons.volume_up_rounded,
                  color: Colors.white, size: micIcon))));
          }),

        SizedBox(height: isSmall ? 16 : 22),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            _isListening ? 'Mendengarkan...' : 'Memproses...',
            key: ValueKey(_isListening),
            style: GoogleFonts.sora(fontSize: statusFs,
              fontWeight: FontWeight.w800, color: Colors.white))),

        SizedBox(height: isSmall ? 6 : 8),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(_voicePrompts[step],
            textAlign: TextAlign.center,
            style: GoogleFonts.sora(fontSize: promptFs,
              color: Colors.white.withOpacity(0.75), height: 1.5))),

        SizedBox(height: isSmall ? 10 : 14),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.20))),
          child: Row(children: [
            Icon(icons[step], color: Colors.white.withOpacity(0.55), size: 15),
            const SizedBox(width: 10),
            Expanded(child: Text(preview,
              style: GoogleFonts.sora(fontSize: 13, color: Colors.white),
              maxLines: 1, overflow: TextOverflow.ellipsis)),
          ])),

        const Spacer(),
        SizedBox(height: isSmall ? 28 : 44),
      ]))));
  }
}

// ── Social Button ─────────────────────────────────────────────────
class _SocialBtn extends StatelessWidget {
  final String label; final IconData icon; final VoidCallback onTap;
  const _SocialBtn({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(child: GestureDetector(
    onTap: onTap,
    child: Container(height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6FF),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.borderLight, width: 1.5)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: AppColors.textLight, size: 20),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: GoogleFonts.sora(fontSize: 12,
          fontWeight: FontWeight.w600, color: AppColors.textLight),
          overflow: TextOverflow.ellipsis)),
      ]))));
}