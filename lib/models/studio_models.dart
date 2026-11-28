class DiaryPreset {
  const DiaryPreset({
    required this.id,
    required this.title,
    required this.category,
    required this.dateText,
    required this.quote,
    required this.signText,
    required this.fontName,
    required this.paperStyle,
    required this.inkColor,
    required this.duration,
    required this.audioFile,
  });

  final String id;
  final String title;
  final String category;
  final String dateText;
  final String quote;
  final String signText;
  final String fontName;
  final String paperStyle;
  final String inkColor;
  final int duration;
  final String audioFile;

  factory DiaryPreset.fromJson(Map<String, dynamic> map) {
    return DiaryPreset(
      id: '${map['id'] ?? ''}',
      title: '${map['title'] ?? 'Preset'}',
      category: '${map['category'] ?? 'Umum'}',
      dateText: '${map['date_text'] ?? 'Hari Ini'}',
      quote: '${map['quote'] ?? ''}',
      signText: '${map['sign_text'] ?? ''}',
      fontName: '${map['font_name'] ?? 'caveat'}',
      paperStyle: '${map['paper_style'] ?? 'ruled'}',
      inkColor: '${map['ink_color'] ?? '#1a368a'}',
      duration: (map['duration'] as num?)?.toInt() ?? 15,
      audioFile: '${map['audio_file'] ?? ''}',
    );
  }
}

class DiaryPageItem {
  DiaryPageItem({
    required this.dateText,
    required this.quote,
    required this.signText,
    this.duration = 12,
    this.pauseDuration = 3,
  });

  String dateText;
  String quote;
  String signText;
  int duration;
  int pauseDuration;

  Map<String, dynamic> toJson() => {
        'date_text': dateText,
        'quote': quote,
        'sign_text': signText,
        'duration': duration,
        'pause_duration': pauseDuration,
      };
}

class AudioTrackItem {
  const AudioTrackItem({required this.id, required this.title});
  final String id;
  final String title;

  factory AudioTrackItem.fromJson(Map<String, dynamic> map) => AudioTrackItem(
        id: '${map['id'] ?? ''}',
        title: '${map['title'] ?? map['id'] ?? ''}',
      );
}

class OlipTemplatePreset {
  const OlipTemplatePreset({
    required this.templateId,
    required this.sceneType,
    required this.name,
    required this.subtitle,
    required this.accentHex,
    required this.sampleTitle,
    required this.sampleContent,
  });

  final String templateId;
  final String sceneType;
  final String name;
  final String subtitle;
  final String accentHex;
  final String sampleTitle;
  final String sampleContent;
}

