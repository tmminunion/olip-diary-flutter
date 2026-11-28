import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';

class DiaryStudioTab extends StatefulWidget {
  const DiaryStudioTab({super.key, required this.onVideoRendered});
  final ValueChanged<RenderedVideoRecord> onVideoRendered;

  @override
  State<DiaryStudioTab> createState() => _DiaryStudioTabState();
}

class _DiaryStudioTabState extends State<DiaryStudioTab> {
  final _service = CloudRenderService.instance;

  List<DiaryPreset> _presets = const [];
  List<AudioTrackItem> _audios = const [];
  bool _loadingMeta = true;

  final List<DiaryPageItem> _pages = [
    DiaryPageItem(
      dateText: 'Hari Ini',
      quote: 'Jangan pernah lelah berproses.\nSetiap langkah kecil hari ini sedang merajut masa depan.',
      signText: '— Catatan Harian',
      duration: 12,
      pauseDuration: 3,
    ),
  ];
  int _activePage = 0;

  late final TextEditingController _dateCtrl;
  late final TextEditingController _quoteCtrl;
  late final TextEditingController _signCtrl;

  String _fontName = 'caveat';
  String _paperStyle = 'ruled';
  String _inkColor = '#1a368a';
  String _audioFile = '';

  bool _rendering = false;
  bool _previewing = false;
  String? _previewImageUrl;

  static const _fonts = ['caveat', 'dancing', 'indie', 'kalam', 'patrick'];
  static const _papers = ['ruled', 'grid', 'vintage', 'spiral', 'dark'];
  static const _inks = [
    ('#1a368a', 'Biru Pena'),
    ('#1f2937', 'Hitam Klasik'),
    ('#7c2d12', 'Cokelat Sepia'),
    ('#9d174d', 'Rose Ink'),
  ];

