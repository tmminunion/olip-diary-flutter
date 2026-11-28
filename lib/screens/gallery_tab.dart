import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';
import '../theme/studio_theme.dart';

class GalleryTab extends StatefulWidget {
  const GalleryTab({super.key, required this.history, required this.onRefresh});
  final List<RenderedVideoRecord> history;
  final Future<void> Function() onRefresh;

  @override
  State<GalleryTab> createState() => _GalleryTabState();
}

class _GalleryTabState extends State<GalleryTab> {
  final _service = CloudRenderService.instance;
  String? _busyId;
  String _filter = 'all'; // 'all' | 'diary' | 'olip'

  Future<void> _playVideo(RenderedVideoRecord rec) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _VideoPreviewScreen(record: rec),
      ),
    );
  }

  Future<void> _downloadAndShare(RenderedVideoRecord rec) async {
    setState(() => _busyId = rec.id);
    try {
      String path = rec.localPath ?? '';
      if (path.isEmpty || !await File(path).exists()) {
        path = await _service.downloadVideoToLocal(rec);
        await widget.onRefresh();
      }
      await Share.shareXFiles([XFile(path, mimeType: 'video/mp4')], text: rec.title);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal unduh/bagikan: $e'), backgroundColor: StudioTheme.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _sendTelegram(RenderedVideoRecord rec) async {
    setState(() => _busyId = rec.id);
    try {
      await _service.sendToTelegram(relativePath: rec.relativePath, caption: rec.title);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Terkirim ke Telegram!'),
            backgroundColor: StudioTheme.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal kirim Telegram: $e'), backgroundColor: StudioTheme.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  String _cleanEngineLabel(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Render Engine';
    final cleaned = raw
        .replaceAll(RegExp(r'\s*\(?Cloud\s*Run\)?', caseSensitive: false), '')
        .trim();
    return cleaned.isEmpty ? 'Render Engine' : cleaned;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: StudioTheme.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: StudioTheme.borderSubtle),
                ),
                child: const Icon(
                  Icons.video_library_outlined,
                  color: StudioTheme.textMuted,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Belum Ada Hasil Render',
                style: TextStyle(
                  color: StudioTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Buat video di tab Diary atau Olip lalu tekan tombol Render untuk menyimpannya di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: StudioTheme.textSecondary,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final items = _filter == 'all'
        ? widget.history
        : widget.history.where((e) => e.source == _filter).toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          decoration: const BoxDecoration(
            color: StudioTheme.bgSurface,
            border: Border(bottom: BorderSide(color: StudioTheme.borderSubtle)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('all', 'Semua (${widget.history.length})'),
                      const SizedBox(width: 6),
                      _filterChip('diary', 'Diary'),
                      const SizedBox(width: 6),
                      _filterChip('olip', 'Olip'),
                    ],
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Muat ulang',
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18, color: StudioTheme.textSecondary),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada video pada kategori ini.',
                    style: TextStyle(color: StudioTheme.textMuted, fontSize: 12.5),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: widget.onRefresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                    itemCount: items.length,
                    itemBuilder: (_, idx) {
                      final rec = items[idx];
                      final busy = _busyId == rec.id;
                      final isDiary = rec.source == 'diary';
                      final accent = isDiary ? StudioTheme.diaryGold : StudioTheme.primaryLight;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: StudioTheme.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: StudioTheme.borderSubtle),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onTap: busy ? null : () => _playVideo(rec),
                              child: Container(
                                width: 56,
                                height: 92,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isDiary
                                        ? const [Color(0xFF332614), Color(0xFF1A140C)]
                                        : const [Color(0xFF132240), Color(0xFF0C1222)],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.5),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.play_arrow_rounded, color: accent, size: 18),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          isDiary ? 'DIARY' : 'OLIP',
                                          style: TextStyle(
                                            color: accent,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          rec.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: StudioTheme.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () async {
                                          await _service.deleteHistoryRecord(rec.id);
                                          await widget.onRefresh();
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.delete_outline_rounded,
                                            color: StudioTheme.textMuted,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _cleanEngineLabel(rec.engine),
                                    style: const TextStyle(
                                      color: StudioTheme.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: StudioTheme.textPrimary,
                                            side: const BorderSide(color: StudioTheme.borderSubtle),
                                            padding: const EdgeInsets.symmetric(vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(9),
                                            ),
                                          ),
                                          onPressed: busy ? null : () => _playVideo(rec),
                                          icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                          label: const Text(
                                            'Putar',
                                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: StudioTheme.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(9),
                                            ),
                                          ),
                                          onPressed: busy ? null : () => _downloadAndShare(rec),
                                          icon: busy
                                              ? const SizedBox(
                                                  width: 13,
                                                  height: 13,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Icon(Icons.share_rounded, size: 15),
                                          label: const Text(
                                            'Bagikan',
                                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      IconButton(
                                        tooltip: 'Kirim ke Telegram',
                                        style: IconButton.styleFrom(
                                          backgroundColor: StudioTheme.bgElevated,
                                          foregroundColor: StudioTheme.primaryLight,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(9),
                                            side: const BorderSide(color: StudioTheme.borderSubtle),
                                          ),
                                        ),
                                        onPressed: busy ? null : () => _sendTelegram(rec),
                                        icon: const Icon(Icons.send_rounded, size: 16),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String value, String label) {
    final sel = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: sel ? StudioTheme.primary : StudioTheme.bgCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: sel ? Colors.white : StudioTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _VideoPreviewScreen extends StatefulWidget {
  const _VideoPreviewScreen({required this.record});
  final RenderedVideoRecord record;

  @override
  State<_VideoPreviewScreen> createState() => _VideoPreviewScreenState();
}

class _VideoPreviewScreenState extends State<_VideoPreviewScreen> {
  VideoPlayerController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      final local = widget.record.localPath;
      final ctrl = (local != null && await File(local).exists())
          ? VideoPlayerController.file(File(local))
          : VideoPlayerController.networkUrl(Uri.parse(widget.record.remoteUrl));
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.play();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() => _controller = ctrl);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null) return;
    setState(() {
      if (c.value.isPlaying) {
        c.pause();
      } else {
        c.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.record.title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      body: Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Gagal memutar video:\n$_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: StudioTheme.danger),
                ),
              )
            : c == null
                ? const CircularProgressIndicator(color: StudioTheme.primaryLight)
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _togglePlay,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              AspectRatio(
                                aspectRatio: c.value.aspectRatio,
                                child: VideoPlayer(c),
                              ),
                              if (!c.value.isPlaying)
                                Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 36,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        child: VideoProgressIndicator(
                          c,
                          allowScrubbing: true,
                          colors: const VideoProgressColors(
                            playedColor: StudioTheme.renderCta,
                            bufferedColor: Colors.white24,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
