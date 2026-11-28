import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';
import '../widgets/live_studio_preview.dart';

class DiaryStudioTab extends StatefulWidget {
  const DiaryStudioTab({super.key, required this.onVideoRendered});
  final ValueChanged<RenderedVideoRecord> onVideoRendered;

  @override
  State<DiaryStudioTab> createState() => _DiaryStudioTabState();
}

class _DiaryStudioTabState extends State<DiaryStudioTab>
    with SingleTickerProviderStateMixin {
  final _service = CloudRenderService.instance;
  late final Ticker _ticker;

  List<DiaryPreset> _presets = const [];
  List<AudioTrackItem> _audios = const [];
  bool _loadingMeta = true;

  final List<DiaryPageItem> _pages = [
    DiaryPageItem(
      dateText: 'Hari Ini',
      quote:
          'Jangan pernah lelah berproses.\nSetiap langkah kecil hari ini sedang merajut masa depan.',
      signText: '— Catatan Harian',
      duration: 10,
      pauseDuration: 2,
    ),
  ];
  int _activePage = 0;
  int _toolTab = 0; // 0: Teks, 1: Gaya, 2: Preset, 3: Audio

  late final TextEditingController _dateCtrl;
  late final TextEditingController _quoteCtrl;
  late final TextEditingController _signCtrl;

  String _fontName = 'caveat';
  String _paperStyle = 'ruled';
  String _inkColor = '#1a368a';
  String _audioFile = '';

  bool _playing = true;
  double _playheadSec = 0;
  Duration _lastTick = Duration.zero;
  bool _rendering = false;

  static const _fonts = ['caveat', 'dancing', 'indie', 'kalam', 'patrick'];
  static const _papers = ['ruled', 'grid', 'vintage', 'spiral', 'dark'];
  static const _inks = [
    ('#1a368a', 'Biru Pena'),
    ('#1f2937', 'Hitam'),
    ('#7c2d12', 'Sepia'),
    ('#9d174d', 'Rose'),
  ];

  double get _totalDuration =>
      _pages.fold<double>(0, (s, p) => s + p.duration + p.pauseDuration);

  @override
  void initState() {
    super.initState();
    _dateCtrl = TextEditingController(text: _pages[0].dateText);
    _quoteCtrl = TextEditingController(text: _pages[0].quote);
    _signCtrl = TextEditingController(text: _pages[0].signText);
    _loadCloudMetadata();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _dateCtrl.dispose();
    _quoteCtrl.dispose();
    _signCtrl.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;
    if (!_playing) return;
    final total = _totalDuration;
    if (total <= 0) return;
    setState(() {
      _playheadSec = (_playheadSec + dt) % total;
    });
  }

  (int, double) _resolvePageAt(double sec) {
    double acc = 0;
    for (int i = 0; i < _pages.length; i++) {
      final dur = (_pages[i].duration + _pages[i].pauseDuration).toDouble();
      if (sec <= acc + dur || i == _pages.length - 1) {
        return (i, ((sec - acc) / dur).clamp(0.0, 1.0));
      }
      acc += dur;
    }
    return (0, 0.0);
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

  void _syncPageFromInputs() {
    final p = _pages[_activePage];
    p.dateText = _dateCtrl.text;
    p.quote = _quoteCtrl.text;
    p.signText = _signCtrl.text;
  }

  void _selectPage(int idx) {
    _syncPageFromInputs();
    double start = 0;
    for (int i = 0; i < idx; i++) {
      start += _pages[i].duration + _pages[i].pauseDuration;
    }
    setState(() {
      _activePage = idx;
      _playheadSec = start + 0.1;
      _dateCtrl.text = _pages[idx].dateText;
      _quoteCtrl.text = _pages[idx].quote;
      _signCtrl.text = _pages[idx].signText;
    });
  }

  void _addPage() {
    _syncPageFromInputs();
    setState(() {
      _pages.add(
        DiaryPageItem(
          dateText: 'Halaman ${_pages.length + 1}',
          quote: 'Tulis lanjutan catatan atau kutipanmu di sini...',
          signText: _signCtrl.text.trim(),
          duration: 10,
          pauseDuration: 2,
        ),
      );
    });
    _selectPage(_pages.length - 1);
  }

  void _applyPreset(DiaryPreset preset) {
    setState(() {
      _pages[_activePage] = DiaryPageItem(
        dateText: preset.dateText,
        quote: preset.quote,
        signText: preset.signText,
        duration: preset.duration,
        pauseDuration: 2,
      );
      _dateCtrl.text = preset.dateText;
      _quoteCtrl.text = preset.quote;
      _signCtrl.text = preset.signText;
      _fontName = _fonts.contains(preset.fontName) ? preset.fontName : 'caveat';
      _paperStyle = _papers.contains(preset.paperStyle) ? preset.paperStyle : 'ruled';
      _inkColor = preset.inkColor;
      if (preset.audioFile.isNotEmpty) _audioFile = preset.audioFile;
      _playheadSec = 0;
      _playing = true;
    });
  }

  Future<void> _renderVideo() async {
    _syncPageFromInputs();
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

  String _fmt(double s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final rem = (s % 60).toInt().toString().padLeft(2, '0');
    return '$m:$rem';
  }

  @override
  Widget build(BuildContext context) {
    final (visIdx, visProg) = _resolvePageAt(_playheadSec);
    final total = _totalDuration;

    return Column(
      children: [
        // 1. CapCut/Canva-style Live 9:16 Stage
        Expanded(
          flex: 5,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [Color(0xFF1A1624), Color(0xFF070A16)],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                DiaryLiveCanvas(
                  page: _pages[visIdx],
                  paperStyle: _paperStyle,
                  inkColorHex: _inkColor,
                  fontName: _fontName,
                  progress: visProg,
                  pageIndex: visIdx,
                  totalPages: _pages.length,
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                    ),
                    onPressed: _rendering ? null : _renderVideo,
                    icon: _rendering
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : const Icon(Icons.file_upload_rounded, size: 16),
                    label: Text(_rendering ? 'RENDER...' : 'EXPORT MP4', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 2. Playback & Visual Multi-Page Timeline Strip
        Container(
          color: const Color(0xFF0D1121),
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _playing = !_playing),
                    icon: Icon(_playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded, color: const Color(0xFFF59E0B), size: 30),
                  ),
                  Text(
                    '${_fmt(_playheadSec)} / ${_fmt(total)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w700),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(trackHeight: 3, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6)),
                      child: Slider(
                        value: _playheadSec.clamp(0, total),
                        max: total > 0 ? total : 1,
                        activeColor: const Color(0xFFF59E0B),
                        inactiveColor: Colors.white12,
                        onChanged: (v) => setState(() {
                          _playing = false;
                          _playheadSec = v;
                        }),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tambah Halaman',
                    visualDensity: VisualDensity.compact,
                    onPressed: _addPage,
                    icon: const Icon(Icons.add_box_rounded, color: Color(0xFFF59E0B), size: 22),
                  ),
                ],
              ),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pages.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final sel = i == _activePage;
                    final playingHere = i == visIdx;
                    return GestureDetector(
                      onTap: () => _selectPage(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: sel ? const Color(0xFFF59E0B).withValues(alpha: 0.22) : const Color(0xFF171C32),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: playingHere ? const Color(0xFFF59E0B) : (sel ? Colors.white54 : Colors.white12),
                            width: playingHere ? 1.8 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Hal ${i + 1} (${_pages[i].duration}s)',
                            style: TextStyle(color: sel ? const Color(0xFFFDE68A) : Colors.white70, fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // 3. CapCut-Style Bottom Tool Dock
        Expanded(
          flex: 4,
          child: Container(
            color: const Color(0xFF0A0D1A),
            child: Column(
              children: [
                Row(
                  children: [
                    _dockTab(0, Icons.text_fields_rounded, 'Teks'),
                    _dockTab(1, Icons.palette_rounded, 'Gaya'),
                    _dockTab(2, Icons.auto_awesome_rounded, 'Preset'),
                    _dockTab(3, Icons.music_note_rounded, 'Audio'),
                  ],
                ),
                const Divider(height: 1, color: Colors.white10),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: _buildToolPanel(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dockTab(int idx, IconData icon, String label) {
    final active = _toolTab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _toolTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: active ? const Color(0xFFF59E0B) : Colors.transparent, width: 2)),
          ),
          child: Column(
            children: [
              Icon(icon, size: 17, color: active ? const Color(0xFFF59E0B) : Colors.white54),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: active ? const Color(0xFFF59E0B) : Colors.white54, fontSize: 10.5, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolPanel() {
    if (_toolTab == 0) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dateCtrl,
                  onChanged: (_) => setState(_syncPageFromInputs),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Header / Tanggal', isDense: true, border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _signCtrl,
                  onChanged: (_) => setState(_syncPageFromInputs),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Tanda Tangan', isDense: true, border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quoteCtrl,
            onChanged: (_) => setState(_syncPageFromInputs),
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(labelText: 'Isi Catatan Diary (Live Preview)', isDense: true, border: OutlineInputBorder()),
          ),
        ],
      );
    }

    if (_toolTab == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kertas', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _papers.map((p) {
              final sel = _paperStyle == p;
              return ChoiceChip(
                selected: sel,
                selectedColor: const Color(0xFFF59E0B),
                label: Text(p.toUpperCase(), style: TextStyle(color: sel ? Colors.black : Colors.white70, fontSize: 11, fontWeight: FontWeight.w800)),
                onSelected: (_) => setState(() => _paperStyle = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          const Text('Tinta & Font', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ..._inks.map((i) {
                final sel = _inkColor == i.$1;
                return ChoiceChip(
                  selected: sel,
                  selectedColor: const Color(0xFFF59E0B),
                  label: Text(i.$2, style: TextStyle(color: sel ? Colors.black : Colors.white70, fontSize: 11, fontWeight: FontWeight.w800)),
                  onSelected: (_) => setState(() => _inkColor = i.$1),
                );
              }),
              ..._fonts.map((f) {
                final sel = _fontName == f;
                return ChoiceChip(
                  selected: sel,
                  selectedColor: const Color(0xFF00E5FF),
                  label: Text(f, style: TextStyle(color: sel ? Colors.black : Colors.white70, fontSize: 11, fontWeight: FontWeight.w800)),
                  onSelected: (_) => setState(() => _fontName = f),
                );
              }),
            ],
          ),
        ],
      );
    }

    if (_toolTab == 2) {
      if (_loadingMeta) {
        return const Center(child: CircularProgressIndicator(color: Color(0xFFF59E0B)));
      }
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _presets.map((p) {
          return ActionChip(
            backgroundColor: const Color(0xFF171C32),
            side: BorderSide(color: const Color(0xFFF59E0B).withValues(alpha: 0.45)),
            label: Text(p.title, style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11.5, fontWeight: FontWeight.w700)),
            onPressed: () => _applyPreset(p),
          );
        }).toList(),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: _audios.any((a) => a.id == _audioFile) ? _audioFile : (_audios.isNotEmpty ? _audios.first.id : null),
      dropdownColor: const Color(0xFF121629),
      decoration: const InputDecoration(labelText: 'Pilih Musik BGM Cloud Run', border: OutlineInputBorder()),
      items: _audios.map((a) => DropdownMenuItem(value: a.id, child: Text(a.title, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5)))).toList(),
      onChanged: (v) => setState(() => _audioFile = v ?? ''),
    );
  }
}