  @override
  void initState() {
    super.initState();
    _dateCtrl = TextEditingController(text: _pages[0].dateText);
    _quoteCtrl = TextEditingController(text: _pages[0].quote);
    _signCtrl = TextEditingController(text: _pages[0].signText);
    _loadCloudMetadata();
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _quoteCtrl.dispose();
    _signCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCloudMetadata() async {
    setState(() => _loadingMeta = true);
    try {
      final results = await Future.wait([
        _service.fetchDiaryPresets(),
        _service.fetchAudioList(),
      ]);
      if (!mounted) return;
      final presets = results[0] as List<DiaryPreset>;
      final audios = results[1] as List<AudioTrackItem>;
      setState(() {
        _presets = presets;
        _audios = audios;
        if (_audioFile.isEmpty && audios.isNotEmpty) {
          _audioFile = audios.first.id;
        }
        _loadingMeta = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMeta = false);
    }
  }

  void _syncCurrentPageFromControllers() {
    final p = _pages[_activePage];
    p.dateText = _dateCtrl.text.trim();
    p.quote = _quoteCtrl.text;
    p.signText = _signCtrl.text.trim();
  }

  void _selectPage(int idx) {
    _syncCurrentPageFromControllers();
    setState(() {
      _activePage = idx;
      _dateCtrl.text = _pages[idx].dateText;
      _quoteCtrl.text = _pages[idx].quote;
      _signCtrl.text = _pages[idx].signText;
    });
  }

  void _addPage() {
    _syncCurrentPageFromControllers();
    setState(() {
      _pages.add(
        DiaryPageItem(
          dateText: 'Halaman ${_pages.length + 1}',
          quote: 'Tulis lanjutan cerita atau kutipanmu di sini...',
          signText: _signCtrl.text.trim(),
        ),
      );
      _activePage = _pages.length - 1;
      _dateCtrl.text = _pages[_activePage].dateText;
      _quoteCtrl.text = _pages[_activePage].quote;
      _signCtrl.text = _pages[_activePage].signText;
    });
  }

  void _applyPreset(DiaryPreset preset) {
    setState(() {
      _pages[_activePage] = DiaryPageItem(
        dateText: preset.dateText,
        quote: preset.quote,
        signText: preset.signText,
        duration: preset.duration,
      );
      _dateCtrl.text = preset.dateText;
      _quoteCtrl.text = preset.quote;
      _signCtrl.text = preset.signText;
      _fontName = _fonts.contains(preset.fontName) ? preset.fontName : 'caveat';
      _paperStyle = _papers.contains(preset.paperStyle) ? preset.paperStyle : 'ruled';
      _inkColor = preset.inkColor;
      if (preset.audioFile.isNotEmpty) _audioFile = preset.audioFile;
    });
  }

  Future<void> _generatePreview() async {
    _syncCurrentPageFromControllers();
    setState(() => _previewing = true);
    try {
      final p = _pages[_activePage];
      final url = await _service.generateDiaryPreviewImage(
        dateText: p.dateText,
        quote: p.quote,
        signText: p.signText,
        fontName: _fontName,
        paperStyle: _paperStyle,
        inkColor: _inkColor,
      );
      if (!mounted) return;
      setState(() => _previewImageUrl = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Preview gagal: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _previewing = false);
    }
  }

  Future<void> _renderVideo() async {
    _syncCurrentPageFromControllers();
    setState(() => _rendering = true);
    try {
      final rec = await _service.renderDiaryVideo(
        title: _pages.first.dateText.isEmpty ? 'Diary Video' : 'Diary: ${_pages.first.dateText}',
        pages: _pages,
        fontName: _fontName,
        paperStyle: _paperStyle,
        inkColor: _inkColor,
        audioFile: _audioFile,
      );
      if (!mounted) return;
      widget.onVideoRendered(rec);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video Diary MP4 selesai dirender di Cloud Run!'),
          backgroundColor: Color(0xFF059669),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Render gagal: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _rendering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Editorial Header
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2B1F16), Color(0xFF1A1412)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD9A441).withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: Color(0xFFF59E0B), size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DIARY MOTION STUDIO',
                      style: TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Video diary 9:16 tulisan tangan (PIL + FFmpeg Cloud Run)',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang preset Cloud Run',
                onPressed: _loadCloudMetadata,
                icon: const Icon(Icons.refresh_rounded, color: Color(0xFFF59E0B)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Presets from Cloud Run
        if (_loadingMeta)
          const LinearProgressIndicator(color: Color(0xFFF59E0B), backgroundColor: Color(0xFF1E293B))
        else if (_presets.isNotEmpty) ...[
          const Text('PRESET DIARY (CLOUD RUN)', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final preset in _presets)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      backgroundColor: const Color(0xFF1E1A18),
                      side: BorderSide(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                      label: Text(preset.title, style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () => _applyPreset(preset),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Multi-page selector
        Row(
          children: [
            const Text('HALAMAN DIARY', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const Spacer(),
            TextButton.icon(
              onPressed: _addPage,
              icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFFF59E0B)),
              label: const Text('Tambah Halaman', style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: List.generate(_pages.length, (i) {
            final selected = i == _activePage;
            return ChoiceChip(
              selected: selected,
              selectedColor: const Color(0xFFF59E0B),
              backgroundColor: const Color(0xFF171B2E),
              label: Text(
                'Hal ${i + 1}',
                style: TextStyle(color: selected ? Colors.black : Colors.white70, fontWeight: FontWeight.w800, fontSize: 12),
              ),
              onSelected: (_) => _selectPage(i),
            );
          }),
        ),
        const SizedBox(height: 12),

        // Editor Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF121629),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF252D4A)),
          ),
          child: Column(
            children: [
              TextField(
                controller: _dateCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Tanggal / Header', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _quoteCtrl,
                maxLines: 5,
                style: const TextStyle(color: Colors.white, height: 1.45),
                decoration: const InputDecoration(labelText: 'Isi Catatan Diary', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _signCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Tanda Tangan / Penutup', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Style options
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _paperStyle,
                dropdownColor: const Color(0xFF121629),
                decoration: const InputDecoration(labelText: 'Kertas', border: OutlineInputBorder()),
                items: _papers.map((p) => DropdownMenuItem(value: p, child: Text(p.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
                onChanged: (v) => setState(() => _paperStyle = v ?? 'ruled'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _fontName,
                dropdownColor: const Color(0xFF121629),
                decoration: const InputDecoration(labelText: 'Font', border: OutlineInputBorder()),
                items: _fonts.map((f) => DropdownMenuItem(value: f, child: Text(f.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
                onChanged: (v) => setState(() => _fontName = v ?? 'caveat'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _inks.any((e) => e.$1 == _inkColor) ? _inkColor : _inks.first.$1,
                dropdownColor: const Color(0xFF121629),
                decoration: const InputDecoration(labelText: 'Warna Tinta', border: OutlineInputBorder()),
                items: _inks.map((i) => DropdownMenuItem(value: i.$1, child: Text(i.$2, style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
                onChanged: (v) => setState(() => _inkColor = v ?? '#1a368a'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _audios.any((a) => a.id == _audioFile) ? _audioFile : (_audios.isNotEmpty ? _audios.first.id : null),
                dropdownColor: const Color(0xFF121629),
                decoration: const InputDecoration(labelText: 'Musik BGM', border: OutlineInputBorder()),
                items: _audios.map((a) => DropdownMenuItem(value: a.id, child: Text(a.title, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
                onChanged: (v) => setState(() => _audioFile = v ?? ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_previewImageUrl != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(_previewImageUrl!, height: 260, fit: BoxFit.contain),
          ),
          const SizedBox(height: 12),
        ],

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF59E0B),
                  side: const BorderSide(color: Color(0xFFF59E0B)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _previewing || _rendering ? null : _generatePreview,
                icon: _previewing
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.image_outlined),
                label: const Text('PREVIEW', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _rendering ? null : _renderVideo,
                icon: _rendering
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.movie_creation_rounded),
                label: Text(
                  _rendering ? 'RENDER CLOUD RUN...' : 'RENDER MP4 CLOUD RUN',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
