import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../services/cloud_render_service.dart';

class OlipStudioTab extends StatefulWidget {
  const OlipStudioTab({super.key, required this.onVideoRendered});
  final ValueChanged<RenderedVideoRecord> onVideoRendered;

  @override
  State<OlipStudioTab> createState() => _OlipStudioTabState();
}

class _OlipStudioTabState extends State<OlipStudioTab> {
  final _service = CloudRenderService.instance;
  final _projectNameCtrl = TextEditingController(text: 'Video Olip 9:16');
  String _selectedTemplateId = kOlipTemplatePresets.first.templateId;
  bool _rendering = false;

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

  @override
  void dispose() {
    _projectNameCtrl.dispose();
    super.dispose();
  }

  void _applyTemplatePreset(OlipTemplatePreset preset) {
    setState(() {
      _selectedTemplateId = preset.templateId;
      _projectNameCtrl.text = preset.name;
      _scenes
        ..clear()
        ..add(
          OlipSceneItem(
            id: 'scene_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Adegan 1',
            sceneType: preset.sceneType,
            title: preset.sampleTitle,
            subtitle: preset.subtitle,
            content: preset.sampleContent,
            durationInSeconds: 6,
            themeColor: preset.accentHex,
          ),
        );
    });
  }

  void _addScene() {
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
  }

  Future<void> _editSceneDialog(int index) async {
    final s = _scenes[index];
    final titleCtrl = TextEditingController(text: s.title);
    final subCtrl = TextEditingController(text: s.subtitle);
    final contentCtrl = TextEditingController(text: s.content);
    String trans = _transitions.contains(s.transitionToNext) ? s.transitionToNext : 'fade';
    int dur = s.durationInSeconds;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: const Color(0xFF11172B),
          title: Text('Edit ${s.name}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Judul Adegan', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Subjudul', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Konten / Teks / Kode', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Durasi:', style: TextStyle(color: Colors.white70)),
                    Expanded(
                      child: Slider(
                        value: dur.toDouble(),
                        min: 3,
                        max: 20,
                        divisions: 17,
                        label: '${dur}s',
                        activeColor: const Color(0xFF00E5FF),
                        onChanged: (v) => setModal(() => dur = v.round()),
                      ),
                    ),
                    Text('${dur}s', style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w800)),
                  ],
                ),
                DropdownButtonFormField<String>(
                  initialValue: trans,
                  dropdownColor: const Color(0xFF11172B),
                  decoration: const InputDecoration(labelText: 'Transisi', border: OutlineInputBorder()),
                  items: _transitions.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(color: Colors.white)))).toList(),
                  onChanged: (v) => setModal(() => trans = v ?? 'fade'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        s.title = titleCtrl.text.trim();
        s.subtitle = subCtrl.text.trim();
        s.content = contentCtrl.text;
        s.durationInSeconds = dur;
        s.transitionToNext = trans;
      });
    }
    titleCtrl.dispose();
    subCtrl.dispose();
    contentCtrl.dispose();
  }

  Future<void> _renderOlip() async {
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

  @override
  Widget build(BuildContext context) {
    final totalSec = _scenes.fold<int>(0, (s, e) => s + e.durationInSeconds);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF10203D), Color(0xFF1A103D)]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.auto_awesome_motion_rounded, color: Color(0xFF00E5FF), size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OLIP VIDEO STUDIO',
                      style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Template Remotion 9:16 + Timeline Adegan -> Render Cloud Run',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        TextField(
          controller: _projectNameCtrl,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(labelText: 'Nama Proyek Video', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 14),

        const Text('PILIH TEMPLATE REMOTION', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
        const SizedBox(height: 8),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kOlipTemplatePresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final p = kOlipTemplatePresets[idx];
              final sel = p.templateId == _selectedTemplateId;
              return GestureDetector(
                onTap: () => _applyTemplatePreset(p),
                child: Container(
                  width: 142,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFF00E5FF).withValues(alpha: 0.16) : const Color(0xFF121629),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: sel ? const Color(0xFF00E5FF) : const Color(0xFF252D4A), width: sel ? 1.8 : 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: sel ? const Color(0xFF00E5FF) : Colors.white, fontWeight: FontWeight.w900, fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(p.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 10.5)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Text('TIMELINE (${_scenes.length} adegan • ${totalSec}s)', style: const TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const Spacer(),
            TextButton.icon(
              onPressed: _addScene,
              icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFF00E5FF)),
              label: const Text('Tambah Adegan', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 6),

        for (int i = 0; i < _scenes.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF121629),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF252D4A)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFF00E5FF).withValues(alpha: 0.18),
                  child: Text('${i + 1}', style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w900, fontSize: 12)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_scenes[i].title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
                      const SizedBox(height: 2),
                      Text(
                        '${_scenes[i].sceneType} • ${_scenes[i].durationInSeconds}s • ${_scenes[i].transitionToNext}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Adegan',
                  onPressed: () => _editSceneDialog(i),
                  icon: const Icon(Icons.edit_rounded, color: Color(0xFF00E5FF), size: 20),
                ),
                if (_scenes.length > 1)
                  IconButton(
                    tooltip: 'Hapus Adegan',
                    onPressed: () => setState(() => _scenes.removeAt(i)),
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                  ),
              ],
            ),
          ),

        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF00E5FF),
            foregroundColor: const Color(0xFF070B19),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _rendering ? null : _renderOlip,
          icon: _rendering
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
              : const Icon(Icons.rocket_launch_rounded),
          label: Text(
            _rendering ? 'RENDERING REMOTION DI CLOUD RUN...' : 'RENDER MP4 REMOTION (CLOUD RUN)',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}
