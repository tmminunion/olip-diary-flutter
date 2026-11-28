import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';
import '../theme/studio_theme.dart';
import '../widgets/live_studio_preview.dart';

class OlipStudioTab extends StatefulWidget {
  const OlipStudioTab({super.key, required this.onVideoRendered});
  final ValueChanged<RenderedVideoRecord> onVideoRendered;

  @override
  State<OlipStudioTab> createState() => _OlipStudioTabState();
}

class _OlipStudioTabState extends State<OlipStudioTab>
    with SingleTickerProviderStateMixin {
  final _service = CloudRenderService.instance;
  late final Ticker _ticker;

  final _projectNameCtrl = TextEditingController(text: 'Video Olip 9:16');
  String _selectedTemplateId = kOlipTemplatePresets.first.templateId;
  String _selectedCategory = 'Semua';
  int _activeScene = 0;
  int _toolTab = 0; // 0: Edit Adegan, 1: Template, 2: Durasi & Proyek
  bool _playing = true;
  double _playheadSec = 0;
  Duration _lastTick = Duration.zero;
  bool _rendering = false;

  late final TextEditingController _titleCtrl;
  late final TextEditingController _subCtrl;
  late final TextEditingController _contentCtrl;

  final List<OlipSceneItem> _scenes = [
    OlipSceneItem(
      id: 'scene_1',
      name: 'Adegan 1',
      sceneType: kOlipTemplatePresets.first.sceneType,
      title: kOlipTemplatePresets.first.sampleTitle,
      subtitle: kOlipTemplatePresets.first.subtitle,
      content: kOlipTemplatePresets.first.sampleContent,
      durationInSeconds: 6,
      themeColor: kOlipTemplatePresets.first.accentHex,
      transitionToNext: 'fade',
    ),
  ];

  static const _transitions = [
    ('fade', 'Fade'),
    ('slide_left', 'Geser Kiri'),
    ('slide_right', 'Geser Kanan'),
    ('slide_up', 'Geser Atas'),
    ('wipe', 'Wipe'),
    ('flip', 'Flip'),
    ('none', 'Tanpa'),
  ];

  static const _accentSwatches = [
    ('#2563EB', 'Biru'),
    ('#10B981', 'Hijau'),
    ('#F59E0B', 'Emas'),
    ('#FE2C55', 'Rose'),
    ('#8B5CF6', 'Ungu'),
    ('#06B6D4', 'Cyan'),
    ('#EC4899', 'Pink'),
  ];

  double get _totalDuration =>
      _scenes.fold<double>(0, (s, e) => s + e.durationInSeconds);

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: _scenes[0].title);
    _subCtrl = TextEditingController(text: _scenes[0].subtitle);
    _contentCtrl = TextEditingController(text: _scenes[0].content);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _projectNameCtrl.dispose();
    _titleCtrl.dispose();
    _subCtrl.dispose();
    _contentCtrl.dispose();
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

  (int, double) _resolveSceneAt(double sec) {
    double acc = 0;
    for (int i = 0; i < _scenes.length; i++) {
      final dur = _scenes[i].durationInSeconds.toDouble();
      if (sec <= acc + dur || i == _scenes.length - 1) {
        return (i, ((sec - acc) / dur).clamp(0.0, 1.0));
      }
      acc += dur;
    }
    return (0, 0.0);
  }

  void _syncActiveSceneFromInputs() {
    final s = _scenes[_activeScene];
    s.title = _titleCtrl.text;
    s.subtitle = _subCtrl.text;
    s.content = _contentCtrl.text;
  }

  void _selectScene(int idx) {
    _syncActiveSceneFromInputs();
    double start = 0;
    for (int i = 0; i < idx; i++) {
      start += _scenes[i].durationInSeconds;
    }
    setState(() {
      _activeScene = idx;
      _playheadSec = start + 0.05;
      _titleCtrl.text = _scenes[idx].title;
      _subCtrl.text = _scenes[idx].subtitle;
      _contentCtrl.text = _scenes[idx].content;
    });
  }

  void _applyTemplatePreset(OlipTemplatePreset preset) {
    setState(() {
      _selectedTemplateId = preset.templateId;
      _projectNameCtrl.text = preset.name;
      _scenes[_activeScene] = OlipSceneItem(
        id: _scenes[_activeScene].id,
        name: 'Adegan ${_activeScene + 1}',
        sceneType: preset.sceneType,
        title: preset.sampleTitle,
        subtitle: preset.subtitle,
        content: preset.sampleContent,
        durationInSeconds: _scenes[_activeScene].durationInSeconds,
        themeColor: preset.accentHex,
        transitionToNext: _scenes[_activeScene].transitionToNext,
      );
      _titleCtrl.text = preset.sampleTitle;
      _subCtrl.text = preset.subtitle;
      _contentCtrl.text = preset.sampleContent;
      _playing = true;
    });
  }

  void _addScene() {
    _syncActiveSceneFromInputs();
    final preset = kOlipTemplatePresets.firstWhere(
      (p) => p.templateId == _selectedTemplateId,
      orElse: () => kOlipTemplatePresets.first,
    );
    setState(() {
      _scenes.add(
        OlipSceneItem(
          id: 'scene_${DateTime.now().millisecondsSinceEpoch}_${_scenes.length}',
          name: 'Adegan ${_scenes.length + 1}',
          sceneType: preset.sceneType,
          title: 'Adegan ${_scenes.length + 1}',
          subtitle: preset.subtitle,
          content: preset.sampleContent,
          durationInSeconds: 6,
          themeColor: preset.accentHex,
        ),
      );
    });
    _selectScene(_scenes.length - 1);
  }

  void _duplicateActiveScene() {
    _syncActiveSceneFromInputs();
    final cur = _scenes[_activeScene];
    final copy = cur.cloneWithId(
      'scene_${DateTime.now().millisecondsSinceEpoch}_dup',
      'Adegan ${_scenes.length + 1}',
    );
    setState(() {
      _scenes.insert(_activeScene + 1, copy);
    });
    _selectScene(_activeScene + 1);
  }

  void _moveActiveScene(int delta) {
    final target = _activeScene + delta;
    if (target < 0 || target >= _scenes.length) return;
    _syncActiveSceneFromInputs();
    setState(() {
      final item = _scenes.removeAt(_activeScene);
      _scenes.insert(target, item);
      _activeScene = target;
    });
    _selectScene(target);
  }

  void _removeScene(int idx) {
    if (_scenes.length <= 1) return;
    setState(() {
      _scenes.removeAt(idx);
      _activeScene = (_activeScene - 1).clamp(0, _scenes.length - 1);
      _playheadSec = 0;
      _titleCtrl.text = _scenes[_activeScene].title;
      _subCtrl.text = _scenes[_activeScene].subtitle;
      _contentCtrl.text = _scenes[_activeScene].content;
    });
  }

  Future<void> _renderOlip() async {
    _syncActiveSceneFromInputs();
    if (_scenes.isEmpty) return;
    setState(() => _rendering = true);
    try {
      final rec = await _service.renderOlipProject(
        projectName: _projectNameCtrl.text.trim().isEmpty ? 'Olip Video' : _projectNameCtrl.text.trim(),
        templateId: _selectedTemplateId,
        scenes: _scenes,
      );
      if (!mounted) return;
      widget.onVideoRendered(rec);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video Olip selesai dirender!'),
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

  @override
  Widget build(BuildContext context) {
    final (visIdx, visProg) = _resolveSceneAt(_playheadSec);
    final total = _totalDuration;
    final curScene = _scenes[_activeScene];

    return Column(
      children: [
        // 1. TikTok-Style 9:16 Immersive Stage + Corporate Overlay & Floating Rail
        Expanded(
          flex: 6,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.95,
                colors: [Color(0xFF131B2E), StudioTheme.bgCanvas],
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
                      OlipLiveCanvas(
                        scene: _scenes[visIdx],
                        sceneProgress: visProg,
                        sceneIndex: visIdx,
                        totalScenes: _scenes.length,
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
                // Top-Left Format & Scene Pill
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
                        const Icon(Icons.layers_rounded, size: 12, color: StudioTheme.primaryLight),
                        const SizedBox(width: 4),
                        Text(
                          '9:16  •  S${visIdx + 1}/${_scenes.length}',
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
                    onPressed: _renderOlip,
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
                        icon: Icons.edit_note_rounded,
                        label: 'Adegan',
                        active: _toolTab == 0,
                        onTap: () => setState(() => _toolTab = 0),
                      ),
                      StudioRailButton(
                        icon: Icons.dashboard_customize_outlined,
                        label: 'Template',
                        active: _toolTab == 1,
                        onTap: () => setState(() => _toolTab = 1),
                      ),
                      StudioRailButton(
                        icon: Icons.tune_rounded,
                        label: 'Durasi',
                        active: _toolTab == 2,
                        onTap: () => setState(() => _toolTab = 2),
                      ),
                      StudioRailButton(
                        icon: Icons.copy_rounded,
                        label: 'Duplikat',
                        onTap: _duplicateActiveScene,
                      ),
                      StudioRailButton(
                        icon: Icons.add_rounded,
                        label: 'Tambah',
                        onTap: _addScene,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 2. TikTok / CapCut Multi-Scene Timeline Strip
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
                    onTap: _addScene,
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
                          Icon(Icons.add_rounded, size: 14, color: StudioTheme.primaryLight),
                          SizedBox(width: 2),
                          Text(
                            'Adegan',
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
              SizedBox(
                height: 46,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _scenes.length,
                  itemBuilder: (_, i) {
                    final s = _scenes[i];
                    final sel = i == _activeScene;
                    final playingHere = i == visIdx;
                    final accent = parseHexColor(s.themeColor);
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => _selectScene(i),
                          child: Container(
                            width: 128,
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
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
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
                                                'S${i + 1} • ${s.durationInSeconds}s',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: StudioTheme.textPrimary,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              Text(
                                                s.title.isEmpty ? s.sceneType : s.title,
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
                                        if (_scenes.length > 1 && sel)
                                          GestureDetector(
                                            onTap: () => _removeScene(i),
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
                        ),
                        if (i < _scenes.length - 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: GestureDetector(
                              onTap: () {
                                _selectScene(i);
                                setState(() => _toolTab = 2);
                              },
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: StudioTheme.bgCard,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(color: StudioTheme.borderSubtle),
                                ),
                                child: const Icon(
                                  Icons.compare_arrows_rounded,
                                  size: 12,
                                  color: StudioTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // 3. Corporate Modern Bottom Tool Dock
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
                      _dockTab(0, Icons.edit_note_rounded, 'Adegan'),
                      _dockTab(1, Icons.dashboard_customize_outlined, 'Template (${kOlipTemplatePresets.length})'),
                      _dockTab(2, Icons.tune_rounded, 'Durasi & Gaya'),
                    ],
                  ),
                ),
                const Divider(height: 1, color: StudioTheme.borderSubtle),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: _buildToolPanel(curScene),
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
                size: 14,
                color: active ? StudioTheme.primaryLight : StudioTheme.textMuted,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? StudioTheme.textPrimary : StudioTheme.textMuted,
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolPanel(OlipSceneItem curScene) {
    if (_toolTab == 0) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _titleCtrl,
                  onChanged: (_) => setState(_syncActiveSceneFromInputs),
                  style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Judul Adegan'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _subCtrl,
                  onChanged: (_) => setState(_syncActiveSceneFromInputs),
                  style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Subjudul'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentCtrl,
            onChanged: (_) => setState(_syncActiveSceneFromInputs),
            maxLines: 3,
            style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
            decoration: const InputDecoration(labelText: 'Konten / Teks / Kode'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _miniActionBtn(
                icon: Icons.copy_rounded,
                label: 'Duplikat',
                onTap: _duplicateActiveScene,
              ),
              const SizedBox(width: 6),
              _miniActionBtn(
                icon: Icons.chevron_left_rounded,
                label: 'Geser Kiri',
                enabled: _activeScene > 0,
                onTap: () => _moveActiveScene(-1),
              ),
              const SizedBox(width: 6),
              _miniActionBtn(
                icon: Icons.chevron_right_rounded,
                label: 'Geser Kanan',
                enabled: _activeScene < _scenes.length - 1,
                onTap: () => _moveActiveScene(1),
              ),
            ],
          ),
        ],
      );
    }

    if (_toolTab == 1) {
      final filtered = _selectedCategory == 'Semua'
          ? kOlipTemplatePresets
          : kOlipTemplatePresets.where((p) => p.category == _selectedCategory).toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kOlipTemplateCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final cat = kOlipTemplateCategories[idx];
                final sel = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: sel ? StudioTheme.primary : StudioTheme.bgCard,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: sel ? Colors.white : StudioTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: filtered.map((p) {
                  final sel = curScene.sceneType == p.sceneType;
                  final dotColor = parseHexColor(p.accentHex);
                  return GestureDetector(
                    onTap: () => _applyTemplatePreset(p),
                    child: Container(
                      width: cardWidth,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: sel ? StudioTheme.primary.withValues(alpha: 0.16) : StudioTheme.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                          width: sel ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 28,
                            decoration: BoxDecoration(
                              color: dotColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: StudioTheme.textPrimary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  p.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: StudioTheme.textMuted,
                                    fontSize: 9.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _projectNameCtrl,
          style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
          decoration: const InputDecoration(labelText: 'Nama Proyek Video'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text(
              'Durasi Adegan',
              style: TextStyle(
                color: StudioTheme.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Expanded(
              child: Slider(
                value: curScene.durationInSeconds.toDouble(),
                min: 3,
                max: 20,
                divisions: 17,
                activeColor: StudioTheme.primaryLight,
                inactiveColor: StudioTheme.borderSubtle,
                onChanged: (v) => setState(() => curScene.durationInSeconds = v.round()),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: StudioTheme.bgCard,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: StudioTheme.borderSubtle),
              ),
              child: Text(
                '${curScene.durationInSeconds}s',
                style: const TextStyle(
                  color: StudioTheme.primaryLight,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'WARNA AKSEN ADEGAN',
          style: TextStyle(
            color: StudioTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: _accentSwatches.map((sw) {
            final sel = curScene.themeColor.toUpperCase() == sw.$1.toUpperCase();
            final c = parseHexColor(sw.$1);
            return GestureDetector(
              onTap: () => setState(() => curScene.themeColor = sw.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: sel ? StudioTheme.bgElevated : StudioTheme.bgCard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: sel ? c : StudioTheme.borderSubtle, width: sel ? 1.4 : 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 11, height: 11, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Text(
                      sw.$2,
                      style: TextStyle(
                        color: sel ? StudioTheme.textPrimary : StudioTheme.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        const Text(
          'TRANSISI KE ADEGAN BERIKUTNYA',
          style: TextStyle(
            color: StudioTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: _transitions.map((t) {
            final sel = curScene.transitionToNext == t.$1;
            return GestureDetector(
              onTap: () => setState(() => curScene.transitionToNext = t.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: sel ? StudioTheme.primary : StudioTheme.bgCard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                  ),
                ),
                child: Text(
                  t.$2,
                  style: TextStyle(
                    color: sel ? Colors.white : StudioTheme.textSecondary,
                    fontSize: 11,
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
                color: enabled ? StudioTheme.primaryLight : StudioTheme.textMuted,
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
