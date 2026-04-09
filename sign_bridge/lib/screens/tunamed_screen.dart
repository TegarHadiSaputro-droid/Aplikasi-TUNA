import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/accessibility_bar.dart';

class TunaMedScreen extends StatefulWidget {
  final bool isDark;
  const TunaMedScreen({super.key, required this.isDark});
  @override
  State<TunaMedScreen> createState() => _TunaMedScreenState();
}

class _TunaMedScreenState extends State<TunaMedScreen> {
  // Simulated backend data
  final List<Map<String, dynamic>> _exercises = [
    {'task': 'Mengerakkan Sensorik Jari (15 Menit)', 'done': true},
    {'task': 'Peregangan Otot Leher (10 Menit)', 'done': false},
    {'task': 'Melatih Artikulasi Vokal (20 Menit)', 'done': false},
  ];

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AccessibilityProvider>();
    final c = A11yColors(isDark: widget.isDark, highContrast: a.highContrast);
    final doneCount = _exercises.where((e) => e['done'] as bool).length;

    return Scaffold(
      backgroundColor: c.bg,
      body: Column(children: [
        // ── Header ────────────────────────────────────
        Semantics(
          header: true,
          label: 'Meditrack - Layanan kesehatan dan rehabilitasi',
          child: Container(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 12, 16, 16),
            decoration: BoxDecoration(
              gradient: a.highContrast ? null : const LinearGradient(colors: [Color(0xFFE65100), Color(0xFFFF8C42)]),
              color: a.highContrast ? Colors.black : null,
              border: a.highContrast ? const Border(bottom: BorderSide(color: Colors.yellow, width: 2)) : null,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Semantics(
                  button: true,
                  label: 'Kembali',
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Text('Meditrack',
                    style: TextStyle(color: a.highContrast ? Colors.yellow : Colors.white,
                        fontSize: a.sp(20), fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 14),
              // Health status card
              Semantics(
                label: 'Status kesehatan: Baik dan Stabil',
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white.withAlpha(40), shape: BoxShape.circle),
                    child: const Icon(Icons.monitor_heart_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Status Kesehatan',
                        style: TextStyle(color: Colors.white.withAlpha(180), fontSize: a.sp(12))),
                    Text('Baik & Stabil',
                        style: TextStyle(color: Colors.white, fontSize: a.sp(20), fontWeight: FontWeight.w800)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
        if (!a.focusMode) const AccessibilityBar(),

        // ── Content ───────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Layanan Rumah Sakit',
                  style: TextStyle(color: c.txt, fontSize: a.sp(18), fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.15,
                children: [
                  _MenuCard(icon: Icons.accessibility_new_rounded, title: 'Jadwal Terapi\n& Latihan',
                      color: const Color(0xFF1E88FF), c: c, a: a, onTap: () => _snack('Jadwal terapi segera hadir')),
                  _MenuCard(icon: Icons.description_rounded, title: 'Catatan\nDokter',
                      color: const Color(0xFF00838F), c: c, a: a, onTap: () => _snack('Catatan dokter segera hadir')),
                  _MenuCard(icon: Icons.vaccines_rounded, title: 'Resep\nObat',
                      color: const Color(0xFFE53935), c: c, a: a, onTap: () => _snack('Resep obat segera hadir')),
                  _MenuCard(icon: Icons.emergency_share_rounded, title: 'Panggil\nAmbulans',
                      color: const Color(0xFFD32F2F), c: c, a: a, onTap: () => _snack('Panggil ambulans segera hadir')),
                ],
              ),

              const SizedBox(height: 24),
              Row(children: [
                Text('Latihan Rutin Hari Ini',
                    style: TextStyle(color: c.txt, fontSize: a.sp(18), fontWeight: FontWeight.bold)),
                const Spacer(),
                Text('$doneCount/${_exercises.length}',
                    style: TextStyle(color: const Color(0xFF4CAF50), fontSize: a.sp(14), fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _exercises.isEmpty ? 0 : doneCount / _exercises.length,
                  minHeight: 5,
                  backgroundColor: c.brd,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                ),
              ),
              const SizedBox(height: 12),
              ..._exercises.asMap().entries.map((entry) {
                final i = entry.key;
                final e = entry.value;
                final isDone = e['done'] as bool;
                return Semantics(
                  label: '${e['task']}. ${isDone ? "Selesai" : "Belum selesai"}',
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _exercises[i]['done'] = !isDone);
                      HapticFeedback.lightImpact();
                      if (!isDone) _snack('${e['task']} selesai ✓');
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDone ? const Color(0xFF4CAF50).withAlpha(10) : c.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDone ? const Color(0xFF4CAF50).withAlpha(60) : c.brd, width: 1.5),
                      ),
                      child: Row(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 24, height: 24,
                          decoration: BoxDecoration(
                            color: isDone ? const Color(0xFF4CAF50) : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: isDone ? const Color(0xFF4CAF50) : c.sub, width: 2),
                          ),
                          child: isDone ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(e['task'] as String,
                            style: TextStyle(color: isDone ? c.sub : c.txt, fontSize: a.sp(14),
                                decoration: isDone ? TextDecoration.lineThrough : null))),
                      ]),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 80),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ─── Menu Card ──────────────────────────────────────────────
class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final A11yColors c;
  final AccessibilityProvider a;
  final VoidCallback onTap;
  const _MenuCard({required this.icon, required this.title, required this.color,
      required this.c, required this.a, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title.replaceAll('\n', ' '),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.brd),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withAlpha(25), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 10),
            Text(title, textAlign: TextAlign.center,
                style: TextStyle(color: c.txt, fontWeight: FontWeight.bold, fontSize: a.sp(13))),
          ]),
        ),
      ),
    );
  }
}
