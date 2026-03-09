import 'dart:math' as math;
import 'package:flutter/material.dart';

enum SkPaletteId { navy, classic, cirebon }

/// Ekstensi warna semantik Sepurku bertema Cirebon Heritage Modern.
@immutable
class SkColors extends ThemeExtension<SkColors> {
  const SkColors({
    required this.primary,
    required this.primaryTeal,
    required this.primarySoft,
    required this.accent,
    required this.gold,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.badgeAmberBg,
    required this.badgeAmberFg,
    required this.badgeRoseBg,
    required this.badgeRoseFg,
    required this.badgeGreenBg,
    required this.badgeGreenFg,
    required this.isDark,
  });

  final Color primary;
  final Color primaryTeal;
  final Color primarySoft;
  final Color accent;
  final Color gold;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color badgeAmberBg;
  final Color badgeAmberFg;
  final Color badgeRoseBg;
  final Color badgeRoseFg;
  final Color badgeGreenBg;
  final Color badgeGreenFg;
  final bool isDark;

  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [primary, primaryTeal],
      );

  List<BoxShadow> get cardShadow => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ]
      : [
          BoxShadow(
            color: primary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ];

  static SkColors of(BuildContext context) =>
      Theme.of(context).extension<SkColors>() ?? light(SkPaletteId.navy);

  static (Color primary, Color teal, Color accent, Color gold, Color softLight, Color softDark) paletteSeeds(
      SkPaletteId id) {
    switch (id) {
      case SkPaletteId.navy:
        return (
          const Color(0xFF102A54),
          const Color(0xFF0E5E6F),
          const Color(0xFFC92A2A),
          const Color(0xFFD97706),
          const Color(0xFFE7F0FA),
          const Color(0xFF19304E),
        );
      case SkPaletteId.classic:
        return (
          const Color(0xFF0E5AD8),
          const Color(0xFF0891B2),
          const Color(0xFFD9383A),
          const Color(0xFFEAB308),
          const Color(0xFFE6F0FF),
          const Color(0xFF1A325C),
        );
      case SkPaletteId.cirebon:
        return (
          const Color(0xFF0C543A),
          const Color(0xFF157A6E),
          const Color(0xFFC2410C),
          const Color(0xFFD97706),
          const Color(0xFFE5F4ED),
          const Color(0xFF15382B),
        );
    }
  }

  static SkColors light(SkPaletteId id) {
    final (primary, teal, accent, gold, softLight, _) = paletteSeeds(id);
    return SkColors(
      primary: primary,
      primaryTeal: teal,
      primarySoft: softLight,
      accent: accent,
      gold: gold,
      bg: const Color(0xFFF2F6FA),
      surface: Colors.white,
      surfaceAlt: const Color(0xFFEAEFF6),
      border: const Color(0xFFDCE4EF),
      textPrimary: const Color(0xFF0F1D33),
      textSecondary: const Color(0xFF5A687F),
      badgeAmberBg: const Color(0xFFFEF3C7),
      badgeAmberFg: const Color(0xFF92400E),
      badgeRoseBg: const Color(0xFFFEE2E2),
      badgeRoseFg: const Color(0xFFB91C1C),
      badgeGreenBg: const Color(0xFFD1FAE5),
      badgeGreenFg: const Color(0xFF065F46),
      isDark: false,
    );
  }

  static SkColors dark(SkPaletteId id) {
    final (primary, teal, accent, gold, _, softDark) = paletteSeeds(id);
    final brightPrimary = id == SkPaletteId.cirebon
        ? const Color(0xFF4ADE80)
        : Color.lerp(primary, const Color(0xFF7BB8FF), 0.68)!;
    final brightTeal = Color.lerp(teal, const Color(0xFF2DD4BF), 0.35)!;
    return SkColors(
      primary: brightPrimary,
      primaryTeal: brightTeal,
      primarySoft: softDark,
      accent: Color.lerp(accent, Colors.white, 0.20)!,
      gold: Color.lerp(gold, Colors.white, 0.25)!,
      bg: const Color(0xFF0A111D),
      surface: const Color(0xFF121C2E),
      surfaceAlt: const Color(0xFF1A2740),
      border: const Color(0xFF243451),
      textPrimary: const Color(0xFFF1F5FB),
      textSecondary: const Color(0xFF9AA8BE),
      badgeAmberBg: const Color(0xFF3A2C12),
      badgeAmberFg: const Color(0xFFF8C663),
      badgeRoseBg: const Color(0xFF3E181E),
      badgeRoseFg: const Color(0xFFF68787),
      badgeGreenBg: const Color(0xFF103727),
      badgeGreenFg: const Color(0xFF5CE09B),
      isDark: true,
    );
  }

  @override
  SkColors copyWith({
    Color? primary,
    Color? primaryTeal,
    Color? primarySoft,
    Color? accent,
    Color? gold,
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? badgeAmberBg,
    Color? badgeAmberFg,
    Color? badgeRoseBg,
    Color? badgeRoseFg,
    Color? badgeGreenBg,
    Color? badgeGreenFg,
    bool? isDark,
  }) {
    return SkColors(
      primary: primary ?? this.primary,
      primaryTeal: primaryTeal ?? this.primaryTeal,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      gold: gold ?? this.gold,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      badgeAmberBg: badgeAmberBg ?? this.badgeAmberBg,
      badgeAmberFg: badgeAmberFg ?? this.badgeAmberFg,
      badgeRoseBg: badgeRoseBg ?? this.badgeRoseBg,
      badgeRoseFg: badgeRoseFg ?? this.badgeRoseFg,
      badgeGreenBg: badgeGreenBg ?? this.badgeGreenBg,
      badgeGreenFg: badgeGreenFg ?? this.badgeGreenFg,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  SkColors lerp(ThemeExtension<SkColors>? other, double t) {
    if (other is! SkColors) return this;
    return SkColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryTeal: Color.lerp(primaryTeal, other.primaryTeal, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      badgeAmberBg: Color.lerp(badgeAmberBg, other.badgeAmberBg, t)!,
      badgeAmberFg: Color.lerp(badgeAmberFg, other.badgeAmberFg, t)!,
      badgeRoseBg: Color.lerp(badgeRoseBg, other.badgeRoseBg, t)!,
      badgeRoseFg: Color.lerp(badgeRoseFg, other.badgeRoseFg, t)!,
      badgeGreenBg: Color.lerp(badgeGreenBg, other.badgeGreenBg, t)!,
      badgeGreenFg: Color.lerp(badgeGreenFg, other.badgeGreenFg, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

class SkTheme {
  static ThemeData build(SkPaletteId id, Brightness brightness) {
    final c = brightness == Brightness.dark ? SkColors.dark(id) : SkColors.light(id);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: c.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
        primary: c.primary,
        secondary: c.primaryTeal,
        surface: c.surface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: c.textPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      extensions: [c],
    );
  }
}

/// Ornamen gelombang awan Mega Mendung khas Cirebon beropasitas halus.
class MegaMendungAccentPainter extends CustomPainter {
  const MegaMendungAccentPainter({required this.color, this.opacity = 0.08});
  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;

    for (var layer = 0; layer < 3; layer++) {
      final dy = layer * 11.0;
      final path = Path()
        ..moveTo(size.width * 0.36, size.height * 0.94 - dy)
        ..cubicTo(
          size.width * 0.48,
          size.height * 0.56 - dy,
          size.width * 0.66,
          size.height * 0.78 - dy,
          size.width * 0.75,
          size.height * 0.42 - dy,
        )
        ..cubicTo(
          size.width * 0.82,
          size.height * 0.18 - dy,
          size.width * 0.95,
          size.height * 0.32 - dy,
          size.width * 1.05,
          size.height * 0.12 - dy,
        );
      canvas.drawPath(path, stroke);

      final cx = size.width * (0.87 - layer * 0.05);
      final cy = size.height * (0.28 + layer * 0.09);
      final spiral = Path();
      for (var i = 0; i <= 20; i++) {
        final t = i / 20.0 * math.pi * 2.2;
        final r = 2.0 + i * 0.42;
        final px = cx + math.cos(t) * r;
        final py = cy + math.sin(t) * r;
        if (i == 0) {
          spiral.moveTo(px, py);
        } else {
          spiral.lineTo(px, py);
        }
      }
      canvas.drawPath(spiral, stroke..strokeWidth = 1.35);
    }

    // Garis rel ganda tipis di bagian bawah kanan sebagai aksen kereta Cirebon.
    final rail = Paint()
      ..color = color.withValues(alpha: opacity * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawLine(
      Offset(0, size.height - 6),
      Offset(size.width, size.height - 6),
      rail,
    );
  }

  @override
  bool shouldRepaint(covariant MegaMendungAccentPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}
