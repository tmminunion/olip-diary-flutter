import 'package:flutter/material.dart';

import 'models/studio_models.dart';
import 'screens/diary_studio_tab.dart';
import 'screens/gallery_tab.dart';
import 'screens/olip_studio_tab.dart';
import 'services/cloud_render_service.dart';
import 'theme/studio_theme.dart';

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
      theme: StudioTheme.buildTheme(),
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

  Future<void> _openRenderSettings() async {
    final ctrl = TextEditingController(text: _service.baseUrl);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: StudioTheme.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: StudioTheme.borderSubtle),
        ),
        title: const Row(
          children: [
            Icon(Icons.dns_rounded, color: StudioTheme.primaryLight, size: 20),
            SizedBox(width: 8),
            Text(
              'Pengaturan Server Render',
              style: TextStyle(
                color: StudioTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: StudioTheme.textPrimary, fontSize: 13),
          decoration: const InputDecoration(
            labelText: 'URL Server Render',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal', style: TextStyle(color: StudioTheme.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: StudioTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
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
    final statusColor = online ? StudioTheme.success : StudioTheme.warning;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(54),
        child: Container(
          decoration: const BoxDecoration(
            color: StudioTheme.bgSurface,
            border: Border(
              bottom: BorderSide(color: StudioTheme.borderSubtle, width: 1),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [StudioTheme.primary, Color(0xFF1D4ED8)],
                      ),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.movie_filter_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Olip & Diary',
                    style: TextStyle(
                      color: StudioTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: StudioTheme.bgElevated,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: StudioTheme.borderSubtle),
                    ),
                    child: const Text(
                      'STUDIO',
                      style: TextStyle(
                        color: StudioTheme.textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _openRenderSettings,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusColor.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Render',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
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
        ),
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          DiaryStudioTab(onVideoRendered: _onNewRender),
          OlipStudioTab(onVideoRendered: _onNewRender),
          GalleryTab(history: _history, onRefresh: _refreshStatusAndHistory),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: StudioTheme.bgSurface,
          border: Border(top: BorderSide(color: StudioTheme.borderSubtle, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60,
            child: Row(
              children: [
                _navItem(0, Icons.menu_book_rounded, 'Diary'),
                _navItem(1, Icons.auto_awesome_motion_rounded, 'Olip'),
                _navItem(2, Icons.video_library_rounded, 'Hasil', badgeCount: _history.length),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData icon, String label, {int badgeCount = 0}) {
    final active = _tab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = idx),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: active
                        ? StudioTheme.primary.withValues(alpha: 0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: active ? StudioTheme.primaryLight : StudioTheme.textMuted,
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: 6,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: StudioTheme.renderCta,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: active ? StudioTheme.textPrimary : StudioTheme.textMuted,
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
