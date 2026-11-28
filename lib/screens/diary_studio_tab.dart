import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';
import '../theme/studio_theme.dart';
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

  static const List<DiaryPreset> _builtInPresets = [
    DiaryPreset(
      id: 'local_exec_note',
      title: 'Refleksi Kerja',
      category: 'Korporat',
      dateText: 'Catatan Eksekutif',
      quote: 'Konsistensi kecil setiap hari jauh lebih kuat daripada rencana besar yang tak pernah dimulai.',
      signText: '— Catatan Harian',
      fontName: 'caveat',
      paperStyle: 'ruled',
      inkColor: '#1a368a',
      duration: 10,
      audioFile: '',
    ),
    DiaryPreset(
      id: 'local_night_calm',
      title: 'Malam Tenang',
      category: 'Refleksi',
      dateText: 'Pukul 22.00',
      quote: 'Terima kasih sudah bertahan sejauh ini.\nTutup lelahmu malam ini, esok kita mulai lagi dengan tenang.',
      signText: '— Untuk Diriku',
      fontName: 'dancing',
      paperStyle: 'dark',
      inkColor: '#1f2937',
      duration: 12,
      audioFile: '',
    ),
    DiaryPreset(
      id: 'local_vintage_quote',
      title: 'Kertas Vintage',
      category: 'Estetik',
      dateText: 'Jurnal Pekan Ini',
      quote: 'Bukan seberapa cepat kamu melangkah, tapi seberapa pasti kamu tidak berhenti.',
      signText: '— Diary Studio',
      fontName: 'kalam',
      paperStyle: 'vintage',
      inkColor: '#7c2d12',
      duration: 11,
      audioFile: '',
    ),
    DiaryPreset(
      id: 'local_spiral_gratitude',
      title: '3 Hal Disyukuri',
      category: 'Harian',
      dateText: 'Syukur Hari Ini',
      quote: '1. Kesehatan yang masih terjaga\n2. Tim yang solid & saling bantu\n3. Waktu berkualitas bersama keluarga',
      signText: '— Jurnal Syukur',
      fontName: 'patrick',
      paperStyle: 'spiral',
      inkColor: '#1f2937',
      duration: 12,
      audioFile: '',
    ),
  ];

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
  static const _papers = [
    ('ruled', 'Bergaris', Color(0xFFFFFDF7)),
    ('grid', 'Kotak', Color(0xFFEFF6FF)),
    ('vintage', 'Vintage', Color(0xFFF3DEC0)),
    ('spiral', 'Spiral', Color(0xFFFFFBF2)),
    ('dark', 'Gelap', Color(0xFF141824)),
  ];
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
    _loadMetadata();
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

  Future<void> _loadMetadata() async {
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
      _playheadSec = start + 0.05;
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

  void _duplicateActivePage() {
    _syncPageFromInputs();
    final copy = _pages[_activePage].clone();
    setState(() {
      _pages.insert(_activePage + 1, copy);
    });
    _selectPage(_activePage + 1);
  }

  void _moveActivePage(int delta) {
    final target = _activePage + delta;
    if (target < 0 || target >= _pages.length) return;
    _syncPageFromInputs();
    setState(() {
      final item = _pages.removeAt(_activePage);
      _pages.insert(target, item);
      _activePage = target;
    });
    _selectPage(target);
  }

  void _removePage(int idx) {
    if (_pages.length <= 1) return;
    setState(() {
      _pages.removeAt(idx);
      _activePage = (_activePage - 1).clamp(0, _pages.length - 1);
      _playheadSec = 0;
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
        pauseDuration: 2,
      );
      _dateCtrl.text = preset.dateText;
      _quoteCtrl.text = preset.quote;
      _signCtrl.text = preset.signText;
      _fontName = _fonts.contains(preset.fontName) ? preset.fontName : 'caveat';
      _paperStyle = _papers.any((p) => p.$1 == preset.paperStyle) ? preset.paperStyle : 'ruled';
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
          content: Text('Video Diary selesai dirender!'),
          backgroundColor: StudioTheme.success,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Render gagal: $e'), backgroundColor: StudioTheme.danger),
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

  String get _selectedAudioTitle {
    for (final a in _audios) {
      if (a.id == _audioFile) return a.title;
    }
    return _audioFile.isEmpty ? 'Belum dipilih' : _audioFile;
  }

  @override
  Widget build(BuildContext context) {
    final (visIdx, visProg) = _resolvePageAt(_playheadSec);
    final total = _totalDuration;

    return Column(
      children: [
        // 1. TikTok-Style 9:16 Immersive Stage + Corporate Overlay & Floating Right Rail
        Expanded(
          flex: 6,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.95,
                colors: [Color(0xFF161C29), StudioTheme.bgCanvas],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                GestureDetector(
                  onTap: () => setState(() => _playing = !_playing),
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
                      if (!_playing)
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                    ],
                  ),
                ),
                // Top-Left Format Pill
                Positioned(
                  top: 2,
                  left: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: StudioTheme.bgGlass,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.crop_portrait_rounded, size: 12, color: StudioTheme.diaryGold),
                        const SizedBox(width: 4),
                        Text(
                          '9:16  •  Hal ${visIdx + 1}/${_pages.length}',
                          style: const TextStyle(
                            color: StudioTheme.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Top-Right Primary Render CTA
                Positioned(
                  top: 2,
                  right: 2,
                  child: StudioRenderButton(
                    rendering: _rendering,
                    onPressed: _renderVideo,
                  ),
                ),
                // Right-Side Vertical TikTok Quick Tool Rail
                Positioned(
                  right: 2,
                  bottom: 4,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StudioRailButton(
                        icon: Icons.text_fields_rounded,
                        label: 'Teks',
                        active: _toolTab == 0,
                        accentColor: StudioTheme.diaryGold,
                        onTap: () => setState(() => _toolTab = 0),
                      ),
                      StudioRailButton(
                        icon: Icons.palette_outlined,
                        label: 'Gaya',
                        active: _toolTab == 1,
                        accentColor: StudioTheme.diaryGold,
                        onTap: () => setState(() => _toolTab = 1),
                      ),
                      StudioRailButton(
                        icon: Icons.auto_awesome_outlined,
                        label: 'Preset',
                        active: _toolTab == 2,
                        accentColor: StudioTheme.diaryGold,
                        onTap: () => setState(() => _toolTab = 2),
                      ),
                      StudioRailButton(
                        icon: Icons.music_note_rounded,
                        label: 'Audio',
                        active: _toolTab == 3,
                        accentColor: StudioTheme.diaryGold,
                        onTap: () => setState(() => _toolTab = 3),
                      ),
                      StudioRailButton(
                        icon: Icons.add_rounded,
                        label: 'Tambah',
                        accentColor: StudioTheme.primaryLight,
                        onTap: _addPage,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 2. TikTok / CapCut Multi-Track Timeline Strip
        Container(
          decoration: const BoxDecoration(
            color: StudioTheme.bgSurface,
            border: Border(
              top: BorderSide(color: StudioTheme.borderSubtle),
              bottom: BorderSide(color: StudioTheme.borderSubtle),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _playing = !_playing),
                    icon: Icon(
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: StudioTheme.textPrimary,
                      size: 22,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Ulang dari awal',
                    onPressed: () => setState(() => _playheadSec = 0),
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      color: StudioTheme.textSecondary,
                      size: 19,
                    ),
                  ),
                  Text(
                    '${_fmt(_playheadSec)} / ${_fmt(total)}',
                    style: const TextStyle(
                      color: StudioTheme.textSecondary,
                      fontSize: 11,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2.8,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                      ),
                      child: Slider(
                        value: _playheadSec.clamp(0, total),
                        max: total > 0 ? total : 1,
                        activeColor: StudioTheme.renderCta,
                        inactiveColor: StudioTheme.borderSubtle,
                        onChanged: (v) => setState(() {
                          _playing = false;
                          _playheadSec = v;
                        }),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _addPage,
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: StudioTheme.bgElevated,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: StudioTheme.borderSubtle),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 14, color: StudioTheme.diaryGold),
                          SizedBox(width: 2),
                          Text(
                            'Hal',
                            style: TextStyle(
                              color: StudioTheme.textPrimary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              // Video Page Clips Track
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pages.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final page = _pages[i];
                    final sel = i == _activePage;
                    final playingHere = i == visIdx;
                    return GestureDetector(
                      onTap: () => _selectPage(i),
                      child: Container(
                        width: 118,
                        decoration: BoxDecoration(
                          color: sel ? StudioTheme.bgElevated : StudioTheme.bgCard,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: playingHere
                                ? StudioTheme.renderCta
                                : (sel ? StudioTheme.textPrimary : StudioTheme.borderSubtle),
                            width: playingHere || sel ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 3,
                              decoration: const BoxDecoration(
                                color: StudioTheme.diaryGold,
                                borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Hal ${i + 1} • ${page.duration}s',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: StudioTheme.textPrimary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            page.quote.replaceAll('\n', ' '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: StudioTheme.textMuted,
                                              fontSize: 9,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_pages.length > 1 && sel)
                                      GestureDetector(
                                        onTap: () => _removePage(i),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 14,
                                          color: StudioTheme.danger,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 5),
              // Mini Audio Track Bar (TikTok-style sound strip)
              GestureDetector(
                onTap: () => setState(() => _toolTab = 3),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: StudioTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: StudioTheme.primary.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.graphic_eq_rounded, size: 13, color: StudioTheme.primaryLight),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Audio: $_selectedAudioTitle',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: StudioTheme.primaryLight,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Text(
                        'Ubah',
                        style: TextStyle(
                          color: StudioTheme.textSecondary,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // 3. Corporate Modern Bottom Editor Dock
        Expanded(
          flex: 4,
          child: Container(
            color: StudioTheme.bgCanvas,
            child: Column(
              children: [
                Container(
                  color: StudioTheme.bgSurface,
                  child: Row(
                    children: [
                      _dockTab(0, Icons.text_fields_rounded, 'Teks'),
                      _dockTab(1, Icons.palette_outlined, 'Gaya'),
                      _dockTab(2, Icons.auto_awesome_outlined, 'Preset'),
                      _dockTab(3, Icons.music_note_rounded, 'Audio'),
                    ],
                  ),
                ),
                const Divider(height: 1, color: StudioTheme.borderSubtle),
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
            border: Border(
              bottom: BorderSide(
                color: active ? StudioTheme.primaryLight : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: active ? StudioTheme.primaryLight : StudioTheme.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: active ? StudioTheme.textPrimary : StudioTheme.textMuted,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolPanel() {
    if (_toolTab == 0) {
      final cur = _pages[_activePage];
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dateCtrl,
                  onChanged: (_) => setState(_syncPageFromInputs),
                  style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Header / Tanggal'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _signCtrl,
                  onChanged: (_) => setState(_syncPageFromInputs),
                  style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Tanda Tangan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quoteCtrl,
            onChanged: (_) => setState(_syncPageFromInputs),
            maxLines: 3,
            style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
            decoration: const InputDecoration(labelText: 'Isi Catatan Diary'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniActionBtn(
                icon: Icons.copy_rounded,
                label: 'Duplikat',
                onTap: _duplicateActivePage,
              ),
              const SizedBox(width: 6),
              _miniActionBtn(
                icon: Icons.chevron_left_rounded,
                label: 'Geser Kiri',
                enabled: _activePage > 0,
                onTap: () => _moveActivePage(-1),
              ),
              const SizedBox(width: 6),
              _miniActionBtn(
                icon: Icons.chevron_right_rounded,
                label: 'Geser Kanan',
                enabled: _activePage < _pages.length - 1,
                onTap: () => _moveActivePage(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(
                width: 86,
                child: Text(
                  'Durasi Tulis',
                  style: TextStyle(color: StudioTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(
                child: Slider(
                  value: cur.duration.toDouble().clamp(5, 30),
                  min: 5,
                  max: 30,
                  divisions: 25,
                  activeColor: StudioTheme.primaryLight,
                  inactiveColor: StudioTheme.borderSubtle,
                  onChanged: (v) => setState(() => cur.duration = v.round()),
                ),
              ),
              _pillValue('${cur.duration}s'),
            ],
          ),
          Row(
            children: [
              const SizedBox(
                width: 86,
                child: Text(
                  'Jeda Baca',
                  style: TextStyle(color: StudioTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(
                child: Slider(
                  value: cur.pauseDuration.toDouble().clamp(1, 6),
                  min: 1,
                  max: 6,
                  divisions: 5,
                  activeColor: StudioTheme.diaryGold,
                  inactiveColor: StudioTheme.borderSubtle,
                  onChanged: (v) => setState(() => cur.pauseDuration = v.round()),
                ),
              ),
              _pillValue('${cur.pauseDuration}s'),
            ],
          ),
        ],
      );
    }

    if (_toolTab == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'GAYA KERTAS',
            style: TextStyle(
              color: StudioTheme.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _papers.map((p) {
              final sel = _paperStyle == p.$1;
              return GestureDetector(
                onTap: () => setState(() => _paperStyle = p.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? StudioTheme.primary.withValues(alpha: 0.18) : StudioTheme.bgCard,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                      width: sel ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: p.$3,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.white24),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        p.$2,
                        style: TextStyle(
                          color: sel ? StudioTheme.textPrimary : StudioTheme.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Text(
            'WARNA TINTA',
            style: TextStyle(
              color: StudioTheme.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _inks.map((i) {
              final sel = _inkColor == i.$1;
              final swatch = parseHexColor(i.$1);
              return GestureDetector(
                onTap: () => setState(() => _inkColor = i.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? StudioTheme.bgElevated : StudioTheme.bgCard,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white38),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        i.$2,
                        style: TextStyle(
                          color: sel ? StudioTheme.textPrimary : StudioTheme.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Text(
            'FONT TULISAN',
            style: TextStyle(
              color: StudioTheme.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _fonts.map((f) {
              final sel = _fontName == f;
              return GestureDetector(
                onTap: () => setState(() => _fontName = f),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? StudioTheme.primary : StudioTheme.bgCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                    ),
                  ),
                  child: Text(
                    f[0].toUpperCase() + f.substring(1),
                    style: TextStyle(
                      color: sel ? Colors.white : StudioTheme.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    if (_toolTab == 2) {
      final allPresets = [..._builtInPresets, ..._presets];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'TEMPLATE CEPAT DIARY',
                style: TextStyle(
                  color: StudioTheme.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (_loadingMeta)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2, color: StudioTheme.primaryLight),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allPresets.map((p) {
              return GestureDetector(
                onTap: () => _applyPreset(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: StudioTheme.bgCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: StudioTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, size: 13, color: StudioTheme.diaryGold),
                      const SizedBox(width: 6),
                      Text(
                        p.title,
                        style: const TextStyle(
                          color: StudioTheme.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    if (_loadingMeta) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(color: StudioTheme.primaryLight),
        ),
      );
    }
    if (_audios.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Daftar musik latar belum tersedia.',
            style: TextStyle(color: StudioTheme.textMuted, fontSize: 12),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MUSIK LATAR (BGM)',
          style: TextStyle(
            color: StudioTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        for (final a in _audios)
          GestureDetector(
            onTap: () => setState(() => _audioFile = a.id),
            child: Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _audioFile == a.id
                    ? StudioTheme.primary.withValues(alpha: 0.15)
                    : StudioTheme.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _audioFile == a.id ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.music_note_rounded,
                    size: 16,
                    color: _audioFile == a.id ? StudioTheme.primaryLight : StudioTheme.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      a.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _audioFile == a.id ? StudioTheme.textPrimary : StudioTheme.textSecondary,
                        fontSize: 12.5,
                        fontWeight: _audioFile == a.id ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (_audioFile == a.id)
                    const Icon(Icons.check_circle_rounded, size: 16, color: StudioTheme.primaryLight),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _pillValue(String text) {
    return Container(
      width: 38,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: StudioTheme.bgCard,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: StudioTheme.borderSubtle),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: StudioTheme.primaryLight,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _miniActionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return Expanded(
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: enabled ? StudioTheme.bgCard : StudioTheme.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: StudioTheme.borderSubtle),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: enabled ? StudioTheme.diaryGold : StudioTheme.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: enabled ? StudioTheme.textPrimary : StudioTheme.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
