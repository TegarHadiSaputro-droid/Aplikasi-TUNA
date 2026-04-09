import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'splash_screen.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback? onGoNotif;
  
  const ProfileScreen({super.key, this.onGoNotif});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = auth.userName;
    final email = auth.userEmail.isNotEmpty
        ? auth.userEmail
        : '${name.toLowerCase().replaceAll(' ', '.')}@tuna.id';
    final disability = auth.disabilityType ?? 'Tunanetra';
    final severity = auth.severity ?? 'Ringan';
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase()
        : '?';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: Column(children: [
        // ── HEADER ───────────────────────────────────────────
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF1E88FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Top Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Notification Button (Numbered)
                GestureDetector(
                  onTap: () {
                    // Close the drawer if it's open
                    Navigator.of(context).pop();
                    // Call the notification callback
                    onGoNotif?.call();
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(40),
                      shape: BoxShape.circle,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
                            ),
                            child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Close button
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(40),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(children: [
              // Avatar
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(50),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withAlpha(80), width: 2),
                ),
                child: Center(
                  child: Text(initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(email,
                      style: TextStyle(
                          color: Colors.white.withAlpha(190),
                          fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            // Tags
            Row(children: [
              _Tag(disability, Icons.accessibility_new_rounded),
              const SizedBox(width: 8),
              _Tag(severity, Icons.tune_rounded),
              const SizedBox(width: 8),
              _Tag(
                auth.useVoiceMode ? 'Suara Aktif' : 'Suara Mati',
                auth.useVoiceMode ? Icons.mic : Icons.mic_off,
              ),
            ]),
          ]),
        ),

        // ── CONTENT ──────────────────────────────────────────
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // ── Akun Section ─────────────────────────────────
              _SectionLabel('AKUN'),
              _MenuCard(children: [
                _MenuItem(
                  icon: Icons.person_outline_rounded,
                  title: 'Edit Profil',
                  subtitle: name,
                  onTap: () => _showSnack(context, 'Edit profil segera hadir'),
                ),
                const _Divider(),
                _MenuItem(
                  icon: Icons.email_outlined,
                  title: 'Email',
                  subtitle: email,
                  onTap: () => _showSnack(context, 'Ubah email segera hadir'),
                ),
                const _Divider(),
                _MenuItem(
                  icon: Icons.accessibility_new_rounded,
                  title: 'Tipe Disabilitas',
                  subtitle: '$disability · $severity',
                  onTap: () => _showSnack(context, 'Pengaturan disabilitas segera hadir'),
                ),
              ]),

              const SizedBox(height: 12),

              // ── Preferensi Section ───────────────────────────
              _SectionLabel('PREFERENSI'),
              _MenuCard(children: [
                _ToggleItem(
                  icon: Icons.record_voice_over_rounded,
                  title: 'Mode Suara',
                  subtitle: auth.useVoiceMode ? 'Aktif' : 'Nonaktif',
                  value: auth.useVoiceMode,
                  onChanged: (v) async {
                    await auth.savePersonalization({
                      'disability_type': disability.toLowerCase(),
                      'severity': severity.toLowerCase(),
                      'communication_preference': auth.communicationPref ?? '',
                      'use_voice_mode': v,
                      'use_large_text': auth.useLargeText,
                      'use_high_contrast': auth.useHighContrast,
                      'use_vibration': auth.useVibration,
                    });
                  },
                ),
                const _Divider(),
                _ToggleItem(
                  icon: Icons.text_fields_rounded,
                  title: 'Teks Besar',
                  subtitle: auth.useLargeText ? 'Aktif' : 'Nonaktif',
                  value: auth.useLargeText,
                  onChanged: (v) async {
                    await auth.savePersonalization({
                      'disability_type': disability.toLowerCase(),
                      'severity': severity.toLowerCase(),
                      'communication_preference': auth.communicationPref ?? '',
                      'use_voice_mode': auth.useVoiceMode,
                      'use_large_text': v,
                      'use_high_contrast': auth.useHighContrast,
                      'use_vibration': auth.useVibration,
                    });
                  },
                ),
                const _Divider(),
                _ToggleItem(
                  icon: Icons.vibration_rounded,
                  title: 'Getaran',
                  subtitle: auth.useVibration ? 'Aktif' : 'Nonaktif',
                  value: auth.useVibration,
                  onChanged: (v) async {
                    await auth.savePersonalization({
                      'disability_type': disability.toLowerCase(),
                      'severity': severity.toLowerCase(),
                      'communication_preference': auth.communicationPref ?? '',
                      'use_voice_mode': auth.useVoiceMode,
                      'use_large_text': auth.useLargeText,
                      'use_high_contrast': auth.useHighContrast,
                      'use_vibration': v,
                    });
                  },
                ),
              ]),

              const SizedBox(height: 12),

              // ── Lainnya Section ──────────────────────────────
              _SectionLabel('LAINNYA'),
              _MenuCard(children: [
                _MenuItem(
                  icon: Icons.help_outline_rounded,
                  title: 'Bantuan & FAQ',
                  subtitle: 'Panduan penggunaan',
                  onTap: () => _showSnack(context, 'Bantuan segera hadir'),
                ),
                const _Divider(),
                _MenuItem(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang TUNA',
                  subtitle: 'Versi 1.1.0',
                  onTap: () => _showSnack(context, 'TUNA - Aksesibilitas untuk Semua\nVersi 1.1.0'),
                ),
              ]),

              const SizedBox(height: 20),

              // ── Logout ───────────────────────────────────────
              GestureDetector(
                onTap: () => _doLogout(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFCCCC), width: 1.5),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded, color: Color(0xFFE53935), size: 20),
                      SizedBox(width: 10),
                      Text('Keluar dari Akun',
                          style: TextStyle(
                              color: Color(0xFFE53935),
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _doLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Anda yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF6B7280))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthProvider>().logout();
              Navigator.of(context).pushAndRemoveUntil(
                PageRouteBuilder(
                  pageBuilder: (_, a, __) => const SplashScreen(),
                  transitionsBuilder: (_, anim, __, child) =>
                      FadeTransition(opacity: anim, child: child),
                  transitionDuration: const Duration(milliseconds: 500),
                ),
                (route) => false,
              );
            },
            child: const Text('Keluar',
                style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
// SIMPLE COMPONENTS
// ═════════════════════════════════════════════════════════════════

class _Tag extends StatelessWidget {
  final String label;
  final IconData icon;
  const _Tag(this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(50)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: Colors.white, size: 13),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
      child: Text(text,
          style: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2)),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;
  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(children: children),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: const Color(0xFFF3F4F6),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF1565C0), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1F2937))),
              Text(subtitle,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFFD1D5DB), size: 20),
        ]),
      ),
    );
  }
}

class _ToggleItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0FE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF1565C0), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1F2937))),
            Text(subtitle,
                style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
          ]),
        ),
        SizedBox(
          height: 28,
          child: Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF1565C0),
          ),
        ),
      ]),
    );
  }
}