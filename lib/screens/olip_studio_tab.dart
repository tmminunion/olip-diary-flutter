import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';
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
  int _activeScene = 0;
  int _toolTab = 0; // 0: Edit Adegan, 1: Template, 2: Transisi & Durasi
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
      subtitle: 'Olip Video Studio',
      content: kOlipTemplatePresets.first.sampleContent,
      durationInSeconds: 6,
      themeColor: kOlipTemplatePresets.first.accentHex,
      transitionToNext: 'fade',
    ),
  ];

  static const _transitions = ['fade', 'slide_left', 'slide_right', 'slide_up', 'wipe', 'flip', 'none'];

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
      _playheadSec = start + 0.1;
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
          content: Text('Video Remotion selesai dirender di Cloud Run!'),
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
    final (visIdx, visProg) = _resolveSceneAt(_playheadSec);
    final total = _totalDuration;
    final curScene = _scenes[_activeScene];

    return Column(
      children: [
        // 1. CapCut / Canva Live 9:16 Remotion Stage
        Expanded(
          flex: 5,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [Color(0xFF101C36), Color(0xFF060914)],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                OlipLiveCanvas(
                  scene: _scenes[visIdx],
                  sceneProgress: visProg,
                  sceneIndex: visIdx,
                  totalScenes: _scenes.length,
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                    ),
                    onPressed: _rendering ? null : _renderOlip,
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

        // 2. CapCut Timeline Strip + Playhead Scrubber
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
                    icon: Icon(_playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded, color: const Color(0xFF00E5FF), size: 30),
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
                        activeColor: const Color(0xFF00E5FF),
                        inactiveColor: Colors.white12,
                        onChanged: (v) => setState(() {
                          _playing = false;
                          _playheadSec = v;
                        }),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tambah Adegan',
                    visualDensity: VisualDensity.compact,
                    onPressed: _addScene,
                    icon: const Icon(Icons.add_box_rounded, color: Color(0xFF00E5FF), size: 22),
                  ),
                ],
              ),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _scenes.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final s = _scenes[i];
                    final sel = i == _activeScene;
                    final playingHere = i == visIdx;
                    final accent = parseHexColor(s.themeColor);
                    return GestureDetector(
                      onTap: () => _selectScene(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: sel ? accent.withValues(alpha: 0.22) : const Color(0xFF171C32),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: playingHere ? accent : (sel ? Colors.white54 : Colors.white12),
                            width: playingHere ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'S${i + 1}: ${s.sceneType} (${s.durationInSeconds}s)',
                              style: TextStyle(color: sel ? accent : Colors.white70, fontSize: 11, fontWeight: FontWeight.w800),
                            ),
                            if (_scenes.length > 1 && sel) ...[
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _scenes.removeAt(i);
                                    _activeScene = (_activeScene - 1).clamp(0, _scenes.length - 1);
                                    _titleCtrl.text = _scenes[_activeScene].title;
                                    _subCtrl.text = _scenes[_activeScene].subtitle;
                                    _contentCtrl.text = _scenes[_activeScene].content;
                                  });
                                },
                                child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 15),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // 3. Bottom CapCut Tool Dock
        Expanded(
          flex: 4,
          child: Container(
            color: const Color(0xFF0A0D1A),
            child: Column(
              children: [
                Row(
                  children: [
                    _dockTab(0, Icons.edit_note_rounded, 'Adegan'),
                    _dockTab(1, Icons.dashboard_customize_rounded, 'Template'),
                    _dockTab(2, Icons.tune_rounded, 'Durasi'),
                  ],
                ),
                const Divider(height: 1, color: Colors.white10),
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
            border: Border(bottom: BorderSide(color: active ? const Color(0xFF00E5FF) : Colors.transparent, width: 2)),
          ),
          child: Column(
            children: [
              Icon(icon, size: 17, color: active ? const Color(0xFF00E5FF) : Colors.white54),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: active ? const Color(0xFF00E5FF) : Colors.white54, fontSize: 10.5, fontWeight: FontWeight.w800)),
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
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Judul Adegan', isDense: true, border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _subCtrl,
                  onChanged: (_) => setState(_syncActiveSceneFromInputs),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Subjudul', isDense: true, border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentCtrl,
            onChanged: (_) => setState(_syncActiveSceneFromInputs),
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(labelText: 'Konten / Teks / Kode (Live Preview)', isDense: true, border: OutlineInputBorder()),
          ),
        ],
      );
    }

    if (_toolTab == 1) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: kOlipTemplatePresets.map((p) {
          final sel = curScene.sceneType == p.sceneType;
          return ChoiceChip(
            selected: sel,
            selectedColor: const Color(0xFF00E5FF),
            backgroundColor: const Color(0xFF171C32),
            label: Text(p.name, style: TextStyle(color: sel ? Colors.black : Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w800)),
            onSelected: (_) => _applyTemplatePreset(p),
          );
        }).toList(),
      );
    }

    return Column(
      children: [
        TextField(
          controller: _projectNameCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: const InputDecoration(labelText: 'Nama Proyek', isDense: true, border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Durasi Adegan:', style: TextStyle(color: Colors.white70, fontSize: 12)),
            Expanded(
              child: Slider(
                value: curScene.durationInSeconds.toDouble(),
                min: 3,
                max: 20,
                divisions: 17,
                activeColor: const Color(0xFF00E5FF),
                onChanged: (v) => setState(() => curScene.durationInSeconds = v.round()),
              ),
            ),
            Text('${curScene.durationInSeconds}s', style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w900)),
          ],
        ),
        DropdownButtonFormField<String>(
          initialValue: _transitions.contains(curScene.transitionToNext) ? curScene.transitionToNext : 'fade',
          dropdownColor: const Color(0xFF121629),
          decoration: const InputDecoration(labelText: 'Transisi ke Adegan Berikutnya', isDense: true, border: OutlineInputBorder()),
          items: _transitions.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
          onChanged: (v) => setState(() => curScene.transitionToNext = v ?? 'fade'),
        ),
      ],
    );
  }
}
