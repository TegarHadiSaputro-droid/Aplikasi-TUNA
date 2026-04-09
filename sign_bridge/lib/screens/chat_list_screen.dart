import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/accessibility_bar.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  // Inactivity timer untuk deteksi tunanetra
  Timer? _blindTimer;
  bool _blindRedirected = false;

  final List<Map<String, dynamic>> _chats = [
    {
      'name': 'Budi',
      'message': 'Halo! Senang bisa ngobrol denganmu 😊',
      'time': '10:32',
      'unread': 1,
      'avatar': 'BD',
      'color': const Color(0xFF1A73E8),
      'online': true,
    },
    {
      'name': 'Dr. Rina Santoso',
      'message': 'Halo, ada yang bisa saya bantu?',
      'time': '09:48',
      'unread': 2,
      'avatar': 'RS',
      'color': const Color(0xFF0D47A1),
      'online': true,
    },
    {
      'name': 'Grup Sekolah Inklusi',
      'message': 'Andi: Sampai ketemu besok!',
      'time': '09:15',
      'unread': 5,
      'avatar': 'GS',
      'color': const Color(0xFF1565C0),
      'online': false,
    },
    {
      'name': 'Siti Rahayu',
      'message': 'Terima kasih sudah membantu 🙏',
      'time': 'Kemarin',
      'unread': 0,
      'avatar': 'SR',
      'color': const Color(0xFF42A5F5),
      'online': true,
    },
    {
      'name': 'Komunitas Tuli Jakarta',
      'message': 'Jangan lupa acara sabtu ya!',
      'time': 'Kemarin',
      'unread': 0,
      'avatar': 'KT',
      'color': const Color(0xFF00838F),
      'online': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    // Mulai timer deteksi tunanetra — 4 detik tanpa interaksi → auto ke Budi
    _startBlindTimer();
  }

  @override
  void dispose() {
    _blindTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  // ── BLIND DETECTION ─────────────────────────────────

  void _startBlindTimer() {
    _blindTimer?.cancel();
    _blindTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted || _blindRedirected) return;
      _blindRedirected = true;
      _openChat(_chats[0], autoVoice: true);
    });
  }

  void _resetBlindTimer() {
    if (_blindRedirected) return;
    _startBlindTimer();
  }

  void _openChat(Map<String, dynamic> chat, {bool autoVoice = false}) {
    _blindTimer?.cancel();

    // Kurangi unread
    if ((chat['unread'] as int) > 0) {
      setState(() => chat['unread'] = 0);
    }

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => ChatScreen(
          contactName: chat['name'] as String,
          avatarLabel: chat['avatar'] as String,
          avatarColor: chat['color'] as Color,
          autoVoiceMode: autoVoice,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    ).then((_) {
      // Setelah kembali dari chat, reset timer lagi
      _blindRedirected = false;
      _startBlindTimer();
    });
  }

  // ── BUILD ────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AccessibilityProvider>();
    return GestureDetector(
      onTap: _resetBlindTimer,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4FF),
        body: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: Column(
              children: [
                _buildTopBar(),
                if (!a.focusMode) const AccessibilityBar(),
                _buildAccessibilityBanner(),
                Expanded(child: _buildChatList()),
              ],
            ),
          ),
        ),
        floatingActionButton: Semantics(
          button: true,
          label: 'Tulis pesan baru',
          child: FloatingActionButton(
            onPressed: _resetBlindTimer,
            backgroundColor: const Color(0xFF1A73E8),
            child: const Icon(Icons.edit, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Semantics(
      header: true,
      label: 'Halaman pesan',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        color: const Color(0xFF1A73E8),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Pesan',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                ),
                Semantics(
                  button: true,
                  label: 'Cari pesan',
                  child: IconButton(
                    onPressed: _resetBlindTimer,
                    icon: const Icon(Icons.search, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              label: 'Kotak pencarian pesan',
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    SizedBox(width: 12),
                    Icon(Icons.search, color: Colors.white70, size: 18),
                    SizedBox(width: 8),
                    Text('Cari pesan...',
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessibilityBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1A73E8).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.accessibility_new_rounded,
              color: Color(0xFF1A73E8), size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Mode tunanetra: Jika tidak ada interaksi dalam 4 detik, '
              'sistem akan membuka chat Budi dengan panduan suara.',
              style: TextStyle(fontSize: 11, color: Color(0xFF1A73E8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: _chats.length,
      itemBuilder: (context, i) {
        final chat = _chats[i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 280 + i * 70),
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, 18 * (1 - v)), child: child),
          ),
          child: Semantics(
            label: '${chat['name']}: ${chat['message']}. ${(chat['unread'] as int) > 0 ? '${chat['unread']} belum dibaca' : 'Sudah dibaca'}. ${chat['online'] as bool ? 'Online' : 'Offline'}',
            child: GestureDetector(
            onTap: () {
              _resetBlindTimer();
              _openChat(chat);
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: i == 0
                    ? Border.all(
                        color: const Color(0xFF1A73E8).withOpacity(0.3),
                        width: 1.5)
                    : null,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
                ],
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                leading: Stack(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: chat['color'] as Color,
                      child: Text(chat['avatar'] as String,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                    ),
                    if (chat['online'] as bool)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(chat['name'] as String,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF1F2937))),
                    ),
                    // Badge khusus Budi = aksesibilitas
                    if (i == 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A73E8).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Aksesibilitas',
                            style: TextStyle(
                                fontSize: 9,
                                color: Color(0xFF1A73E8),
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                subtitle: Text(chat['message'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF6B7280))),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(chat['time'] as String,
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF9CA3AF))),
                    const SizedBox(height: 4),
                    if ((chat['unread'] as int) > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A73E8),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${chat['unread']}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          ),
        );
      },
    );
  }
}