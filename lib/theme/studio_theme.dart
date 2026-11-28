import 'package:flutter/material.dart';

/// Corporate Modern + TikTok Studio Editor visual design tokens.
class StudioTheme {
  StudioTheme._();

  // Surfaces
  static const Color bgCanvas = Color(0xFF090B10);
  static const Color bgSurface = Color(0xFF10141D);
  static const Color bgCard = Color(0xFF161C28);
  static const Color bgElevated = Color(0xFF1D2433);
  static const Color bgGlass = Color(0xBD0D111A);

  // Borders
  static const Color borderSubtle = Color(0xFF232B3D);
  static const Color borderActive = Color(0xFF3B82F6);

  // Accents
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color renderCta = Color(0xFFFE2C55);
  static const Color renderCtaDark = Color(0xFFE11D48);
  static const Color diaryGold = Color(0xFFF59E0B);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  // Text
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static ThemeData buildTheme() {
    return ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: bgCanvas,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: primaryLight,
        surface: bgSurface,
        error: danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgSurface,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgCard,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
        hintStyle: const TextStyle(color: textMuted, fontSize: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryLight, width: 1.4),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// TikTok-style translucent floating vertical rail button on the 9:16 stage.
class StudioRailButton extends StatelessWidget {
  const StudioRailButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.accentColor = StudioTheme.primaryLight,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: active
                    ? accentColor.withValues(alpha: 0.24)
                    : StudioTheme.bgGlass,
                shape: BoxShape.circle,
                border: Border.all(
                  color: active
                      ? accentColor
                      : Colors.white.withValues(alpha: 0.16),
                  width: active ? 1.5 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 18,
                color: active ? accentColor : StudioTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: active ? accentColor : Colors.white.withValues(alpha: 0.88),
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                shadows: const [
                  Shadow(color: Colors.black87, blurRadius: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Crisp primary Render button styled in modern corporate + TikTok action aesthetic.
class StudioRenderButton extends StatelessWidget {
  const StudioRenderButton({
    super.key,
    required this.rendering,
    required this.onPressed,
  });

  final bool rendering;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: rendering ? null : onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: rendering
                  ? const [Color(0xFF475569), Color(0xFF334155)]
                  : const [StudioTheme.renderCta, StudioTheme.renderCtaDark],
            ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: rendering
                ? null
                : [
                    BoxShadow(
                      color: StudioTheme.renderCta.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (rendering)
                const SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                const Icon(Icons.movie_creation_rounded, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                rendering ? 'Merender...' : 'Render',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