const List<OlipTemplatePreset> kOlipTemplatePresets = [
  OlipTemplatePreset(
    templateId: 'quote_minimal',
    sceneType: 'quote_minimal',
    name: 'Quote Minimal',
    subtitle: 'Kutipan estetik modern',
    accentHex: '#00E5FF',
    sampleTitle: 'Pengingat Hari Ini',
    sampleContent: 'Langkah kecil yang konsisten hari ini akan menjadi hasil besar di masa depan.',
  ),
  OlipTemplatePreset(
    templateId: 'diary_paper',
    sceneType: 'diary_paper',
    name: 'Diary Paper',
    subtitle: 'Kertas catatan hangat',
    accentHex: '#F59E0B',
    sampleTitle: 'Catatan Malam',
    sampleContent: 'Terima kasih sudah bertahan sejauh ini.\nIstirahat sejenak, esok kita lanjut lagi.',
  ),
  OlipTemplatePreset(
    templateId: 'spiral_notebook',
    sceneType: 'spiral_notebook',
    name: 'Spiral Notebook',
    subtitle: 'Buku spiral 9:16',
    accentHex: '#10B981',
    sampleTitle: '3 Hal Disyukuri',
    sampleContent: '1. Kesehatan hari ini\n2. Pekerjaan yang lancar\n3. Waktu bersama keluarga',
  ),
  OlipTemplatePreset(
    templateId: 'asmr_code',
    sceneType: 'code',
    name: 'ASMR Code',
    subtitle: 'Ketikan kode neon',
    accentHex: '#38BDF8',
    sampleTitle: 'flutter_cloud_render.dart',
    sampleContent: 'final res = await cloudRun.renderMp4(project);\nprint("Selesai: \${res.url}");',
  ),
  OlipTemplatePreset(
    templateId: 'breaking_news',
    sceneType: 'breaking_news',
    name: 'Breaking News',
    subtitle: 'Gaya berita viral',
    accentHex: '#EF4444',
    sampleTitle: 'BREAKING UPDATE',
    sampleContent: 'Olip & Diary Video Studio kini hadir di Flutter dengan render Cloud Run Jakarta!',
  ),
  OlipTemplatePreset(
    templateId: 'top_list',
    sceneType: 'top_list',
    name: 'Top List',
    subtitle: 'Daftar peringkat cepat',
    accentHex: '#A855F7',
    sampleTitle: 'Top 3 Kebiasaan Produktif',
    sampleContent: '1. Mulai dari tugas tersulit\n2. Fokus 25 menit tanpa distraksi\n3. Evaluasi 5 menit sebelum tidur',
  ),
  OlipTemplatePreset(
    templateId: 'wa_chat',
    sceneType: 'wa_chat',
    name: 'WA Chat Story',
    subtitle: 'Simulasi chat cerita',
    accentHex: '#22C55E',
    sampleTitle: 'Chat Singkat',
    sampleContent: 'A: Sudah coba studio video baru?\nB: Udah! Render langsung di Cloud Run cepat banget.',
  ),
  OlipTemplatePreset(
    templateId: 'cinematic_title',
    sceneType: 'cinematic_title',
    name: 'Cinematic Title',
    subtitle: 'Opening film dramatis',
    accentHex: '#EAB308',
    sampleTitle: 'BABAK BARU 2026',
    sampleContent: 'Sebuah kisah tentang proses, ketekunan, dan karya nyata.',
  ),
  OlipTemplatePreset(
    templateId: 'checklist_todo',
    sceneType: 'checklist_todo',
    name: 'Checklist Todo',
    subtitle: 'Daftar target harian',
    accentHex: '#06B6D4',
    sampleTitle: 'Target Hari Ini',
    sampleContent: 'Bangun pagi & olahraga\nSelesaikan proyek utama\nBaca buku 20 menit',
  ),
  OlipTemplatePreset(
    templateId: 'neon_sign',
    sceneType: 'neon_sign',
    name: 'Neon Sign',
    subtitle: 'Tipografi neon menyala',
    accentHex: '#FF2D78',
    sampleTitle: 'NEVER GIVE UP',
    sampleContent: 'Terus berkarya meski pelan, yang penting tidak berhenti.',
  ),
];

class OlipSceneItem {
  OlipSceneItem({
    required this.id,
    required this.name,
    required this.sceneType,
    required this.title,
    required this.subtitle,
    required this.content,
    this.durationInSeconds = 6,
    this.themeColor = '#00E5FF',
    this.transitionToNext = 'fade',
  });

  final String id;
  String name;
  String sceneType;
  String title;
  String subtitle;
  String content;
  int durationInSeconds;
  String themeColor;
  String transitionToNext;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sceneType': sceneType,
        'title': title,
        'subtitle': subtitle,
        'content': content,
        'durationInSeconds': durationInSeconds,
        'themeColor': themeColor,
        'transitionToNext': transitionToNext,
      };
}

class RenderedVideoRecord {
  const RenderedVideoRecord({
    required this.id,
    required this.title,
    required this.source, // 'diary' | 'olip'
    required this.remoteUrl,
    required this.relativePath,
    required this.createdAtIso,
    this.localPath,
    this.durationSec,
    this.engine,
  });

  final String id;
  final String title;
  final String source;
  final String remoteUrl;
  final String relativePath;
  final String createdAtIso;
  final String? localPath;
  final double? durationSec;
  final String? engine;

  RenderedVideoRecord copyWith({String? localPath}) => RenderedVideoRecord(
        id: id,
        title: title,
        source: source,
        remoteUrl: remoteUrl,
        relativePath: relativePath,
        createdAtIso: createdAtIso,
        localPath: localPath ?? this.localPath,
        durationSec: durationSec,
        engine: engine,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'source': source,
        'remoteUrl': remoteUrl,
        'relativePath': relativePath,
        'createdAtIso': createdAtIso,
        'localPath': localPath,
        'durationSec': durationSec,
        'engine': engine,
      };

  factory RenderedVideoRecord.fromJson(Map<String, dynamic> map) =>
      RenderedVideoRecord(
        id: '${map['id'] ?? ''}',
        title: '${map['title'] ?? 'Video Render'}',
        source: '${map['source'] ?? 'diary'}',
        remoteUrl: '${map['remoteUrl'] ?? ''}',
        relativePath: '${map['relativePath'] ?? ''}',
        createdAtIso: '${map['createdAtIso'] ?? ''}',
        localPath: map['localPath'] as String?,
        durationSec: (map['durationSec'] as num?)?.toDouble(),
        engine: map['engine'] as String?,
      );
}
