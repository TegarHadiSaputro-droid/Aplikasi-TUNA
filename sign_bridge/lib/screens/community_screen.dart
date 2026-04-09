import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/accessibility_bar.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  final List<Map<String, dynamic>> _communities = [
    {
      'name': 'Komunitas Tuli Jakarta',
      'members': '1.2k anggota',
      'desc': 'Komunitas untuk pengguna bahasa isyarat di Jakarta',
      'color': Color(0xFF1A73E8),
      'avatar': 'KT',
    },
    {
      'name': 'Sekolah Inklusi Indonesia',
      'members': '856 anggota',
      'desc': 'Grup untuk guru dan siswa sekolah inklusi',
      'color': Color(0xFF0D47A1),
      'avatar': 'SI',
    },
    {
      'name': 'Tenaga Medis Peduli',
      'members': '432 anggota',
      'desc': 'Dokter dan tenaga medis yang peduli disabilitas',
      'color': Color(0xFF42A5F5),
      'avatar': 'TM',
    },
    {
      'name': 'Komunitas Buta Indonesia',
      'members': '678 anggota',
      'desc': 'Komunitas untuk pengguna dengan gangguan penglihatan',
      'color': Color(0xFF1565C0),
      'avatar': 'KB',
    },
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AccessibilityProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            children: [
              _buildTopBar(),
              if (!a.focusMode) const AccessibilityBar(),
              Expanded(child: _buildContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Semantics(
      header: true,
      label: 'Halaman komunitas',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        color: const Color(0xFF1A73E8),
        child: Row(
          children: [
            const Expanded(
              child: Text('Komunitas',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
            ),
            Semantics(
              button: true,
              label: 'Tambah komunitas baru',
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Komunitas Populer',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937))),
          const SizedBox(height: 12),
          ...List.generate(_communities.length, (i) {
            final c = _communities[i];
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 300 + i * 100),
              builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(
                    offset: Offset(0, 20 * (1 - v)), child: child),
              ),
              child: Semantics(
                label: '${c['name']}: ${c['desc']}. ${c['members']}',
                child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: c['color'] as Color,
                      child: Text(c['avatar'] as String,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c['name'] as String,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF1F2937))),
                          Text(c['members'] as String,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF1A73E8))),
                          const SizedBox(height: 2),
                          Text(c['desc'] as String,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B7280))),
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Gabung ${c['name']}',
                      child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A73E8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Gabung'),
                    )),
                  ],
                ),
              )),
            );
          }),
        ],
      ),
    );
  }
}