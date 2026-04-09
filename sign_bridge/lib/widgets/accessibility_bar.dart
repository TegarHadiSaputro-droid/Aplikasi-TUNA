import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';

/// ═══════════════════════════════════════════════════════════════
/// Reusable Accessibility Bar — Quick toggles for any screen.
/// Place below the header of any screen to give instant control.
/// ═══════════════════════════════════════════════════════════════
class AccessibilityBar extends StatelessWidget {
  final VoidCallback? onVoiceChanged;
  const AccessibilityBar({super.key, this.onVoiceChanged});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AccessibilityProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark || a.highContrast;
    final bgColor = a.highContrast
        ? Colors.black
        : isDark ? const Color(0xFF0A0F14) : const Color(0xFFE8F0FE);

    return Semantics(
      label: 'Bar aksesibilitas cepat',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        color: bgColor,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(children: [
            _Toggle(
              icon: Icons.record_voice_over_rounded, label: 'Suara',
              active: a.voiceMode,
              onTap: () {
                a.setVoiceMode(!a.voiceMode);
                onVoiceChanged?.call();
                HapticFeedback.lightImpact();
              },
              highContrast: a.highContrast,
            ),
            _Toggle(
              icon: Icons.contrast, label: 'Kontras',
              active: a.highContrast,
              onTap: () { a.setHighContrast(!a.highContrast); HapticFeedback.lightImpact(); },
              highContrast: a.highContrast,
            ),
            _Toggle(
              icon: Icons.text_fields, label: 'Besar',
              active: a.largeText,
              onTap: () { a.setLargeText(!a.largeText); HapticFeedback.lightImpact(); },
              highContrast: a.highContrast,
            ),
            _Toggle(
              icon: Icons.visibility_off_rounded, label: 'Fokus',
              active: a.focusMode,
              onTap: () { a.setFocusMode(!a.focusMode); HapticFeedback.lightImpact(); },
              highContrast: a.highContrast,
            ),
            _Toggle(
              icon: Icons.vibration_rounded, label: 'Getar',
              active: a.vibration,
              onTap: () { a.setVibration(!a.vibration); HapticFeedback.lightImpact(); },
              highContrast: a.highContrast,
            ),
          ]),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool highContrast;

  const _Toggle({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.highContrast,
  });

  static const _primary = Color(0xFF1E88FF);

  @override
  Widget build(BuildContext context) {
    final sub = highContrast
        ? const Color(0xFFCCCC00)
        : const Color(0xFF8899AA);
    final brd = highContrast
        ? Colors.yellow.withAlpha(80)
        : const Color(0xFFE2E8F0);

    return Semantics(
      toggled: active,
      label: '$label ${active ? "aktif" : "nonaktif"}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 7),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: active ? _primary.withAlpha(30) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: active ? _primary : brd, width: 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: active ? _primary : sub),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700,
              color: active ? _primary : sub,
            )),
          ]),
        ),
      ),
    );
  }
}

/// ═══════════════════════════════════════════════════════════════
/// Accessibility Color Helper — use in any screen
/// ═══════════════════════════════════════════════════════════════
class A11yColors {
  final bool isDark;
  final bool highContrast;
  const A11yColors({required this.isDark, required this.highContrast});

  Color get bg => highContrast ? Colors.black : isDark ? const Color(0xFF0D1117) : const Color(0xFFF5F7FB);
  Color get card => highContrast ? const Color(0xFF1A1A1A) : isDark ? const Color(0xFF161B22) : Colors.white;
  Color get txt => highContrast ? Colors.yellow : isDark ? const Color(0xFFE6EDF3) : const Color(0xFF1A2540);
  Color get sub => highContrast ? const Color(0xFFCCCC00) : isDark ? const Color(0xFF6B7A8A) : const Color(0xFF8899AA);
  Color get brd => highContrast ? Colors.yellow.withAlpha(80) : isDark ? const Color(0xFF21262D) : const Color(0xFFE2E8F0);
  static const primary = Color(0xFF1E88FF);
}
