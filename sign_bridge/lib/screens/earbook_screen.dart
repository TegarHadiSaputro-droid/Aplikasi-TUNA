import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/accessibility_bar.dart';

class EarbookScreen extends StatelessWidget {
  final bool isDark;
  const EarbookScreen({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AccessibilityProvider>();
    final c = A11yColors(isDark: isDark, highContrast: a.highContrast);

    return Scaffold(
      backgroundColor: c.bg,
      body: Column(children: [
        // ── Header ────────────────────────────────────
        Semantics(
          header: true,
          label: 'Earbook dan Diary - Halaman audio book dan catatan harian',
          child: Container(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 16, 14),
            decoration: BoxDecoration(
              color: c.card,
              border: Border(bottom: BorderSide(color: c.brd, width: 1)),
            ),
            child: Row(children: [
              Text('Earbook & Diary',
                  style: TextStyle(color: c.txt, fontSize: a.sp(20), fontWeight: FontWeight.w900)),
              const Spacer(),
              Semantics(
                button: true,
                label: 'Cari earbook',
                child: GestureDetector(
                  onTap: () => _snack(context, 'Pencarian segera hadir'),
                  child: Icon(Icons.search_rounded, color: c.sub, size: 24),
                ),
              ),
            ]),
          ),
        ),
        if (!a.focusMode) const AccessibilityBar(),

        // ── Content ───────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Diary Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text('Diary Keseharian',
                    style: TextStyle(color: c.txt, fontSize: a.sp(18), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Semantics(
                  label: 'Bagaimana harimu hari ini? Rekam suara atau tulis catatan',
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: A11yColors.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: A11yColors.primary.withAlpha(50)),
                    ),
                    child: Column(children: [
                      Text('Bagaimana harimu hari ini?',
                          style: TextStyle(color: c.txt, fontSize: a.sp(16), fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        _ActionBtn(icon: Icons.mic_rounded, label: 'Rekam\nSuara', color: A11yColors.primary,
                            onTap: () => _snack(context, 'Rekam suara segera hadir'), a: a, c: c),
                        const SizedBox(width: 16),
                        _ActionBtn(icon: Icons.edit_note_rounded, label: 'Tulis\nCatatan', color: const Color(0xFF00838F),
                            onTap: () => _snack(context, 'Tulis catatan segera hadir'), a: a, c: c),
                      ]),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Earbook Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Earbook Terbaru',
                      style: TextStyle(color: c.txt, fontSize: a.sp(18), fontWeight: FontWeight.bold)),
                  Semantics(
                    button: true,
                    label: 'Lihat semua earbook',
                    child: GestureDetector(
                      onTap: () => _snack(context, 'Lihat semua segera hadir'),
                      child: Text('Lihat Semua',
                          style: TextStyle(color: A11yColors.primary, fontSize: a.sp(13), fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 220,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _BookCard('Filosofi Teras', 'Henry Manampiring', '12 Jam', const Color(0xFF8B4513), c: c, a: a),
                    _BookCard('Atomic Habits', 'James Clear', '8 Jam', const Color(0xFF2E7D32), c: c, a: a),
                    _BookCard('Bumi Manusia', 'Pramoedya A. Toer', '18 Jam', const Color(0xFFC2185B), c: c, a: a),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              // Resume Playing
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text('Sedang Didengarkan',
                    style: TextStyle(color: c.txt, fontSize: a.sp(18), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Semantics(
                  label: 'Sedang didengarkan: Sapiens oleh Yuval Noah Harari, progres 45 persen',
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.brd),
                    ),
                    child: Row(children: [
                      Container(
                        width: 60, height: 60,
                        decoration: BoxDecoration(color: const Color(0xFFE65100), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.book_rounded, color: Colors.white, size: 30),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Sapiens', style: TextStyle(color: c.txt, fontSize: a.sp(16), fontWeight: FontWeight.bold)),
                          Text('Yuval Noah Harari', style: TextStyle(color: c.sub, fontSize: a.sp(13))),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: 0.45,
                              backgroundColor: c.brd,
                              color: const Color(0xFFE65100),
                              minHeight: 4,
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(width: 16),
                      Semantics(
                        button: true,
                        label: 'Putar Sapiens',
                        child: GestureDetector(
                          onTap: () { _snack(context, 'Memutar Sapiens...'); HapticFeedback.lightImpact(); },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(color: Color(0xFFE65100), shape: BoxShape.circle),
                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),

              // Accessibility badges
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Semantics(
                  label: 'Semua earbook tersedia dengan caption dan transkrip bagi tunarungu',
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withAlpha(12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF4CAF50).withAlpha(40)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.accessibility_new_rounded, color: Color(0xFF4CAF50), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(
                        'Semua earbook tersedia dengan transkrip teks & mode isyarat',
                        style: TextStyle(color: c.txt, fontSize: a.sp(12), fontWeight: FontWeight.w600),
                      )),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 60),
            ]),
          ),
        ),
      ]),
    );
  }

  void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ));
  }
}

// ─── Action Button ─────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final AccessibilityProvider a;
  final A11yColors c;
  const _ActionBtn({required this.icon, required this.label, required this.color, required this.onTap, required this.a, required this.c});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label.replaceAll('\n', ' '),
      child: GestureDetector(
        onTap: onTap,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: color.withAlpha(30), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center,
              style: TextStyle(color: color, fontSize: a.sp(13), fontWeight: FontWeight.bold, height: 1.2)),
        ]),
      ),
    );
  }
}

// ─── Book Card ─────────────────────────────────────────────
class _BookCard extends StatelessWidget {
  final String title, author, duration;
  final Color coverColor;
  final A11yColors c;
  final AccessibilityProvider a;
  const _BookCard(this.title, this.author, this.duration, this.coverColor, {required this.c, required this.a});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title oleh $author. Durasi $duration',
      child: Container(
        width: 140,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: coverColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 4))],
              ),
              child: const Center(child: Icon(Icons.menu_book_rounded, color: Colors.white54, size: 40)),
            ),
          ),
          const SizedBox(height: 10),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c.txt, fontWeight: FontWeight.bold, fontSize: a.sp(14))),
          const SizedBox(height: 2),
          Text(author, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c.sub, fontSize: a.sp(12))),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.headphones_rounded, size: 12, color: c.sub),
            const SizedBox(width: 4),
            Text(duration, style: TextStyle(color: c.sub, fontSize: a.sp(11))),
          ]),
        ]),
      ),
    );
  }
}
