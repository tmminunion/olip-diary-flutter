import 'dart:math';

import 'package:flutter/material.dart';

import '../models/studio_models.dart';

Color parseHexColor(String hex, {Color fallback = const Color(0xFF3B82F6)}) {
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
      'dark' => const [Color(0xFF141824), Color(0xFF0C0F18)],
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
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14.8),
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 225,
              height: 400,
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
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: inkColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${pageIndex + 1}/$totalPages',
                            style: TextStyle(color: inkColor, fontSize: 8.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    Divider(color: inkColor.withValues(alpha: 0.22), height: 14),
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
            ],
          ),
        ),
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

/// Live 9:16 animated preview canvas for Olip Video Studio.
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
    final intro = (sceneProgress / 0.2).clamp(0.0, 1.0);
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
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14.8),
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 225,
              height: 400,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Subtle ambient motion orb
              Positioned(
                top: -20 + sin(sceneProgress * pi * 2) * 16,
                right: -25 + cos(sceneProgress * pi * 2) * 12,
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.2),
                  ),
                ),
              ),
              Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, (1.0 - intro) * 14),
                  child: _buildTemplateBody(accent),
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    'S${sceneIndex + 1}/$totalScenes',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
        ),
      ),
    );
  }

  List<Color> _bgForType(String type, Color accent) {
    if (type == 'diary_paper' || type == 'spiral_notebook') {
      return const [Color(0xFF282018), Color(0xFF14100C)];
    }
    if (type == 'breaking_news') {
      return const [Color(0xFF2C0B12), Color(0xFF0E0914)];
    }
    if (type == 'wa_chat') {
      return const [Color(0xFF0C1E19), Color(0xFF07120F)];
    }
    if (type == 'receipt_struk') {
      return const [Color(0xFF151923), Color(0xFF0B0E14)];
    }
    if (type == 'hud_scanner') {
      return const [Color(0xFF061621), Color(0xFF040B12)];
    }
    return [Color.lerp(const Color(0xFF0E1320), accent, 0.16)!, const Color(0xFF090C14)];
  }

  Widget _buildTemplateBody(Color accent) {
    final type = scene.sceneType;
    final reveal = (sceneProgress / 0.72).clamp(0.0, 1.0);
    final lines = scene.content.split('\n').where((l) => l.trim().isNotEmpty).toList();

    if (type == 'stat_counter') {
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                scene.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: accent, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.6),
              ),
            ),
            const SizedBox(height: 10),
            for (int i = 0; i < visibleCount; i++)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Text(
                  lines[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              ),
          ],
        ),
      );
    }

    if (type == 'before_after') {
      final before = lines.isNotEmpty ? lines.first : 'Sebelum';
      final after = lines.length > 1 ? lines[1] : 'Sesudah';
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 24, 10, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              scene.title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BEFORE', style: TextStyle(color: Color(0xFFFCA5A5), fontSize: 7.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(before, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Opacity(
              opacity: (reveal * 1.4).clamp(0.0, 1.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: accent.withValues(alpha: 0.65)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AFTER', style: TextStyle(color: accent, fontSize: 7.5, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(after, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (type == 'poll_versus') {
      final optA = lines.isNotEmpty ? lines.first : 'Opsi A';
      final optB = lines.length > 1 ? lines[1] : 'Opsi B';
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 24, 10, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(scene.title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            _vsCard(optA, const Color(0xFF2563EB), reveal),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(99)),
                child: const Text('VS', style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900)),
              ),
            ),
            _vsCard(optB, const Color(0xFFFE2C55), reveal),
          ],
        ),
      );
    }

    if (type == 'receipt_struk') {
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 20),
        child: Center(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  scene.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF0F172A), fontSize: 9.5, fontFamily: 'monospace', fontWeight: FontWeight.w900),
                ),
                const Divider(color: Color(0xFF94A3B8), height: 10),
                for (int i = 0; i < visibleCount; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        lines[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF1E293B), fontSize: 8.5, fontFamily: 'monospace', fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                const Divider(color: Color(0xFF94A3B8), height: 10),
                const Text('THANK YOU', style: TextStyle(color: Color(0xFF64748B), fontSize: 7.5, fontFamily: 'monospace', fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      );
    }

    if (type == 'countdown_intro') {
      final numLeft = (3 - (sceneProgress * 3).floor()).clamp(1, 3);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accent, width: 2.5),
                color: accent.withValues(alpha: 0.14),
              ),
              child: Center(
                child: Text(
                  '$numLeft',
                  style: TextStyle(color: accent, fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(scene.title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text(scene.content, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
          ],
        ),
      );
    }

    if (type == 'timeline_story') {
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 26, 12, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(scene.title, style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            for (int i = 0; i < visibleCount; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(width: 8, height: 8, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                        if (i < visibleCount - 1)
                          Container(width: 1.5, height: 18, color: accent.withValues(alpha: 0.35)),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(lines[i], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    if (type == 'qna_card' || type == 'ai_prompt') {
      final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
      final isAi = type == 'ai_prompt';
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 24, 10, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: accent.withValues(alpha: 0.5)),
              ),
              child: Text(
                '${isAi ? 'AI' : 'Q'}: ${scene.title}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                scene.content.substring(0, len),
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 9.5, height: 1.4),
              ),
            ),
          ],
        ),
      );
    }

    if (type == 'hud_scanner') {
      final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 24, 10, 18),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.2),
            borderRadius: BorderRadius.circular(8),
            color: accent.withValues(alpha: 0.06),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.radar_rounded, size: 12, color: accent),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      scene.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: accent, fontSize: 9, fontFamily: 'monospace', fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              Divider(color: accent.withValues(alpha: 0.3), height: 12),
              Text(
                scene.content.substring(0, len),
                style: const TextStyle(color: Colors.white, fontSize: 9, fontFamily: 'monospace', height: 1.5),
              ),
            ],
          ),
        ),
      );
    }

    if (type == 'glass_aurora') {
      final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 26, 10, 20),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(scene.title, textAlign: TextAlign.center, style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  scene.content.substring(0, len),
                  textAlign: TextAlign.center,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 9.5, height: 1.45),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (type == 'lyric_karaoke') {
      final activeLine = lines.isEmpty ? 0 : (sceneProgress * lines.length).floor().clamp(0, lines.length - 1);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 26, 12, 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(scene.title, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (int i = 0; i < lines.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  lines[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: i == activeLine ? Colors.white : Colors.white38,
                    fontSize: i == activeLine ? 11.5 : 9.5,
                    fontWeight: i == activeLine ? FontWeight.w900 : FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (type == 'code') {
      final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 26, 10, 18),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1120).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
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
                    child: Text(
                      scene.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 8.5, fontFamily: 'monospace'),
                    ),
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
        padding: const EdgeInsets.fromLTRB(10, 28, 10, 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'LIVE BREAKING',
                style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              scene.title,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                border: Border(left: BorderSide(color: accent, width: 3)),
              ),
              child: Text(
                scene.content,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 9.5, height: 1.35),
              ),
            ),
          ],
        ),
      );
    }

    if (type == 'wa_chat' || type == 'chat_dm') {
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      final isDm = type == 'chat_dm';
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 26, 10, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              scene.title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < visibleCount; i++)
              Align(
                alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: i.isEven
                        ? const Color(0xFF1F2C34)
                        : (isDm ? accent : const Color(0xFF005C4B)),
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
      final visibleCount = max(1, (lines.length * reveal).ceil()).clamp(0, lines.length);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 26, 12, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(scene.title, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w900)),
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
                    Icon(
                      type == 'checklist_todo' ? Icons.check_circle_rounded : Icons.bolt_rounded,
                      color: accent,
                      size: 12,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        lines[i],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    final len = (scene.content.length * reveal).round().clamp(0, scene.content.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 26, 14, 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            scene.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: type == 'neon_sign' ? accent : Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              shadows: [Shadow(color: accent.withValues(alpha: 0.6), blurRadius: 10)],
            ),
          ),
          if (scene.subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              scene.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: accent.withValues(alpha: 0.9), fontSize: 9, fontWeight: FontWeight.w700),
            ),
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

  Widget _vsCard(String text, Color color, double reveal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18 + reveal * 0.1),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _dot(Color c) => Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}
