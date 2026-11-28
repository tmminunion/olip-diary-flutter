import 'package:flutter/material.dart';

import 'models/studio_models.dart';
import 'screens/diary_studio_tab.dart';
import 'screens/gallery_tab.dart';
import 'screens/olip_studio_tab.dart';
import 'services/cloud_render_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CloudRenderService.instance.init();
  runApp(const OlipDiaryStudioApp());
}

class OlipDiaryStudioApp extends StatelessWidget {
  const OlipDiaryStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Olip & Diary Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF080C1A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFFF59E0B),
          surface: Color(0xFF11162B),
        ),
      ),
      home: const StudioHomeShell(),
    );
  }
}

class StudioHomeShell extends StatefulWidget {
  const StudioHomeShell({super.key});

  @override
  State<StudioHomeShell> createState() => _StudioHomeShellState();
}

class _StudioHomeShellState extends State<StudioHomeShell> {
  final _service = CloudRenderService.instance;
  int _tab = 0;
  CloudHealthInfo? _health;
  List<RenderedVideoRecord> _history = const [];

  @override
  void initState() {
    super.initState();
    _refreshStatusAndHistory();
  }

  Future<void> _refreshStatusAndHistory() async {
    final results = await Future.wait([
      _service.checkHealth(),
      _service.loadHistory(),
    ]);
    if (!mounted) return;
    setState(() {
      _health = results[0] as CloudHealthInfo;
      _history = results[1] as List<RenderedVideoRecord>;
    });
  }

  Future<void> _openCloudSettings() async {
    final ctrl = TextEditingController(text: _service.baseUrl);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF11162B),
        title: const Text('Cloud Run Render Worker', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: const InputDecoration(
            labelText: 'Endpoint URL Cloud Run',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Simpan')),
        ],
      ),
    );
    if (saved == true) {
      await _service.setBaseUrl(ctrl.text);
      await _refreshStatusAndHistory();
    }
    ctrl.dispose();
  }

  void _onNewRender(RenderedVideoRecord rec) {
    _refreshStatusAndHistory();
    setState(() => _tab = 2);
  }

  @override
  Widget build(BuildContext context) {
    final online = _health?.online ?? false;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C1226),
        surfaceTintColor: Colors.transparent,
        title: const Row(
          children: [
            Icon(Icons.movie_filter_rounded, color: Color(0xFF00E5FF), size: 22),
            SizedBox(width: 8),
            Text('OLIP & DIARY STUDIO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1)),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: _openCloudSettings,
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (online ? const Color(0xFF10B981) : Colors.amber).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: online ? const Color(0xFF10B981) : Colors.amber),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_done_rounded, size: 14, color: online ? const Color(0xFF10B981) : Colors.amber),
                  const SizedBox(width: 5),
                  Text(
                    online ? 'Cloud Run' : 'Cek Cloud',
                    style: TextStyle(color: online ? const Color(0xFF10B981) : Colors.amber, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          DiaryStudioTab(onVideoRendered: _onNewRender),
          OlipStudioTab(onVideoRendered: _onNewRender),
          GalleryTab(history: _history, onRefresh: _refreshStatusAndHistory),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF0C1226),
        indicatorColor: const Color(0xFF00E5FF).withValues(alpha: 0.2),
        selectedIndex: _tab,
        onDestinationSelected: (idx) => setState(() => _tab = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book_rounded), label: 'Diary'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_motion_rounded), label: 'Olip'),
          NavigationDestination(icon: Icon(Icons.video_library_rounded), label: 'Hasil'),
        ],
      ),
    );
  }
}
