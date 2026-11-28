import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';
import '../theme/studio_theme.dart';
import '../widgets/live_studio_preview.dart';

enum _OlipTool { templates, scenes, transitions, style, author }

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
  final _authorNameCtrl = TextEditingController(text: 'Aa Baim');
  final _authorHandleCtrl = TextEditingController(text: '@bungtemin');
  final _audioTitleCtrl = TextEditingController(text: 'Lo-Fi Studio Vibe');

  String _selectedTemplateId = kOlipTemplatePresets.first.templateId;
  String _selectedCategory = 'Semua';
  int _activeScene = 0;

  // Olip Studio clean mode: inspector drawer hidden by default (null), opens on demand!
  _OlipTool? _activeTool;
  bool _isFullscreen = false;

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
    ('flip', 'Flip 3D'),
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
    _authorNameCtrl.dispose();
    _authorHandleCtrl.dispose();
    _audioTitleCtrl.dispose();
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

  void _toggleTool(_OlipTool tool) {
    setState(() {
      _isFullscreen = false;
      _activeTool = _activeTool == tool ? null : tool;
    });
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
    setState(() {
      _rendering = true;
      _activeTool = null;
    });
    try {
      final rec = await _service.renderOlipProject(
        projectName: _projectNameCtrl.text.trim().isEmpty ? 'Olip Video' : _projectNameCtrl.text.trim(),
        templateId: _selectedTemplateId,
        scenes: _scenes,
        authorName: _authorNameCtrl.text,
        authorHandle: _authorHandleCtrl.text,
        audioTitle: _audioTitleCtrl.text,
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

  String _drawerTitle(_OlipTool tool) {
    return switch (tool) {
      _OlipTool.templates => 'Pilih Template (${kOlipTemplatePresets.length})',
      _OlipTool.scenes => 'Edit Naskah • Adegan ${_activeScene + 1}',
      _OlipTool.transitions => 'Durasi & Transisi Adegan',
      _OlipTool.style => 'Proyek, Warna & Audio',
      _OlipTool.author => 'Profil Kreator',
    };
  }

  @override
  Widget build(BuildContext context) {
    final (visIdx, visProg) = _resolveSceneAt(_playheadSec);
    final total = _totalDuration;
    final curScene = _scenes[_activeScene];
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 60;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDrawerHeight = keyboardOpen
            ? (constraints.maxHeight * 0.62).clamp(150.0, 320.0)
            : (constraints.maxHeight * 0.44).clamp(170.0, 310.0);

        return Column(
          children: [
        // 1. Clean Full-Focus 9:16 Stage (expands automatically when inspector is closed!)
        Expanded(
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
                  onTap: () {
                    if (_activeTool != null) {
                      setState(() => _activeTool = null);
                    } else {
                      setState(() => _playing = !_playing);
                    }
                  },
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
                          width: 48,
                          height: 48,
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
                // Top-Left Clean Pill + Full/Edit Toggle
                Positioned(
                  top: 2,
                  left: 2,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: StudioTheme.bgGlass,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Text(
                          '9:16  •  S${visIdx + 1}/${_scenes.length}',
                          style: const TextStyle(
                            color: StudioTheme.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => setState(() {
                          _isFullscreen = !_isFullscreen;
                          if (_isFullscreen) _activeTool = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: StudioTheme.bgGlass,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isFullscreen ? Icons.edit_rounded : Icons.fullscreen_rounded,
                                size: 13,
                                color: StudioTheme.primaryLight,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isFullscreen ? 'Edit' : 'Full',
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
                    ],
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
              ],
            ),
          ),
        ),

        // 2. Slim Timeline & Slide-Up Inspector (Hidden in Fullscreen)
        if (!_isFullscreen) ...[
          if (!keyboardOpen)
            Container(
            decoration: const BoxDecoration(
              color: StudioTheme.bgSurface,
              border: Border(
                top: BorderSide(color: StudioTheme.borderSubtle),
                bottom: BorderSide(color: StudioTheme.borderSubtle),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(10, 3, 10, 7),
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
                        size: 21,
                      ),
                    ),
                    Text(
                      '${_fmt(_playheadSec)} / ${_fmt(total)}',
                      style: const TextStyle(
                        color: StudioTheme.textSecondary,
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 2.6,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 11),
                        ),
                        child: Slider(
                          value: _playheadSec.clamp(0.0, total > 0 ? total : 1.0),
                          max: total > 0 ? total : 1.0,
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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: StudioTheme.bgElevated,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: StudioTheme.borderSubtle),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded, size: 13, color: StudioTheme.primaryLight),
                            SizedBox(width: 2),
                            Text(
                              'Adegan',
                              style: TextStyle(
                                color: StudioTheme.textPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 40,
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
                              width: 118,
                              decoration: BoxDecoration(
                                color: sel ? StudioTheme.bgElevated : StudioTheme.bgCard,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: playingHere
                                      ? StudioTheme.renderCta
                                      : (sel ? StudioTheme.textPrimary : StudioTheme.borderSubtle),
                                  width: playingHere || sel ? 1.4 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 2.8,
                                    decoration: BoxDecoration(
                                      color: accent,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                Text(
                                                  s.title.isEmpty ? s.sceneType : s.title,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: StudioTheme.textMuted,
                                                    fontSize: 8.5,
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
                                                size: 13,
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
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () {
                                  _selectScene(i);
                                  _toggleTool(_OlipTool.transitions);
                                },
                                child: Container(
                                  width: 19,
                                  height: 19,
                                  decoration: BoxDecoration(
                                    color: StudioTheme.bgCard,
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(color: StudioTheme.borderSubtle),
                                  ),
                                  child: const Icon(
                                    Icons.compare_arrows_rounded,
                                    size: 11,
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

          // 3. On-Demand Slide-Up Inspector Drawer (hidden when _activeTool == null!)
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _activeTool == null
                ? const SizedBox.shrink()
                : Container(
                    width: double.infinity,
                    constraints: BoxConstraints(maxHeight: maxDrawerHeight),
                    decoration: const BoxDecoration(
                      color: StudioTheme.bgCanvas,
                      border: Border(bottom: BorderSide(color: StudioTheme.borderSubtle)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drawer Header with "Selesai" button (Olip Studio signature)
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                          decoration: const BoxDecoration(
                            color: StudioTheme.bgSurface,
                            border: Border(bottom: BorderSide(color: StudioTheme.borderSubtle)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _drawerTitle(_activeTool!),
                                style: const TextStyle(
                                  color: StudioTheme.primaryLight,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => setState(() => _activeTool = null),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: StudioTheme.bgElevated,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(color: StudioTheme.borderSubtle),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_rounded, size: 13, color: StudioTheme.success),
                                      SizedBox(width: 4),
                                      Text(
                                        'Selesai',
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
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(12),
                            child: _buildInspectorBody(curScene),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),

          // 4. Clean Olip Studio Bottom Icon Deck (54px)
          Container(
            height: 54,
            color: StudioTheme.bgSurface,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                _deckBtn(_OlipTool.templates, Icons.auto_awesome_outlined, 'Template'),
                _deckBtn(_OlipTool.scenes, Icons.edit_note_rounded, 'Naskah'),
                _deckBtn(_OlipTool.transitions, Icons.movie_filter_outlined, 'Transisi'),
                _deckBtn(_OlipTool.style, Icons.palette_outlined, 'Gaya'),
                _deckBtn(_OlipTool.author, Icons.person_outline_rounded, 'Kreator'),
              ],
            ),
          ),
        ],
      ],
        );
      },
    );
  }

  Widget _deckBtn(_OlipTool tool, IconData icon, String label) {
    final active = _activeTool == tool;
    return Expanded(
      child: InkWell(
        onTap: () => _toggleTool(tool),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          decoration: BoxDecoration(
            color: active ? StudioTheme.primary.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? StudioTheme.primaryLight.withValues(alpha: 0.5) : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: active ? StudioTheme.primaryLight : StudioTheme.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: active ? StudioTheme.textPrimary : StudioTheme.textMuted,
                  fontSize: 9.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInspectorBody(OlipSceneItem curScene) {
    switch (_activeTool) {
      case _OlipTool.templates:
        final filtered = _selectedCategory == 'Semua'
            ? kOlipTemplatePresets
            : kOlipTemplatePresets.where((p) => p.category == _selectedCategory).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 28,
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: sel ? StudioTheme.primary : StudioTheme.bgCard,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: sel ? Colors.white : StudioTheme.textSecondary,
                            fontSize: 10.5,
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                              width: 7,
                              height: 26,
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
                                      fontSize: 11,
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

      case _OlipTool.scenes:
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _titleCtrl,
                    onChanged: (_) => setState(_syncActiveSceneFromInputs),
                    style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
                    decoration: const InputDecoration(labelText: 'Judul Adegan'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _subCtrl,
                    onChanged: (_) => setState(_syncActiveSceneFromInputs),
                    style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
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
              style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
              decoration: const InputDecoration(labelText: 'Naskah / Konten / Kode'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _miniActionBtn(icon: Icons.copy_rounded, label: 'Duplikat', onTap: _duplicateActiveScene),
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

      case _OlipTool.transitions:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Durasi Adegan',
                  style: TextStyle(color: StudioTheme.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600),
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
                    style: const TextStyle(color: StudioTheme.primaryLight, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'EFEK TRANSISI ANTAR ADEGAN',
              style: TextStyle(
                color: StudioTheme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _transitions.map((t) {
                final sel = curScene.transitionToNext == t.$1;
                return GestureDetector(
                  onTap: () => setState(() => curScene.transitionToNext = t.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel ? StudioTheme.primary : StudioTheme.bgCard,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: sel ? StudioTheme.primaryLight : StudioTheme.borderSubtle),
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

      case _OlipTool.style:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _projectNameCtrl,
                    style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
                    decoration: const InputDecoration(labelText: 'Nama Proyek'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _audioTitleCtrl,
                    style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
                    decoration: const InputDecoration(labelText: 'Label Soundtrack'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'WARNA AKSEN ADEGAN',
              style: TextStyle(
                color: StudioTheme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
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
          ],
        );

      case _OlipTool.author:
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _authorNameCtrl,
                style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
                decoration: const InputDecoration(labelText: 'Nama Kreator'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _authorHandleCtrl,
                style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 12.5),
                decoration: const InputDecoration(labelText: 'Handle Medsos'),
              ),
            ),
          ],
        );

      case null:
        return const SizedBox.shrink();
    }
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
              Icon(icon, size: 14, color: enabled ? StudioTheme.primaryLight : StudioTheme.textMuted),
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
