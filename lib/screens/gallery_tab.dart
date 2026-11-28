import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';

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
          SnackBar(content: Text('Gagal unduh/share: $e'), backgroundColor: Colors.redAccent),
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
          const SnackBar(content: Text('Terkirim ke Telegram!'), backgroundColor: Color(0xFF059669)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal kirim Telegram: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.history.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada hasil render.\nMulai render video di tab Diary Studio atau Olip Studio!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 14, height: 1.5),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: widget.history.length,
        itemBuilder: (_, idx) {
          final rec = widget.history[idx];
          final busy = _busyId == rec.id;
          final isDiary = rec.source == 'diary';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF121629),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (isDiary ? const Color(0xFFF59E0B) : const Color(0xFF00E5FF)).withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (isDiary ? const Color(0xFFF59E0B) : const Color(0xFF00E5FF)).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isDiary ? 'DIARY' : 'OLIP REMOTION',
                        style: TextStyle(
                          color: isDiary ? const Color(0xFFF59E0B) : const Color(0xFF00E5FF),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(rec.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                    IconButton(
                      onPressed: () async {
                        await _service.deleteHistoryRecord(rec.id);
                        await widget.onRefresh();
                      },
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38, size: 20),
                    ),
                  ],
                ),
                if (rec.engine != null)
                  Text(rec.engine!, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E293B), foregroundColor: Colors.white),
                        onPressed: busy ? null : () => _playVideo(rec),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('Putar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black),
                        onPressed: busy ? null : () => _downloadAndShare(rec),
                        icon: busy
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                            : const Icon(Icons.share_rounded, size: 17),
                        label: const Text('Share', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Kirim ke Telegram',
                      onPressed: busy ? null : () => _sendTelegram(rec),
                      icon: const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.record.title, style: const TextStyle(fontSize: 15)),
      ),
      body: Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Gagal memutar video:\n$_error', textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
              )
            : _controller == null
                ? const CircularProgressIndicator(color: Color(0xFF00E5FF))
                : AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: VideoPlayer(_controller!),
                  ),
      ),
    );
  }
}
