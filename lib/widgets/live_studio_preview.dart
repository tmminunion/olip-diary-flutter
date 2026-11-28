import 'dart:math';

import 'package:flutter/material.dart';

import '../models/studio_models.dart';

Color parseHexColor(String hex, {Color fallback = const Color(0xFF00E5FF)}) {
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

/// Live 9:16 animated preview canvas for Diary Motion Studio.
class DiaryLiveCanvas extends StatelessWidget {
  const DiaryLiveCanvas({
    super.key,
    required this.page,
    required this.paperStyle,
    required this.inkColorHex,
    required this.fontName,
    required this.progress, // 0.0 .. 1.0 within current page
    required this.pageIndex,
    required this.totalPages,
  });

  final DiaryPageItem page;
  final String paperStyle;
  final String inkColorHex;
  final String fontName;
  final double progress;
  final int pageIndex;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    final isDarkPaper = paperStyle == 'dark';
    final bgColors = switch (paperStyle) {
      'vintage' => const [Color(0xFFF6E7C8), Color(0xFFEAD2A4)],
      'dark' => const [Color(0xFF131726), Color(0xFF0B0E1A)],
      'grid' => const [Color(0xFFF8FAFC), Color(0xFFEFF6FF)],
      'spiral' => const [Color(0xFFFFFBF2), Color(0xFFF7EEDB)],
      _ => const [Color(0xFFFFFDF7), Color(0xFFF5EFE0)],
    };

    final inkColor = isDarkPaper
        ? const Color(0xFFE2E8F0)
        : parseHexColor(inkColorHex, fallback: const Color(0xFF1A368A));

    // Typewriter reveal in first 78% of page duration
    final revealFrac = (progress / 0.78).clamp(0.0, 1.0);
    final quote = page.quote;
    final visibleLen = (quote.length * revealFrac).round().clamp(0, quote.length);
    final shownQuote = quote.substring(0, visibleLen);
    final signOpacity = ((progress - 0.72) / 0.18).clamp(0.0, 1.0);

    return AspectRatio(
      aspectRatio: 9 / 16,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bgColors,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _PaperPatternPainter(paperStyle: paperStyle, isDark: isDarkPaper),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(paperStyle == 'spiral' ? 24 : 14, 16, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            page.dateText.isEmpty ? 'Hari Ini' : page.dateText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkColor.withValues(alpha: 0.8),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: inkColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${pageIndex + 1}/$totalPages',
                            style: TextStyle(color: inkColor, fontSize: 8.5, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                    Divider(color: inkColor.withValues(alpha: 0.25), height: 14),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Text(
                          shownQuote + (revealFrac < 0.99 ? '▌' : ''),
                          style: TextStyle(
                            color: inkColor,
                            fontSize: 11.5,
                            height: 1.55,
                            fontStyle: fontName == 'dancing' || fontName == 'caveat'
                                ? FontStyle.italic
                                : FontStyle.normal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: signOpacity,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Text(
                          page.signText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: inkColor.withValues(alpha: 0.85),
                            fontSize: 9.5,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 6,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '9:16 LIVE',
                    style: TextStyle(color: Color(0xFFFDE68A), fontSize: 7.5, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaperPatternPainter extends CustomPainter {
  const _PaperPatternPainter({required this.paperStyle, required this.isDark});
  final String paperStyle;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF64748B)).withValues(alpha: 0.14)
      ..strokeWidth = 0.8;

    if (paperStyle == 'grid') {
      for (double x = 0; x < size.width; x += 14) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
      }
      for (double y = 0; y < size.height; y += 14) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      }
    } else {
      for (double y = 36; y < size.height; y += 18) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      }
    }

    if (paperStyle == 'spiral') {
      final ringPaint = Paint()..color = const Color(0xFF94A3B8);
      for (double y = 16; y < size.height - 12; y += 18) {
        canvas.drawCircle(Offset(10, y), 3.2, Paint()..color = const Color(0xFF1E293B));
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(2, y - 1.5, 9, 3), const Radius.circular(2)),
          ringPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperPatternPainter oldDelegate) =>
      oldDelegate.paperStyle != paperStyle || oldDelegate.isDark != isDark;
}

/// Live 9:16 animated preview canvas for Olip Remotion Studio.
class OlipLiveCanvas extends StatelessWidget {
  const OlipLiveCanvas({
    super.key,
    required this.scene,
    required this.sceneProgress, // 0.0 .. 1.0
    required this.sceneIndex,
    required this.totalScenes,
  });

  final OlipSceneItem scene;
  final double sceneProgress;
  final int sceneIndex;
  final int totalScenes;

  @override
  Widget build(BuildContext context) {
    final accent = parseHexColor(scene.themeColor);
    final intro = (sceneProgress / 0.22).clamp(0.0, 1.0);
    final outro = ((1.0 - sceneProgress) / 0.12).clamp(0.0, 1.0);
    final opacity = min(intro, outro);

    return AspectRatio(
      aspectRatio: 9 / 16,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _bgForType(scene.sceneType, accent),
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.65), width: 1.6),
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: 0.24), blurRadius: 22),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Ambient animated glow orb
              Positioned(
                top: -20 + sin(sceneProgress * pi * 2) * 18,
                right: -25 + cos(sceneProgress * pi * 2) * 14,
                child: Container(
                  width: 95,
                  height: 95,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.22),
                  ),
                ),
              ),
              Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, (1.0 - intro) * 16),
                  child: _buildTemplateBody(accent),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'S${sceneIndex + 1}/$totalScenes • ${scene.sceneType.toUpperCase()}',
                    style: TextStyle(color: accent, fontSize: 7.5, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Color> _bgForType(String type, Color accent) {
    if (type == 'diary_paper' || type == 'spiral_notebook') {
      return const [Color(0xFF2B2118), Color(0xFF17120E)];
    }
    if (type == 'breaking_news') {
      return const [Color(0xFF2E0B12), Color(0xFF0E0816)];
    }
    if (type == 'wa_chat') {
      return const [Color(0xFF0B1F19), Color(0xFF071310)];
    }
    return [Color.lerp(const Color(0xFF0A0E22), accent, 0.18)!, const Color(0xFF070A16)];
  }

  Widget _buildTemplateBody(Color accent) {
    final type = scene.sceneType;
    final reveal = (sceneProgress / 0.72).clamp(0.0, 1.0);

    if (type == 'code') {
      final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 32, 10, 14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1120).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _dot(const Color(0xFFEF4444)),
                  const SizedBox(width: 4),
                  _dot(const Color(0xFFFACC15)),
                  const SizedBox(width: 4),
                  _dot(const Color(0xFF22C55E)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(scene.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 8.5, fontFamily: 'monospace')),
                  ),
                ],
              ),
              const Divider(color: Colors.white12, height: 12),
              Text(
                '${scene.content.substring(0, len)}_',
                style: TextStyle(color: accent, fontSize: 9.5, fontFamily: 'monospace', height: 1.45),
              ),
            ],
          ),
        ),
      );
    }

    if (type == 'breaking_news') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 34, 10, 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(4)),
              child: const Text('LIVE BREAKING', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 6),
            Text(scene.title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.7), border: Border(left: BorderSide(color: accent, width: 3))),
              child: Text(scene.content, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 9.5, height: 1.35)),
            ),
          ],
        ),
      );
    }

    if (type == 'wa_chat') {
      final lines = scene.content.split('\n').where((l) => l.trim().isNotEmpty).toList();
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 32, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(scene.title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (int i = 0; i < visibleCount; i++)
              Align(
                alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: i.isEven ? const Color(0xFF1F2C34) : const Color(0xFF005C4B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(lines[i], style: const TextStyle(color: Colors.white, fontSize: 9.5)),
                ),
              ),
          ],
        ),
      );
    }

    if (type == 'checklist_todo' || type == 'top_list') {
      final lines = scene.content.split('\n').where((l) => l.trim().isNotEmpty).toList();
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 34, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(scene.title, style: TextStyle(color: accent, fontSize: 12.5, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            for (int i = 0; i < visibleCount; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(type == 'checklist_todo' ? Icons.check_circle_rounded : Icons.bolt_rounded, color: accent, size: 12),
                    const SizedBox(width: 6),
                    Expanded(child: Text(lines[i], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700))),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    // Default: quote_minimal, neon_sign, cinematic_title, diary_paper, etc.
    final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 34, 14, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            scene.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: type == 'neon_sign' ? accent : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              shadows: [Shadow(color: accent.withValues(alpha: 0.7), blurRadius: 12)],
            ),
          ),
          if (scene.subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(scene.subtitle, textAlign: TextAlign.center, style: TextStyle(color: accent.withValues(alpha: 0.85), fontSize: 9, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 10),
          Text(
            scene.content.substring(0, len),
            textAlign: TextAlign.center,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}
