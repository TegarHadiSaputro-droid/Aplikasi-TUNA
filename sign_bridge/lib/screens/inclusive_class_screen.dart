import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/accessibility_bar.dart';

// ═══════════════════════════════════════════════════════════════════
// KELAS INKLUSI — Accessible Classroom for All Disabilities
// ═══════════════════════════════════════════════════════════════════

class InclusiveClassScreen extends StatefulWidget {
  final bool isDark;
  const InclusiveClassScreen({super.key, required this.isDark});
  @override
  State<InclusiveClassScreen> createState() => _InclusiveClassScreenState();
}

class _InclusiveClassScreenState extends State<InclusiveClassScreen>
    with TickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────
  bool _isDark = false;
  bool _highContrast = false;
  double _fontScale = 1.0;
  bool _focusMode = false; // distraction-free
  bool _voiceMode = false;
  String _activeDisability = 'Tunanetra'; // Tunanetra, Tunarungu, Daksa, Neurodiversitas
  int _selectedTab = 0; // 0=Tugas, 1=Materi, 2=Progres

  // Voice
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvail = false;
  bool _isDictating = false;
  String _dictatedText = '';
  bool _isTtsSpeaking = false;

  // Tasks (simulated backend)
  final List<Map<String, dynamic>> _tasks = [
    {
      'id': 1, 'subject': 'Bahasa Indonesia', 'task': 'Membuat Cerita Pendek',
      'desc': 'Tulis cerita pendek minimal 200 kata tentang pengalaman sehari-hari. Bisa dikirim sebagai teks atau rekaman suara.',
      'deadline': '2026-04-10 23:59', 'icon': Icons.menu_book_rounded,
      'color': Color(0xFFE65100), 'done': false, 'progress': 0.6,
      'formats': ['Teks', 'Suara', 'Video'],
      'timeExtension': false,
    },
    {
      'id': 2, 'subject': 'Matematika', 'task': 'Latihan Soal Aljabar Dasar',
      'desc': 'Kerjakan 10 soal aljabar. Jawab di kertas dan foto, atau ketik langsung, atau via suara.',
      'deadline': '2026-04-11 12:00', 'icon': Icons.calculate_rounded,
      'color': Color(0xFF7B1FA2), 'done': false, 'progress': 0.3,
      'formats': ['Teks', 'Foto', 'Suara'],
      'timeExtension': false,
    },
    {
      'id': 3, 'subject': 'IPA Terpadu', 'task': 'Observasi Lingkungan Sekitar',
      'desc': 'Amati 5 makhluk hidup di lingkunganmu. Dokumentasikan dengan foto, teks, atau rekaman suara.',
      'deadline': '2026-04-12 17:00', 'icon': Icons.biotech_rounded,
      'color': Color(0xFF2E7D32), 'done': true, 'progress': 1.0,
      'formats': ['Foto', 'Teks', 'Suara', 'Video'],
      'timeExtension': false,
    },
  ];

  // Materials
  final List<Map<String, dynamic>> _materials = [
    {
      'title': 'Bahasa Isyarat Dasar BISINDO',
      'type': 'Video + Teks + Isyarat',
      'category': 'Tunarungu',
      'catColor': Color(0xFF1565C0),
      'icon': Icons.sign_language_rounded,
      'hasCaption': true, 'hasTranscript': true, 'hasAltText': true,
    },
    {
      'title': 'Pengenalan Huruf Braille',
      'type': 'Audio + PDF + Braille',
      'category': 'Tunanetra',
      'catColor': Color(0xFFE65100),
      'icon': Icons.auto_stories_rounded,
      'hasCaption': false, 'hasTranscript': true, 'hasAltText': true,
    },
    {
      'title': 'Terapi Wicara Level 1',
      'type': 'Video + Audio + Teks',
      'category': 'Tunawicara',
      'catColor': Color(0xFF7B1FA2),
      'icon': Icons.record_voice_over_rounded,
      'hasCaption': true, 'hasTranscript': true, 'hasAltText': true,
    },
    {
      'title': 'Matematika Visual Dasar',
      'type': 'Video + Gambar + Teks Sederhana',
      'category': 'Neurodiversitas',
      'catColor': Color(0xFF00838F),
      'icon': Icons.psychology_rounded,
      'hasCaption': true, 'hasTranscript': true, 'hasAltText': true,
    },
  ];

  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _isDark = widget.isDark;
    _tabCtrl = TabController(length: 3, vsync: this);
    _tabCtrl.addListener(() {
      if (_tabCtrl.indexIsChanging) setState(() => _selectedTab = _tabCtrl.index);
    });
    _initVoice();
    // Sync from global provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final a = context.read<AccessibilityProvider>();
      setState(() {
        _highContrast = a.highContrast;
        _voiceMode = a.voiceMode;
        _focusMode = a.focusMode;
        _fontScale = a.fontScale;
        _activeDisability = a.disabilityMode;
      });
    });
  }

  Future<void> _initVoice() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.45);
    _tts.setCompletionHandler(() => _isTtsSpeaking = false);
    _speechAvail = await _speech.initialize();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────
  Future<void> _speak(String text) async {
    if (_isTtsSpeaking) await _tts.stop();
    _isTtsSpeaking = true;
    await _tts.speak(text);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ));
    if (_voiceMode) _speak(msg);
  }

  void _vibrate() => HapticFeedback.mediumImpact();

  // ── Colors ─────────────────────────────────────────────────
  Color get _bg => _highContrast
      ? Colors.black
      : _isDark ? const Color(0xFF0D1117) : const Color(0xFFF5F7FB);
  Color get _card => _highContrast
      ? const Color(0xFF1A1A1A)
      : _isDark ? const Color(0xFF161B22) : Colors.white;
  Color get _txt => _highContrast
      ? Colors.yellow
      : _isDark ? const Color(0xFFE6EDF3) : const Color(0xFF1A2540);
  Color get _sub => _highContrast
      ? const Color(0xFFCCCC00)
      : _isDark ? const Color(0xFF6B7A8A) : const Color(0xFF8899AA);
  Color get _brd => _highContrast
      ? Colors.yellow.withAlpha(80)
      : _isDark ? const Color(0xFF21262D) : const Color(0xFFE2E8F0);
  static const _primary = Color(0xFF1E88FF);

  double _sp(double s) => s * _fontScale;

  // ═════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(children: [
        _buildHeader(),
        if (!_focusMode) const AccessibilityBar(),
        _buildTabBar(),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildTasksTab(),
              _buildMaterialsTab(),
              _buildProgressTab(),
            ],
          ),
        ),
      ]),
      floatingActionButton: _buildFAB(),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // HEADER
  // ═════════════════════════════════════════════════════════════
  Widget _buildHeader() {
    return Semantics(
      header: true,
      label: 'Kelas Inklusi - Ruang belajar ramah disabilitas',
      child: Container(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 12, 16, 16),
        decoration: BoxDecoration(
          gradient: _highContrast
              ? null
              : const LinearGradient(colors: [Color(0xFF1565C0), _primary]),
          color: _highContrast ? Colors.black : null,
          border: _highContrast ? const Border(bottom: BorderSide(color: Colors.yellow, width: 2)) : null,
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
            Expanded(
              child: Text('Kelas Inklusi',
                  style: TextStyle(color: _highContrast ? Colors.yellow : Colors.white,
                      fontSize: _sp(20), fontWeight: FontWeight.w900)),
            ),
            // Settings gear
            Semantics(
              button: true,
              label: 'Pengaturan aksesibilitas',
              child: GestureDetector(
                onTap: () => _showAccessibilitySettings(),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(30),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.accessibility_new_rounded,
                      color: _highContrast ? Colors.yellow : Colors.white, size: 20),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text('Ruang belajar ramah disabilitas',
              style: TextStyle(color: Colors.white.withAlpha(_highContrast ? 255 : 180),
                  fontSize: _sp(12))),
        ]),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // ACCESSIBILITY BAR — quick toggles
  // ═════════════════════════════════════════════════════════════
  Widget _buildAccessibilityBar() {
    return Semantics(
      label: 'Bar aksesibilitas cepat',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: _isDark ? const Color(0xFF0A0F14) : const Color(0xFFE8F0FE),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(children: [
            _quickToggle(Icons.record_voice_over_rounded, 'Suara', _voiceMode, (v) {
              setState(() => _voiceMode = v);
              if (v) _speak('Mode suara diaktifkan');
              _snack('Mode Suara ${v ? "aktif" : "nonaktif"}');
            }),
            _quickToggle(Icons.contrast, 'Kontras', _highContrast, (v) {
              setState(() => _highContrast = v);
              _snack('Kontras tinggi ${v ? "aktif" : "nonaktif"}');
            }),
            _quickToggle(Icons.text_fields, 'Besar', _fontScale > 1.1, (v) {
              setState(() => _fontScale = v ? 1.3 : 1.0);
              _snack('Teks ${v ? "diperbesar" : "normal"}');
            }),
            _quickToggle(Icons.visibility_off_rounded, 'Fokus', _focusMode, (v) {
              setState(() => _focusMode = v);
              _snack('Mode fokus ${v ? "aktif — tampilan disederhanakan" : "nonaktif"}');
            }),
            _quickToggle(Icons.dark_mode_rounded, 'Gelap', _isDark, (v) {
              setState(() => _isDark = v);
            }),
          ]),
        ),
      ),
    );
  }

  Widget _quickToggle(IconData icon, String label, bool active, ValueChanged<bool> onChanged) {
    return Semantics(
      toggled: active,
      label: '$label ${active ? "aktif" : "nonaktif"}',
      child: GestureDetector(
        onTap: () { onChanged(!active); _vibrate(); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? _primary.withAlpha(30) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: active ? _primary : _brd, width: 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: active ? _primary : _sub),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(
                fontSize: _sp(11), fontWeight: FontWeight.w700,
                color: active ? _primary : _sub)),
          ]),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TAB BAR
  // ═════════════════════════════════════════════════════════════
  Widget _buildTabBar() {
    return Semantics(
      label: 'Navigasi tab: Tugas, Materi, Progres',
      child: Container(
        decoration: BoxDecoration(
          color: _card,
          border: Border(bottom: BorderSide(color: _brd, width: 1)),
        ),
        child: TabBar(
          controller: _tabCtrl,
          labelColor: _primary,
          unselectedLabelColor: _sub,
          indicatorColor: _primary,
          indicatorWeight: 3,
          labelStyle: TextStyle(fontSize: _sp(13), fontWeight: FontWeight.w700),
          unselectedLabelStyle: TextStyle(fontSize: _sp(13)),
          tabs: [
            Semantics(label: 'Tab tugas', child: const Tab(icon: Icon(Icons.assignment_rounded, size: 20), text: 'Tugas')),
            Semantics(label: 'Tab materi', child: const Tab(icon: Icon(Icons.library_books_rounded, size: 20), text: 'Materi')),
            Semantics(label: 'Tab progres', child: const Tab(icon: Icon(Icons.trending_up_rounded, size: 20), text: 'Progres')),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TAB 1: TUGAS — with time extension, multi-format, voice
  // ═════════════════════════════════════════════════════════════
  Widget _buildTasksTab() {
    final pending = _tasks.where((t) => !(t['done'] as bool)).toList();
    final done = _tasks.where((t) => t['done'] as bool).toList();

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        if (pending.isNotEmpty) ...[
          _sectionTitle('Tugas Aktif', '${pending.length} tugas'),
          ...pending.map((t) => _taskCard(t)),
        ],
        if (done.isNotEmpty) ...[
          const SizedBox(height: 16),
          _sectionTitle('Selesai', '${done.length} tugas'),
          ...done.map((t) => _taskCard(t)),
        ],
      ],
    );
  }

  Widget _taskCard(Map<String, dynamic> task) {
    final isDone = task['done'] as bool;
    final progress = task['progress'] as double;
    final color = task['color'] as Color;
    final formats = task['formats'] as List<String>;
    final hasExt = task['timeExtension'] as bool;

    return Semantics(
      label: '${task['subject']}: ${task['task']}. ${isDone ? "Selesai" : "Belum selesai, progres ${(progress * 100).toInt()} persen"}. Deadline: ${task['deadline']}',
      child: GestureDetector(
        onTap: () => _showTaskDetail(task),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDone ? _card.withAlpha(150) : _card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDone ? _brd : color.withAlpha(60), width: 1.5),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: color.withAlpha(isDone ? 15 : 30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(task['icon'] as IconData, color: color.withAlpha(isDone ? 100 : 255), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(task['subject'] as String,
                    style: TextStyle(color: _txt, fontSize: _sp(14), fontWeight: FontWeight.w700,
                        decoration: isDone ? TextDecoration.lineThrough : null)),
                Text(task['task'] as String,
                    style: TextStyle(color: _sub, fontSize: _sp(12)),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
              if (isDone)
                Icon(Icons.check_circle_rounded, color: const Color(0xFF4CAF50), size: 22)
              else
                Icon(Icons.chevron_right_rounded, color: _sub, size: 20),
            ]),
            const SizedBox(height: 10),
            // Progress bar
            if (!isDone) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: _brd,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              const SizedBox(height: 8),
            ],
            // Bottom row: deadline + formats + time ext
            Row(children: [
              Icon(Icons.access_time_rounded, size: 13,
                  color: isDone ? const Color(0xFF4CAF50) : const Color(0xFFE53935)),
              const SizedBox(width: 4),
              Text(task['deadline'] as String,
                  style: TextStyle(
                      color: isDone ? const Color(0xFF4CAF50) : const Color(0xFFE53935),
                      fontSize: _sp(11), fontWeight: FontWeight.w600)),
              const Spacer(),
              // Format badges
              ...formats.map((f) => Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Semantics(
                  label: 'Format: $f',
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _primary.withAlpha(15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _primary.withAlpha(40)),
                    ),
                    child: Text(f, style: TextStyle(color: _primary, fontSize: _sp(9), fontWeight: FontWeight.w700)),
                  ),
                ),
              )),
              if (hasExt) ...[
                const SizedBox(width: 4),
                Semantics(
                  label: 'Waktu diperpanjang',
                  child: Tooltip(
                    message: 'Waktu diperpanjang',
                    child: Icon(Icons.timer_rounded, size: 14, color: const Color(0xFFFF8C42)),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TAB 2: MATERI — multi-format with accessibility badges
  // ═════════════════════════════════════════════════════════════
  Widget _buildMaterialsTab() {
    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Info card about multi-format
        Semantics(
          label: 'Semua materi tersedia dalam berbagai format: Video, Audio, Teks, dan Isyarat',
          child: Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withAlpha(15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF4CAF50).withAlpha(40)),
            ),
            child: Row(children: [
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFF4CAF50), size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(
                'Semua materi tersedia multi-format: Video, Audio, Teks, dan Isyarat.',
                style: TextStyle(color: _txt, fontSize: _sp(12), fontWeight: FontWeight.w600),
              )),
            ]),
          ),
        ),
        ..._materials.map((m) => _materialCard(m)),
      ],
    );
  }

  Widget _materialCard(Map<String, dynamic> mat) {
    final catColor = mat['catColor'] as Color;
    return Semantics(
      label: '${mat['title']}. Kategori: ${mat['category']}. Format: ${mat['type']}. '
          '${mat['hasCaption'] == true ? "Ada caption." : ""} '
          '${mat['hasTranscript'] == true ? "Ada transkrip." : ""} '
          '${mat['hasAltText'] == true ? "Ada deskripsi gambar." : ""}',
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _brd, width: 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: catColor.withAlpha(25),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(mat['icon'] as IconData, color: catColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: catColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(mat['category'] as String,
                    style: TextStyle(color: catColor, fontSize: _sp(10), fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              Text(mat['title'] as String,
                  style: TextStyle(color: _txt, fontSize: _sp(14), fontWeight: FontWeight.w700)),
            ])),
          ]),
          const SizedBox(height: 10),
          // Format info
          Text(mat['type'] as String,
              style: TextStyle(color: _sub, fontSize: _sp(11))),
          const SizedBox(height: 8),
          // Accessibility badges
          Row(children: [
            if (mat['hasCaption'] == true)
              _accBadge(Icons.closed_caption_rounded, 'CC', 'Caption tersedia'),
            if (mat['hasTranscript'] == true)
              _accBadge(Icons.description_rounded, 'Transkrip', 'Transkrip tersedia'),
            if (mat['hasAltText'] == true)
              _accBadge(Icons.image_search_rounded, 'Alt-Text', 'Deskripsi gambar tersedia'),
            const Spacer(),
            Semantics(
              button: true,
              label: 'Buka materi ${mat['title']}',
              child: GestureDetector(
                onTap: () => _snack('Membuka: ${mat['title']}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Buka', style: TextStyle(
                      color: Colors.white, fontSize: _sp(12), fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _accBadge(IconData icon, String label, String semanticLabel) {
    return Semantics(
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withAlpha(15),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF4CAF50).withAlpha(40)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 12, color: const Color(0xFF4CAF50)),
            const SizedBox(width: 3),
            Text(label, style: TextStyle(
                color: const Color(0xFF4CAF50), fontSize: _sp(9), fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TAB 3: PROGRESS — visual checklist & tracker
  // ═════════════════════════════════════════════════════════════
  Widget _buildProgressTab() {
    final total = _tasks.length;
    final doneCount = _tasks.where((t) => t['done'] as bool).length;
    final pct = total > 0 ? doneCount / total : 0.0;

    return ListView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        // Overall progress card
        Semantics(
          label: 'Progres keseluruhan: $doneCount dari $total tugas selesai, ${(pct * 100).toInt()} persen',
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1565C0), _primary]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              Row(children: [
                SizedBox(
                  width: 64, height: 64,
                  child: Stack(alignment: Alignment.center, children: [
                    CircularProgressIndicator(
                      value: pct,
                      strokeWidth: 6,
                      backgroundColor: Colors.white.withAlpha(40),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                    Text('${(pct * 100).toInt()}%',
                        style: TextStyle(color: Colors.white, fontSize: _sp(16), fontWeight: FontWeight.w900)),
                  ]),
                ),
                const SizedBox(width: 20),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Progres Mingguan',
                      style: TextStyle(color: Colors.white, fontSize: _sp(16), fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('$doneCount dari $total tugas selesai',
                      style: TextStyle(color: Colors.white.withAlpha(180), fontSize: _sp(12))),
                ])),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        // Visual checklist
        _sectionTitle('Checklist Tugas', ''),
        ..._tasks.map((t) {
          final isDone = t['done'] as bool;
          return Semantics(
            label: '${t['subject']}: ${t['task']}. ${isDone ? "Selesai" : "Belum selesai"}',
            child: GestureDetector(
              onTap: () {
                setState(() => t['done'] = !isDone);
                _vibrate();
                if (!isDone) {
                  t['progress'] = 1.0;
                  _snack('${t['task']} ditandai selesai ✓');
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDone ? const Color(0xFF4CAF50).withAlpha(12) : _card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDone ? const Color(0xFF4CAF50).withAlpha(60) : _brd,
                    width: 1.5,
                  ),
                ),
                child: Row(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24, height: 24,
                    decoration: BoxDecoration(
                      color: isDone ? const Color(0xFF4CAF50) : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: isDone ? const Color(0xFF4CAF50) : _sub,
                        width: 2,
                      ),
                    ),
                    child: isDone
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t['subject'] as String,
                        style: TextStyle(color: _txt, fontSize: _sp(13), fontWeight: FontWeight.w700,
                            decoration: isDone ? TextDecoration.lineThrough : null)),
                    Text(t['task'] as String,
                        style: TextStyle(color: _sub, fontSize: _sp(11),
                            decoration: isDone ? TextDecoration.lineThrough : null)),
                  ])),
                  // Progress mini bar
                  SizedBox(
                    width: 40, height: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: t['progress'] as double,
                        backgroundColor: _brd,
                        valueColor: AlwaysStoppedAnimation(isDone ? const Color(0xFF4CAF50) : t['color'] as Color),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════
  // FLOATING ACTION BUTTON — context-aware
  // ═════════════════════════════════════════════════════════════
  Widget _buildFAB() {
    return Semantics(
      button: true,
      label: _selectedTab == 0
          ? 'Kumpulkan tugas. Bisa kirim teks, suara, atau foto'
          : _selectedTab == 1
              ? 'Cari materi'
              : 'Lihat laporan',
      child: FloatingActionButton.extended(
        onPressed: () {
          if (_selectedTab == 0) {
            _showSubmitSheet();
          } else if (_selectedTab == 1) {
            _snack('Pencarian materi segera hadir');
          } else {
            _snack('Laporan progres segera hadir');
          }
          _vibrate();
        },
        backgroundColor: _primary,
        icon: Icon(
          _selectedTab == 0
              ? Icons.upload_file_rounded
              : _selectedTab == 1
                  ? Icons.search_rounded
                  : Icons.assessment_rounded,
          color: Colors.white,
        ),
        label: Text(
          _selectedTab == 0
              ? 'Kumpulkan Tugas'
              : _selectedTab == 1
                  ? 'Cari Materi'
                  : 'Laporan',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // TASK DETAIL SHEET — with voice dictation, time extension
  // ═════════════════════════════════════════════════════════════
  void _showTaskDetail(Map<String, dynamic> task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: Container(
              width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: _sub.withAlpha(60), borderRadius: BorderRadius.circular(2)),
            )),
            // Title
            Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: (task['color'] as Color).withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(task['icon'] as IconData, color: task['color'] as Color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(task['subject'] as String,
                    style: TextStyle(color: _sub, fontSize: _sp(12), fontWeight: FontWeight.w600)),
                Text(task['task'] as String,
                    style: TextStyle(color: _txt, fontSize: _sp(17), fontWeight: FontWeight.w800)),
              ])),
            ]),
            const SizedBox(height: 16),

            // Description
            Semantics(
              label: 'Deskripsi tugas: ${task['desc']}',
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(task['desc'] as String,
                    style: TextStyle(color: _txt, fontSize: _sp(13), height: 1.5)),
              ),
            ),
            const SizedBox(height: 16),

            // Time extension toggle (Daksa feature)
            Semantics(
              label: 'Perpanjang waktu pengerjaan untuk siswa yang membutuhkan',
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF8C42).withAlpha(12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFF8C42).withAlpha(40)),
                ),
                child: Row(children: [
                  const Icon(Icons.timer_rounded, color: Color(0xFFFF8C42), size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Perpanjang Waktu',
                        style: TextStyle(color: _txt, fontSize: _sp(13), fontWeight: FontWeight.w700)),
                    Text('Tambah waktu untuk kebutuhan khusus',
                        style: TextStyle(color: _sub, fontSize: _sp(11))),
                  ])),
                  Switch.adaptive(
                    value: task['timeExtension'] as bool,
                    onChanged: (v) {
                      setState(() => task['timeExtension'] = v);
                      Navigator.pop(ctx);
                      _snack(v ? 'Waktu diperpanjang 2x' : 'Waktu normal');
                    },
                    activeColor: const Color(0xFFFF8C42),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),

            // Submit formats
            Text('Kirim Jawaban:', style: TextStyle(color: _txt, fontSize: _sp(14), fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: [
              _submitOption(Icons.edit_rounded, 'Ketik', () {
                Navigator.pop(ctx);
                _showSubmitSheet();
              }),
              const SizedBox(width: 10),
              _submitOption(Icons.mic_rounded, 'Dikte', () {
                Navigator.pop(ctx);
                _startDictation();
              }),
              const SizedBox(width: 10),
              _submitOption(Icons.camera_alt_rounded, 'Foto', () {
                Navigator.pop(ctx);
                _snack('Kamera tugas segera hadir');
              }),
              const SizedBox(width: 10),
              _submitOption(Icons.videocam_rounded, 'Video', () {
                Navigator.pop(ctx);
                _snack('Rekam video tugas segera hadir');
              }),
            ]),
          ],
        ),
      ),
    );
    if (_voiceMode) _speak('${task['subject']}: ${task['task']}. ${task['desc']}');
  }

  Widget _submitOption(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Kirim jawaban via $label',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: _primary.withAlpha(10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primary.withAlpha(40)),
            ),
            child: Column(children: [
              Icon(icon, color: _primary, size: 24),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(color: _primary, fontSize: _sp(11), fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════
  // SUBMIT SHEET — voice dictation for Daksa
  // ═════════════════════════════════════════════════════════════
  void _showSubmitSheet() {
    _dictatedText = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: _sub.withAlpha(60), borderRadius: BorderRadius.circular(2))),
            Text('Kirim Jawaban', style: TextStyle(color: _txt, fontSize: _sp(18), fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            // Text field
            Semantics(
              label: 'Ketik jawaban di sini, atau gunakan tombol mikrofon untuk dikte suara',
              child: TextField(
                maxLines: 5,
                style: TextStyle(color: _txt, fontSize: _sp(14)),
                decoration: InputDecoration(
                  hintText: 'Ketik jawaban atau gunakan dikte suara...',
                  hintStyle: TextStyle(color: _sub, fontSize: _sp(13)),
                  filled: true,
                  fillColor: _bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brd)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brd)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _primary, width: 2)),
                ),
                controller: TextEditingController(text: _dictatedText),
                onChanged: (v) => _dictatedText = v,
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              // Dictation button
              Semantics(
                button: true,
                label: _isDictating ? 'Berhenti dikte' : 'Mulai dikte suara',
                child: GestureDetector(
                  onTap: () {
                    if (_isDictating) {
                      _speech.stop();
                      setSheetState(() => _isDictating = false);
                    } else {
                      _startDictationInSheet(setSheetState);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: _isDictating ? const Color(0xFFE53935) : _primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_isDictating ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white, size: 24),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (_isDictating)
                Expanded(child: Text('🎙 Mendengarkan... bicara sekarang',
                    style: TextStyle(color: const Color(0xFFE53935), fontSize: _sp(12), fontWeight: FontWeight.w600)))
              else
                Expanded(child: Text('Ketuk mic untuk dikte suara',
                    style: TextStyle(color: _sub, fontSize: _sp(12)))),
              const SizedBox(width: 10),
              // Submit button
              Semantics(
                button: true,
                label: 'Kirim jawaban',
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _snack('Jawaban berhasil dikirim! ✓');
                    _vibrate();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: _primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('Kirim', style: TextStyle(
                        color: Colors.white, fontSize: _sp(14), fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  void _startDictation() {
    _dictatedText = '';
    _showSubmitSheet();
  }

  Future<void> _startDictationInSheet(StateSetter setSheetState) async {
    if (!_speechAvail) {
      _snack('Mikrofon tidak tersedia');
      return;
    }
    setSheetState(() => _isDictating = true);
    await _speech.listen(
      localeId: 'id_ID',
      listenFor: const Duration(seconds: 30),
      onResult: (result) {
        setSheetState(() {
          _dictatedText = result.recognizedWords;
          _isDictating = !result.finalResult;
        });
      },
    );
  }

  // ═════════════════════════════════════════════════════════════
  // ACCESSIBILITY SETTINGS DIALOG
  // ═════════════════════════════════════════════════════════════
  void _showAccessibilitySettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: _sub.withAlpha(60), borderRadius: BorderRadius.circular(2))),
            Text('Pengaturan Aksesibilitas',
                style: TextStyle(color: _txt, fontSize: _sp(18), fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            // Font scale slider
            Row(children: [
              Icon(Icons.text_fields, color: _primary, size: 20),
              const SizedBox(width: 10),
              Text('Ukuran Teks', style: TextStyle(color: _txt, fontSize: _sp(14), fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('${_fontScale.toStringAsFixed(1)}x', style: TextStyle(color: _primary, fontSize: _sp(13), fontWeight: FontWeight.w700)),
            ]),
            Semantics(
              label: 'Atur ukuran teks, saat ini ${_fontScale.toStringAsFixed(1)} kali',
              child: Slider(
                value: _fontScale,
                min: 0.8, max: 1.8, divisions: 10,
                activeColor: _primary,
                onChanged: (v) {
                  setSheetState(() => _fontScale = v);
                  setState(() => _fontScale = v);
                },
              ),
            ),
            const SizedBox(height: 8),
            // Disability mode selector
            Text('Mode Disabilitas', style: TextStyle(color: _txt, fontSize: _sp(14), fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _disabilityChip('Tunanetra', Icons.visibility_off_rounded, setSheetState),
              _disabilityChip('Tunarungu', Icons.hearing_disabled_rounded, setSheetState),
              _disabilityChip('Daksa', Icons.accessible_rounded, setSheetState),
              _disabilityChip('Neurodiversitas', Icons.psychology_rounded, setSheetState),
            ]),
            SizedBox(height: MediaQuery.of(ctx).padding.bottom + 10),
          ]),
        ),
      ),
    );
  }

  Widget _disabilityChip(String label, IconData icon, StateSetter setSheetState) {
    final active = _activeDisability == label;
    return Semantics(
      selected: active,
      label: 'Mode $label',
      child: GestureDetector(
        onTap: () {
          setSheetState(() => _activeDisability = label);
          setState(() {
            _activeDisability = label;
            // Auto-configure based on disability
            if (label == 'Tunanetra') {
              _voiceMode = true;
              _highContrast = true;
            } else if (label == 'Tunarungu') {
              _voiceMode = false;
              _highContrast = false;
            } else if (label == 'Daksa') {
              _voiceMode = true;
            } else if (label == 'Neurodiversitas') {
              _focusMode = true;
              _fontScale = 1.2;
            }
          });
          _vibrate();
          _snack('Mode $label diaktifkan');
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? _primary.withAlpha(20) : _bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? _primary : _brd, width: 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: active ? _primary : _sub),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(
                color: active ? _primary : _txt,
                fontSize: _sp(12), fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────
  Widget _sectionTitle(String title, String trailing) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Text(title, style: TextStyle(color: _txt, fontSize: _sp(16), fontWeight: FontWeight.w800)),
        const Spacer(),
        Text(trailing, style: TextStyle(color: _sub, fontSize: _sp(12))),
      ]),
    );
  }
}
