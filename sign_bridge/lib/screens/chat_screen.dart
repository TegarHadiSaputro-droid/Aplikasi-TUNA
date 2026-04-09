import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'video_call_screen.dart';

// ══════════════════════════════════════════════════════════
// DATA MODEL
// ══════════════════════════════════════════════════════════

enum _ReadStatus { sent, delivered, read }

class _Msg {
  final String id;
  final String text;
  final bool isMe;
  final DateTime time;
  _ReadStatus status;

  _Msg({
    required this.text,
    required this.isMe,
    required this.time,
    this.status = _ReadStatus.sent,
  }) : id = DateTime.now().microsecondsSinceEpoch.toString();
}

// ══════════════════════════════════════════════════════════
// AUTO-REPLY BOT (simulasi Budi)
// ══════════════════════════════════════════════════════════

final _budiReplies = [
  'Halo! Senang bisa ngobrol denganmu 😊',
  'Oke, saya mengerti. Ada lagi yang bisa saya bantu?',
  'Benar sekali! Semangat terus ya 💪',
  'Wah, terima kasih sudah berbagi cerita!',
  'Boleh, saya siap membantu kapan saja.',
  'Hmm, saya perlu pikir sebentar. Nanti saya kabari ya.',
  'Bagus sekali! Terus semangat berjuang.',
  'Saya dengar kamu. Jangan khawatir, semua pasti ada jalan keluarnya.',
  'Iya, saya setuju dengan kamu.',
  'Haha, kamu lucu juga 😄 Ada cerita lain?',
];

String _getReply() =>
    _budiReplies[Random().nextInt(_budiReplies.length)];

// ══════════════════════════════════════════════════════════
// CHAT SCREEN
// ══════════════════════════════════════════════════════════

class ChatScreen extends StatefulWidget {
  final String contactName;
  final String avatarLabel;
  final Color avatarColor;
  final bool autoVoiceMode; // true jika masuk via deteksi tunanetra

