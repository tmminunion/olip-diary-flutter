import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/studio_models.dart';

class CloudHealthInfo {
  const CloudHealthInfo({
    required this.online,
    required this.service,
    required this.region,
  });

  final bool online;
  final String service;
  final String region;
}

class CloudRenderService {
  CloudRenderService._();
  static final CloudRenderService instance = CloudRenderService._();

  static const String defaultBaseUrl =
      'https://diary-studio-280833756345.asia-southeast2.run.app';
  static const String _urlKey = 'olip_diary_cloud_run_url_v1';
  static const String _historyKey = 'olip_diary_render_history_v1';

  String _baseUrl = defaultBaseUrl;
  String get baseUrl => _baseUrl;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_urlKey);
      if (saved != null && saved.trim().startsWith('http')) {
        _baseUrl = saved.trim().replaceAll(RegExp(r'/+$'), '');
      }
    } catch (_) {}
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (!clean.startsWith('http')) return;
    _baseUrl = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, clean);
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  String resolveMediaUrl(String urlOrPath) {
    if (urlOrPath.startsWith('http://') || urlOrPath.startsWith('https://')) {
      return urlOrPath;
    }
    if (urlOrPath.startsWith('/')) {
      return '$_baseUrl$urlOrPath';
    }
    return '$_baseUrl/out/$urlOrPath';
  }

  Future<CloudHealthInfo> checkHealth() async {
    try {
      final res = await http.get(_uri('/health')).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return CloudHealthInfo(
          online: true,
          service: '${data['service'] ?? 'Diary & Olip Render Engine'}',
          region: '${data['region'] ?? 'asia-southeast2'}',
        );
      }
    } catch (_) {}
    return const CloudHealthInfo(
      online: false,
      service: 'Server Render Tidak Terjangkau',
      region: '-',
    );
  }

  Future<List<DiaryPreset>> fetchDiaryPresets() async {
    final res = await http.get(_uri('/api/presets')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => DiaryPreset.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<AudioTrackItem>> fetchAudioList() async {
    final res = await http.get(_uri('/api/audio-list')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => AudioTrackItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<String> generateDiaryPreviewImage({
    required String dateText,
    required String quote,
    required String signText,
    required String fontName,
    required String paperStyle,
    required String inkColor,
  }) async {
    final res = await http
        .post(
          _uri('/api/generate-image'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'date_text': dateText,
            'quote': quote,
            'sign_text': signText,
            'font_name': fontName,
            'paper_style': paperStyle,
            'ink_color': inkColor,
          }),
        )
        .timeout(const Duration(seconds: 60));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || data['url'] == null) {
      throw Exception(data['message'] ?? 'Gagal membuat preview gambar');
    }
    return resolveMediaUrl('${data['url']}');
  }

  Future<RenderedVideoRecord> renderDiaryVideo({
    required String title,
    required List<DiaryPageItem> pages,
    required String fontName,
    required String paperStyle,
    required String inkColor,
    required String audioFile,
  }) async {
    final first = pages.first;
    final body = {
      'date_text': first.dateText,
      'quote': first.quote,
      'sign_text': first.signText,
      'font_name': fontName,
      'paper_style': paperStyle,
      'ink_color': inkColor,
      'audio_file': audioFile,
      'duration': first.duration,
      'pause_duration': first.pauseDuration,
      'pages': pages.map((p) => p.toJson()).toList(),
    };

    final res = await http
        .post(
          _uri('/api/generate-video'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(minutes: 4));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || data['status'] != 'success') {
      throw Exception(data['message'] ?? 'Render Diary gagal (HTTP ${res.statusCode})');
    }

    final relUrl = '${data['url'] ?? ''}';
    final rec = RenderedVideoRecord(
      id: 'diary_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      source: 'diary',
      remoteUrl: resolveMediaUrl(relUrl),
      relativePath: relUrl,
      createdAtIso: DateTime.now().toIso8601String(),
      durationSec: (data['duration'] as num?)?.toDouble(),
      engine: 'Diary Render Engine',
    );
    await saveHistoryRecord(rec);
    return rec;
  }

  Future<RenderedVideoRecord> renderOlipProject({
    required String projectName,
    required String templateId,
    required List<OlipSceneItem> scenes,
    String authorName = 'Aa Baim',
    String authorHandle = '@bungtemin',
    String audioTitle = '',
    String chatId = '',
  }) async {
    final jobId = 'fl_${DateTime.now().millisecondsSinceEpoch}';
    final project = {
      'id': jobId,
      'name': projectName,
      'title': projectName,
      'templateId': templateId,
      'aspectRatio': '9:16',
      'fps': 30,
      'width': 1080,
      'height': 1920,
      'authorName': authorName.trim().isEmpty ? 'Aa Baim' : authorName.trim(),
      'authorHandle': authorHandle.trim().isEmpty ? '@bungtemin' : authorHandle.trim(),
      if (audioTitle.trim().isNotEmpty) 'audioTitle': audioTitle.trim(),
      'scenes': scenes.map((s) => s.toJson()).toList(),
    };

    final res = await http
        .post(
          _uri('/api/render-job'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'jobId': jobId,
            'project': project,
            if (chatId.trim().isNotEmpty) 'chatId': chatId.trim(),
            'stream': false,
          }),
        )
        .timeout(const Duration(minutes: 5));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? data['error'] ?? 'Render Olip gagal (HTTP ${res.statusCode})');
    }

    final file = '${data['file'] ?? ''}';
    final rel = file.startsWith('/out/') ? file : '/out/$file';
    final rawEngine = '${data['engine'] ?? 'Olip Render Engine'}';
    final cleanEngine = rawEngine
        .replaceAll(RegExp(r'\s*\(?Cloud\s*Run\)?', caseSensitive: false), '')
        .trim();
    final rec = RenderedVideoRecord(
      id: jobId,
      title: projectName,
      source: 'olip',
      remoteUrl: resolveMediaUrl(rel),
      relativePath: rel,
      createdAtIso: DateTime.now().toIso8601String(),
      engine: cleanEngine.isEmpty ? 'Olip Render Engine' : cleanEngine,
    );
    await saveHistoryRecord(rec);
    return rec;
  }

  Future<String> downloadVideoToLocal(RenderedVideoRecord record) async {
    final res = await http.get(Uri.parse(record.remoteUrl)).timeout(const Duration(minutes: 2));
    if (res.statusCode != 200) {
      throw Exception('Gagal mengunduh video (HTTP ${res.statusCode})');
    }
    final dir = await getTemporaryDirectory();
    final safeName = record.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${dir.path}/$safeName.mp4');
    await file.writeAsBytes(res.bodyBytes, flush: true);
    await updateLocalPath(record.id, file.path);
    return file.path;
  }

  Future<void> sendToTelegram({
    required String relativePath,
    required String caption,
  }) async {
    final res = await http
        .post(
          _uri('/api/send-telegram'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'file_url': relativePath,
            'caption': caption,
          }),
        )
        .timeout(const Duration(seconds: 45));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || data['status'] != 'success') {
      throw Exception(data['message'] ?? data['error'] ?? 'Gagal kirim ke Telegram');
    }
  }

  Future<List<RenderedVideoRecord>> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => RenderedVideoRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistoryRecord(RenderedVideoRecord record) async {
    final list = await loadHistory();
    list.insert(0, record);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(list.take(30).map((e) => e.toJson()).toList()),
    );
  }

  Future<void> updateLocalPath(String id, String localPath) async {
    final list = await loadHistory();
    final updated = list.map((e) => e.id == id ? e.copyWith(localPath: localPath) : e).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(updated.map((e) => e.toJson()).toList()));
  }

  Future<void> deleteHistoryRecord(String id) async {
    final list = await loadHistory();
    list.removeWhere((e) => e.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }
}
