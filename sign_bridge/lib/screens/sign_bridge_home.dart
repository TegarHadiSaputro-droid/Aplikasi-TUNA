import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features/camera_on_point/services/cop_tts_service.dart';
import '../features/camera_on_point/services/cop_speech_service.dart';
import 'camera_screen.dart';
import 'chat_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final CopTtsService _tts = CopTtsService();
  final CopSpeechService _speech = CopSpeechService();
  bool _isFirstLoad = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAccessibility();
  }

  Future<void> _initAccessibility() async {
    await _tts.initialize();
    _tts.onTtsStart = () => _speech.pauseListening();
    _tts.onTtsComplete = () async {
      await _speech.resumeListening(isLong: true);
      if (!_speech.isListening) {
        await _speech.startListeningLong();
      }
    };

    final speechReady = await _speech.initialize();
    _speech.onCommandReceived = _handleVoiceCommand;
    await Future.delayed(const Duration(milliseconds: 500));
    await _tts.speak(
      'Halaman Sign Bridge. '
      'Komunikasi tanpa batas menggunakan bahasa isyarat. '
      'Cara kerja: '
      'Satu, Tekan mulai berkomunikasi untuk buka kamera. '
      'Dua, Buat isyarat tangan sesuai huruf atau kata. '
      'Tiga, AI akan mendeteksi isyarat secara real-time. '
      'Empat, Hasil ditampilkan sebagai teks dan disuarakan otomatis. '
      'Ucapkan mulai untuk buka kamera, chat untuk buka pesan, atau kembali untuk keluar.',
    );
    if (speechReady && !_speech.isListening) {
      await _speech.startListeningLong();
    }
  }

  Future<void> _reactivate() async {
    await _tts.speak(
      'Ucapkan mulai untuk buka kamera, chat untuk buka pesan, atau kembali untuk keluar.',
    );
    if (!_speech.isListening) {
      await _speech.startListeningLong();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_isFirstLoad) {
        _isFirstLoad = false;
        _initAccessibility();
      } else {
        _reactivate();
      }
    } else if (state == AppLifecycleState.paused) {
      _tts.stop();
      _speech.stopListening();
    }
  }

  void _handleVoiceCommand(String command) async {
    debugPrint('SignBridge command: $command');
    switch (command) {
      case 'mulai':
        _tts.stop();
        _openCamera();
        break;
      case 'kembali':
        _tts.speakUrgent('Kembali ke beranda');
        if (mounted) Navigator.pop(context);
        break;
    }
    // Custom command for chat
    if (command == 'mulai') return;
    // Check for "chat" keyword manually
  }

  void _openCamera() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const CameraScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    ).then((_) => _reactivate());
  }

  void _openChat() {
    _tts.stop();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const ChatListScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    ).then((_) => _reactivate());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tts.dispose();
    _speech.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: SafeArea(
        child: Column(children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _buildMainCard(),
                const SizedBox(height: 24),
                const Text('Cara Kerja',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                const SizedBox(height: 4),
                const Text('Empat langkah sederhana untuk mulai berkomunikasi',
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 16),
                _buildStepCard(step: '1', title: 'Buka Kamera', subtitle: 'Tekan "Mulai Berkomunikasi" dan arahkan kamera ke tangan kamu.', icon: Icons.camera_alt),
                _buildStepCard(step: '2', title: 'Buat Isyarat', subtitle: 'Bentuk tangan sesuai huruf atau kata dalam bahasa isyarat ASL atau BISINDO.', icon: Icons.sign_language),
                _buildStepCard(step: '3', title: 'AI Mendeteksi', subtitle: 'Model AI langsung mengenali isyarat dan mengubahnya menjadi teks secara real-time.', icon: Icons.auto_awesome),
                _buildStepCard(step: '4', title: 'Teks & Suara', subtitle: 'Hasil isyarat ditampilkan sebagai teks dan disuarakan otomatis agar semua orang paham.', icon: Icons.volume_up, isLast: true),
                const SizedBox(height: 24),
                _buildSectionTitle('Fitur Utama'),
                const SizedBox(height: 12),
                _buildFeatureList(),
                const SizedBox(height: 20),
              ]),
            ),
          ),
          _buildBottomButton(),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HEADER — same style as COP
  // ═══════════════════════════════════════════════════════════
  Widget _buildHeader() {
    return Semantics(
      header: true,
      label: 'Sign Bridge - Komunikasi tanpa batas',
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(children: [
          Semantics(
            button: true,
            label: 'Kembali',
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF1A1A2E)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text('SignBridge',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // MAIN CARD — same as COP hero card
  // ═══════════════════════════════════════════════════════════
  Widget _buildMainCard() {
    return Semantics(
      label: 'Mulai berkomunikasi. Deteksi bahasa isyarat langsung tanpa login. Ketuk untuk buka kamera.',
      child: GestureDetector(
        onTap: _openCamera,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Mulai Berkomunikasi',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Deteksi bahasa isyarat secara real-time. Arahkan kamera ke tangan dan biarkan AI menerjemahkan.',
                style: TextStyle(color: Colors.white.withAlpha(217), fontSize: 13, height: 1.5)),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _featureBadge(Icons.sign_language, 'Isyarat'),
              _featureBadge(Icons.translate, 'Terjemahan'),
              _featureBadge(Icons.volume_up, 'Suara AI'),
            ]),
          ]),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SOCIAL CARD
  // ═══════════════════════════════════════════════════════════
  Widget _buildSocialCard() {
    return Semantics(
      label: 'Terhubung dengan sesama pengguna. Chat dan telepon dengan komunitas Sign Bridge.',
      child: GestureDetector(
        onTap: _openChat,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0D47A1), Color(0xFF1A73E8), Color(0xFF42A5F5)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(children: [
            Positioned(right: -20, top: -20, child: Container(width: 100, height: 100,
                decoration: BoxDecoration(color: Colors.white.withAlpha(20), shape: BoxShape.circle))),
            Positioned(right: 20, bottom: -10, child: Container(width: 60, height: 60,
                decoration: BoxDecoration(color: Colors.white.withAlpha(15), shape: BoxShape.circle))),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('MODE SOSIAL', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1)),
              const SizedBox(height: 4),
              const Text('Terhubung dengan\nsesama pengguna',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Chat & telepon dengan komunitas SignBridge',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
              const SizedBox(height: 12),
              Row(children: [
                _socialBtn(Icons.chat_bubble_rounded, 'Mulai Chat'),
                const SizedBox(width: 8),
                _socialBtn(Icons.phone_rounded, 'Telepon'),
              ]),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _socialBtn(IconData icon, String label) {
    return Semantics(
      button: true,
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(50),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withAlpha(77)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // MODE AKSESIBILITAS — same card style as COP
  // ═══════════════════════════════════════════════════════════
  Widget _buildModeRow() {
    final modes = [
      {'icon': Icons.hearing_disabled, 'label': 'Tuli', 'sub': 'Subtitle otomatis'},
      {'icon': Icons.record_voice_over, 'label': 'Bisu', 'sub': 'Isyarat ke suara'},
      {'icon': Icons.visibility_off, 'label': 'Buta', 'sub': 'Panduan suara'},
    ];
    return Row(
      children: List.generate(modes.length, (i) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < modes.length - 1 ? 10 : 0),
            child: Semantics(
              button: true,
              label: '${modes[i]['label']}: ${modes[i]['sub']}',
              child: GestureDetector(
                onTap: _openCamera,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: Column(children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F2FD),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(modes[i]['icon'] as IconData, color: const Color(0xFF1E88E5), size: 20),
                    ),
                    const SizedBox(height: 6),
                    Text(modes[i]['label'] as String,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E88E5))),
                    const SizedBox(height: 2),
                    Text(modes[i]['sub'] as String,
                        style: const TextStyle(fontSize: 9, color: Colors.grey),
                        textAlign: TextAlign.center),
                  ]),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // STEP CARD — exact same pattern as COP
  // ═══════════════════════════════════════════════════════════
  Widget _buildStepCard({
    required String step,
    required String title,
    required String subtitle,
    required IconData icon,
    bool isLast = false,
  }) {
    return Semantics(
      label: 'Langkah $step: $title. $subtitle',
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 38, height: 38,
            decoration: const BoxDecoration(color: Color(0xFF1E88E5), shape: BoxShape.circle),
            child: Center(child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))),
          ),
          if (!isLast) Container(width: 2, height: 36, color: const Color(0xFFBBDEFB)),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A1A2E))),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey, height: 1.4)),
              ])),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: const Color(0xFF1E88E5), size: 20),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // FEATURE LIST
  // ═══════════════════════════════════════════════════════════
  Widget _buildFeatureList() {
    final fitur = [
      {'icon': Icons.translate, 'title': 'Deteksi Bahasa Isyarat', 'sub': 'ASL & BISINDO secara real-time'},
      {'icon': Icons.volume_up, 'title': 'Text to Speech', 'sub': 'Hasil isyarat disuarakan otomatis'},
      {'icon': Icons.video_call, 'title': 'Video Call Aksesibel', 'sub': 'Panggilan dengan subtitle & isyarat'},
    ];
    return Column(children: List.generate(fitur.length, (i) {
      return Semantics(
        label: '${fitur[i]['title']}: ${fitur[i]['sub']}',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(12)),
                child: Icon(fitur[i]['icon'] as IconData, color: const Color(0xFF1E88E5), size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fitur[i]['title'] as String,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                Text(fitur[i]['sub'] as String,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ])),
              const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF9CA3AF)),
            ]),
          ),
        ),
      );
    }));
  }

  // ═══════════════════════════════════════════════════════════
  // BOTTOM BUTTON — same as COP
  // ═══════════════════════════════════════════════════════════
  Widget _buildBottomButton() {
    return Semantics(
      button: true,
      label: 'Mulai Sign Bridge. Buka kamera untuk deteksi bahasa isyarat',
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 10, offset: const Offset(0, -4))],
        ),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _openCamera,
            icon: const Icon(Icons.sign_language, size: 18),
            label: const Text('Mulai SignBridge', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1E88E5),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
                side: const BorderSide(color: Color(0xFF1E88E5)),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────
  Widget _featureBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(77)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: Colors.white, size: 12),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
      ]),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)));
  }
}