  const ChatScreen({
    super.key,
    required this.contactName,
    required this.avatarLabel,
    required this.avatarColor,
    this.autoVoiceMode = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with TickerProviderStateMixin {
  // ── Messages ───────────────────────────────────────────
  final List<_Msg> _messages = [];
  final _scroll = ScrollController();
  final _input  = TextEditingController();
  bool _isOnline = true;

  // ── Voice (STT + TTS) ──────────────────────────────────
  final _tts    = FlutterTts();
  final _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _voiceMode = false;
  bool _isListening = false;
  bool _isTtsSpeaking = false;
  String _liveText = ''; // teks yang sedang didiktekan

  // ── Blind-mode inactivity ─────────────────────────────
  Timer? _inactivityTimer;
  Timer? _replyTimer;
  bool _blindModeActive = false;

  // ── Typing indicator ──────────────────────────────────
  bool _budiTyping = false;

  // ── Animation ─────────────────────────────────────────
  late AnimationController _micPulse;

  @override
  void initState() {
    super.initState();

    _micPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    // Pesan pembuka dari Budi
    _messages.add(_Msg(
      text: 'Halo! Senang bisa ngobrol denganmu 😊',
      isMe: false,
      time: DateTime.now().subtract(const Duration(minutes: 2)),
    ));

    _initTts();
    _initSpeech().then((_) {
      if (widget.autoVoiceMode) {
        // Langsung aktifkan voice mode tanpa menunggu inactivity
        Future.delayed(const Duration(milliseconds: 800), _activateBlindMode);
      }
    });
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    _replyTimer?.cancel();
    _scroll.dispose();
    _input.dispose();
    _micPulse.dispose();
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  // ── INIT ───────────────────────────────────────────────

  Future<void> _initTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(() {
      _isTtsSpeaking = false;
      if (_blindModeActive && mounted) {
        Future.delayed(const Duration(milliseconds: 500), _startListening);
      }
    });
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (s) {
        if (s == 'notListening' && _voiceMode && !_isTtsSpeaking && mounted) {
          Future.delayed(const Duration(milliseconds: 800), _startListening);
        }
      },
      onError: (_) {
        if (_voiceMode && mounted) {
          Future.delayed(const Duration(seconds: 1), _startListening);
        }
      },
    );
  }

  // ── BLIND MODE ─────────────────────────────────────────

  void _activateBlindMode() {
    if (!mounted) return;
    _blindModeActive = true;
    _voiceMode = true;
    setState(() {});

    final name = widget.contactName.split(' ').first;
    _speak(
      'Mode aksesibilitas aktif. '
      'Saya akan membacakan pesan dari $name. '
      'Silakan berbicara di depan mikrofon. '
      'Ucapkan "kirim ke $name" setelah selesai berbicara.',
    );
  }

  void _startInactivityTimer() {
    if (widget.autoVoiceMode || _blindModeActive) return;
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_blindModeActive) _activateBlindMode();
    });
  }

  // ── TTS ────────────────────────────────────────────────

  Future<void> _speak(String text) async {
    _isTtsSpeaking = true;
    if (_speech.isListening) await _speech.stop();
    await _tts.speak(text);
  }

  // ── STT ────────────────────────────────────────────────

  Future<void> _startListening() async {
    if (!_speechAvailable || _isTtsSpeaking || _speech.isListening) return;
    if (!mounted) return;

    setState(() {
      _isListening = true;
      _liveText = '';
    });

    await _speech.listen(
      localeId: 'id_ID',
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(seconds: 4),
      onResult: (result) {
        if (!mounted) return;
        final words = result.recognizedWords.toLowerCase().trim();
        setState(() => _liveText = result.recognizedWords);

        if (result.finalResult && words.isNotEmpty) {
          final contactFirst =
              widget.contactName.split(' ').first.toLowerCase();
          if (words.contains('kirim ke $contactFirst') ||
              words.contains('kirim ke budi')) {
            // Hapus kata perintah, ambil teks sebelumnya
            final clean = _liveText
                .replaceAll(RegExp(r'kirim ke \w+', caseSensitive: false), '')
                .trim();
            final toSend = clean.isNotEmpty ? clean : _liveText;
            _sendMessage(toSend.trim());
          } else if (!result.finalResult) {
            // masih mendengarkan, update live text
          }
        }
      },
    );
    if (mounted) setState(() => _isListening = false);
  }

  Future<void> _toggleVoiceMode() async {
    if (_voiceMode) {
      // Matikan voice mode
      await _speech.stop();
      await _tts.stop();
      setState(() {
        _voiceMode = false;
        _isListening = false;
        _blindModeActive = false;
        _liveText = '';
      });
    } else {
      setState(() => _voiceMode = true);
      await _speak('Mode suara aktif. Silakan berbicara.');
    }
  }

  // ── MESSAGING ─────────────────────────────────────────

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;
    _inactivityTimer?.cancel();

    final msg = _Msg(
      text: text.trim(),
      isMe: true,
      time: DateTime.now(),
    );

    setState(() {
      _messages.add(msg);
      _input.clear();
      _liveText = '';
      _isListening = false;
    });

    _scrollToBottom();

    // Simulasi: delivered setelah 1 detik
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => msg.status = _ReadStatus.delivered);
    });

    // Simulasi: read setelah 2 detik
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => msg.status = _ReadStatus.read);
    });

    // Budi mulai mengetik setelah 2 detik
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _budiTyping = true);
    });

    // Budi balas setelah 3-5 detik
    final delay = 3 + Random().nextInt(3);
    _replyTimer?.cancel();
    _replyTimer = Timer(Duration(seconds: delay), () {
      if (!mounted) return;
      final reply = _getReply();
      setState(() {
        _budiTyping = false;
        _messages.add(_Msg(
          text: reply,
          isMe: false,
          time: DateTime.now(),
          status: _ReadStatus.read,
        ));
      });
      _scrollToBottom();

      // Baca balasan jika voice mode aktif
      if (_voiceMode || _blindModeActive) {
        final name = widget.contactName.split(' ').first;
        _speak('$name mengirim balasan: $reply');
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _copyMessage(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Pesan disalin 📋'),
        backgroundColor: const Color(0xFF1A73E8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ── BUILD ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _startInactivityTimer, // reset timer setiap ada tap
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4FF),
        appBar: _buildAppBar(),
        body: Column(
          children: [
            Expanded(child: _buildMessageList()),
            if (_budiTyping) _buildTypingIndicator(),
            if (_voiceMode) _buildVoiceBar(),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF1A73E8),
      foregroundColor: Colors.white,
      titleSpacing: 0,
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: widget.avatarColor.withOpacity(0.8),
            child: Text(widget.avatarLabel,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.contactName,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: _isOnline
                          ? const Color(0xFF4CAF50)
                          : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    _isOnline ? 'Online' : 'Offline',
                    style: const TextStyle(
                        fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.videocam_rounded, color: Colors.white),
          tooltip: 'Video Call',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VideoCallScreen(
                contactName: widget.contactName,
                avatarLabel: widget.avatarLabel,
                avatarColor: widget.avatarColor,
              ),
            ),
          ),
        ),
        IconButton(
          icon: Icon(
            _voiceMode ? Icons.mic : Icons.mic_none,
            color: _voiceMode ? Colors.yellowAccent : Colors.white,
          ),
          tooltip: 'Mode Suara',
          onPressed: _toggleVoiceMode,
        ),
        IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (ctx, i) => _buildBubble(_messages[i]),
    );
  }

  Widget _buildBubble(_Msg msg) {
    final isMe = msg.isMe;
    return GestureDetector(
      onLongPress: isMe
          ? () => _showMsgMenu(msg)
          : null,
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
            color: isMe
                ? const Color(0xFF1A73E8)
                : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft:
                  isMe ? const Radius.circular(16) : const Radius.circular(4),
              bottomRight:
                  isMe ? const Radius.circular(4) : const Radius.circular(16),
            ),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2))
            ],
          ),
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                msg.text,
                style: TextStyle(
                  color: isMe ? Colors.white : const Color(0xFF1F2937),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(msg.time),
                    style: TextStyle(
                      fontSize: 10,
                      color: isMe
                          ? Colors.white60
                          : const Color(0xFF9CA3AF),
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    _buildReadIcon(msg.status),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReadIcon(_ReadStatus status) {
    switch (status) {
      case _ReadStatus.sent:
        return const Icon(Icons.check, size: 12, color: Colors.white60);
      case _ReadStatus.delivered:
        return const Icon(Icons.done_all, size: 12, color: Colors.white60);
      case _ReadStatus.read:
        return const Icon(Icons.done_all, size: 12, color: Colors.lightBlueAccent);
    }
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: widget.avatarColor,
            child: Text(widget.avatarLabel,
                style: const TextStyle(
                    fontSize: 8,
                    color: Colors.white,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Row(
              children: List.generate(3, (i) {
                return AnimatedBuilder(
                  animation: _micPulse,
                  builder: (_, __) {
                    final delay = i * 0.3;
                    final val =
                        (sin((_micPulse.value * 2 * pi) + delay) + 1) / 2;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 7,
                      height: 7 + (val * 5),
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          const Color(0xFFCBD5E1),
                          const Color(0xFF1A73E8),
                          val,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
          const SizedBox(width: 6),
          Text('${widget.contactName.split(' ').first} mengetik...',
              style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
        ],
      ),
    );
  }

  Widget _buildVoiceBar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _isListening
            ? const Color(0xFF1A73E8).withOpacity(0.08)
            : const Color(0xFFF0F4FF),
        border: Border.all(
          color: _isListening
              ? const Color(0xFF1A73E8).withOpacity(0.4)
              : Colors.transparent,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _micPulse,
            builder: (_, __) => Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isListening
                    ? Color.lerp(const Color(0xFF1A73E8),
                        const Color(0xFF29B6FF), _micPulse.value)
                    : const Color(0xFFCBD5E1),
              ),
              child: const Icon(Icons.mic, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isListening
                  ? (_liveText.isNotEmpty
                      ? '"$_liveText"'
                      : 'Mendengarkan...')
                  : 'Ucapkan pesan, lalu "kirim ke ${widget.contactName.split(' ').first}"',
              style: TextStyle(
                fontSize: 12,
                color: _isListening
                    ? const Color(0xFF1A73E8)
                    : const Color(0xFF6B7280),
                fontStyle:
                    _liveText.isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!_isListening)
            GestureDetector(
              onTap: _startListening,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A73E8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Mulai',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, -2))
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _input,
                  onTap: _startInactivityTimer,
                  decoration: const InputDecoration(
                    hintText: 'Tulis pesan...',
                    hintStyle:
                        TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF1F2937)),
                  maxLines: null,
                  textInputAction: TextInputAction.newline,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _sendMessage(_input.text),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFF1A73E8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HELPERS ───────────────────────────────────────────

  void _showMsgMenu(_Msg msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2)),
            ),
            // Preview pesan
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(msg.text,
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF6B7280)),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis),
              ),
            ),
            _menuTile(
              icon: Icons.copy_rounded,
              label: 'Salin Pesan',
              color: const Color(0xFF1A73E8),
              onTap: () {
                Navigator.pop(context);
                _copyMessage(msg.text);
              },
            ),
            _menuTile(
              icon: Icons.volume_up_rounded,
              label: 'Bacakan Pesan',
              color: const Color(0xFF00838F),
              onTap: () {
                Navigator.pop(context);
                _speak(msg.text);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
