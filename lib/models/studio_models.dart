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

  DiaryPageItem clone() => DiaryPageItem(
        dateText: dateText,
        quote: quote,
        signText: signText,
        duration: duration,
        pauseDuration: pauseDuration,
      );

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
    required this.category,
    required this.accentHex,
    required this.sampleTitle,
    required this.sampleContent,
  });

  final String templateId;
  final String sceneType;
  final String name;
  final String subtitle;
  final String category; // 'Korporat' | 'Viral' | 'Story' | 'Tech'
  final String accentHex;
  final String sampleTitle;
  final String sampleContent;
}

const List<String> kOlipTemplateCategories = [
  'Semua',
  'Korporat',
  'Viral',
  'Story',
  'Tech',
];

const List<OlipTemplatePreset> kOlipTemplatePresets = [
  // Korporat
  OlipTemplatePreset(
    templateId: 'stat_counter',
    sceneType: 'stat_counter',
    name: 'Statistik KPI',
    subtitle: 'Metrik pertumbuhan bisnis',
    category: 'Korporat',
    accentHex: '#2563EB',
    sampleTitle: 'PERTUMBUHAN Q4',
    sampleContent: '+148% Efisiensi Operasional\n99.4% Target Tercapai\n24/7 Layanan Aktif',
  ),
  OlipTemplatePreset(
    templateId: 'before_after',
    sceneType: 'before_after',
    name: 'Before & After',
    subtitle: 'Perbandingan transformasi',
    category: 'Korporat',
    accentHex: '#10B981',
    sampleTitle: 'TRANSFORMASI PROSES',
    sampleContent: 'Sebelum: Manual 3 jam per laporan\nSesudah: Otomatis selesai 2 menit',
  ),
  OlipTemplatePreset(
    templateId: 'timeline_story',
    sceneType: 'timeline_story',
    name: 'Timeline Proyek',
    subtitle: 'Roadmap & milestone',
    category: 'Korporat',
    accentHex: '#3B82F6',
    sampleTitle: 'ROADMAP 2026',
    sampleContent: 'Q1: Riset & Arsitektur\nQ2: Pengembangan Inti\nQ3: Uji Coba & Rilis',
  ),
  OlipTemplatePreset(
    templateId: 'qna_card',
    sceneType: 'qna_card',
    name: 'Q&A Card',
    subtitle: 'Kartu tanya-jawab rapi',
    category: 'Korporat',
    accentHex: '#6366F1',
    sampleTitle: 'Bagaimana cara mulai?',
    sampleContent: 'Pilih template, isi teks adegan, atur durasi, lalu tekan Render untuk hasil MP4 9:16.',
  ),
  OlipTemplatePreset(
    templateId: 'checklist_todo',
    sceneType: 'checklist_todo',
    name: 'Checklist Target',
    subtitle: 'Daftar prioritas kerja',
    category: 'Korporat',
    accentHex: '#06B6D4',
    sampleTitle: 'Prioritas Hari Ini',
    sampleContent: 'Review laporan harian\nSinkronisasi tim proyek\nFinalisasi materi presentasi',
  ),
  OlipTemplatePreset(
    templateId: 'cinematic_title',
    sceneType: 'cinematic_title',
    name: 'Cinematic Title',
    subtitle: 'Opening presentasi elegan',
    category: 'Korporat',
    accentHex: '#EAB308',
    sampleTitle: 'BABAK BARU 2026',
    sampleContent: 'Sebuah kisah tentang inovasi, konsistensi, dan karya nyata.',
  ),

  // Viral
  OlipTemplatePreset(
    templateId: 'breaking_news',
    sceneType: 'breaking_news',
    name: 'Breaking News',
    subtitle: 'Gaya berita sorotan',
    category: 'Viral',
    accentHex: '#EF4444',
    sampleTitle: 'BREAKING UPDATE',
    sampleContent: 'Olip & Diary Video Studio kini hadir dengan 22 template modern dan render cepat!',
  ),
  OlipTemplatePreset(
    templateId: 'poll_versus',
    sceneType: 'poll_versus',
    name: 'Poll Versus',
    subtitle: 'Adu pilihan A vs B',
    category: 'Viral',
    accentHex: '#FE2C55',
    sampleTitle: 'PILIH MANA?',
    sampleContent: 'Tim Kerja Pagi (64%)\nTim Lembur Malam (36%)',
  ),
  OlipTemplatePreset(
    templateId: 'top_list',
    sceneType: 'top_list',
    name: 'Top List',
    subtitle: 'Daftar peringkat cepat',
    category: 'Viral',
    accentHex: '#A855F7',
    sampleTitle: 'Top 3 Kebiasaan Produktif',
    sampleContent: '1. Mulai dari tugas tersulit\n2. Fokus 25 menit tanpa distraksi\n3. Evaluasi 5 menit sebelum pulang',
  ),
  OlipTemplatePreset(
    templateId: 'countdown_intro',
    sceneType: 'countdown_intro',
    name: 'Countdown Intro',
    subtitle: 'Hitung mundur pembuka',
    category: 'Viral',
    accentHex: '#F97316',
    sampleTitle: 'SIAP MULAI?',
    sampleContent: 'Tiga rahasia penting yang wajib kamu tahu hari ini.',
  ),
  OlipTemplatePreset(
    templateId: 'receipt_struk',
    sceneType: 'receipt_struk',
    name: 'Receipt Struk',
    subtitle: 'Ringkasan ala struk',
    category: 'Viral',
    accentHex: '#14B8A6',
    sampleTitle: 'RINGKASAN HARI INI',
    sampleContent: 'Kopi Pagi ........ 1x\nFokus Kerja ...... 8j\nHasil Maksimal ... 100%',
  ),
  OlipTemplatePreset(
    templateId: 'neon_sign',
    sceneType: 'neon_sign',
    name: 'Neon Sign',
    subtitle: 'Tipografi sorot menyala',
    category: 'Viral',
    accentHex: '#FE2C55',
    sampleTitle: 'NEVER GIVE UP',
    sampleContent: 'Terus berkarya meski pelan, yang penting tidak berhenti.',
  ),

  // Story
  OlipTemplatePreset(
    templateId: 'quote_minimal',
    sceneType: 'quote_minimal',
    name: 'Quote Minimal',
    subtitle: 'Kutipan estetik modern',
    category: 'Story',
    accentHex: '#3B82F6',
    sampleTitle: 'Pengingat Hari Ini',
    sampleContent: 'Langkah kecil yang konsisten hari ini akan menjadi hasil besar di masa depan.',
  ),
  OlipTemplatePreset(
    templateId: 'diary_paper',
    sceneType: 'diary_paper',
    name: 'Diary Paper',
    subtitle: 'Kertas catatan hangat',
    category: 'Story',
    accentHex: '#F59E0B',
    sampleTitle: 'Catatan Malam',
    sampleContent: 'Terima kasih sudah bertahan sejauh ini.\nIstirahat sejenak, esok kita lanjut lagi.',
  ),
  OlipTemplatePreset(
    templateId: 'spiral_notebook',
    sceneType: 'spiral_notebook',
    name: 'Spiral Notebook',
    subtitle: 'Buku spiral 9:16',
    category: 'Story',
    accentHex: '#10B981',
    sampleTitle: '3 Hal Disyukuri',
    sampleContent: '1. Kesehatan hari ini\n2. Pekerjaan yang lancar\n3. Waktu bersama keluarga',
  ),
  OlipTemplatePreset(
    templateId: 'wa_chat',
    sceneType: 'wa_chat',
    name: 'WA Chat Story',
    subtitle: 'Simulasi chat cerita',
    category: 'Story',
    accentHex: '#22C55E',
    sampleTitle: 'Chat Singkat',
    sampleContent: 'A: Sudah coba studio video baru?\nB: Udah! Proses render videonya cepat banget.',
  ),
  OlipTemplatePreset(
    templateId: 'chat_dm',
    sceneType: 'chat_dm',
    name: 'DM Chat Story',
    subtitle: 'Percakapan DM modern',
    category: 'Story',
    accentHex: '#EC4899',
    sampleTitle: 'Direct Message',
    sampleContent: 'Hai, materi video sudah siap?\nSudah! Tinggal klik Render langsung jadi MP4.',
  ),
  OlipTemplatePreset(
    templateId: 'lyric_karaoke',
    sceneType: 'lyric_karaoke',
    name: 'Lyric Karaoke',
    subtitle: 'Teks lirik sorot baris',
    category: 'Story',
    accentHex: '#8B5CF6',
    sampleTitle: 'Lirik Pilihan',
    sampleContent: 'Terus melangkah menembus batas\nSetiap usaha takkan pernah sia-sia\nHari esok menanti karya terbaikmu',
  ),

  // Tech
  OlipTemplatePreset(
    templateId: 'glass_aurora',
    sceneType: 'glass_aurora',
    name: 'Glass Aurora',
    subtitle: 'Glassmorphism modern',
    category: 'Tech',
    accentHex: '#60A5FA',
    sampleTitle: 'EXECUTIVE BRIEF',
    sampleContent: 'Desain bersih, data terstruktur, dan siap dibagikan ke seluruh tim.',
  ),
  OlipTemplatePreset(
    templateId: 'ai_prompt',
    sceneType: 'ai_prompt',
    name: 'AI Prompt Card',
    subtitle: 'Gaya prompt & output AI',
    category: 'Tech',
    accentHex: '#818CF8',
    sampleTitle: 'Prompt: Ringkas Strategi',
    sampleContent: '1. Fokus pada kualitas produk\n2. Otomasi alur kerja berulang\n3. Ukur hasil tiap pekan',
  ),
  OlipTemplatePreset(
    templateId: 'hud_scanner',
    sceneType: 'hud_scanner',
    name: 'HUD Scanner',
    subtitle: 'Antarmuka data futuristik',
    category: 'Tech',
    accentHex: '#06B6D4',
    sampleTitle: 'SYSTEM ANALYSIS',
    sampleContent: 'STATUS: OPTIMAL\nLATENCY: 24ms\nOUTPUT: 1080x1920 30FPS',
  ),
  OlipTemplatePreset(
    templateId: 'asmr_code',
    sceneType: 'code',
    name: 'ASMR Code',
    subtitle: 'Ketikan kode modern',
    category: 'Tech',
    accentHex: '#38BDF8',
    sampleTitle: 'flutter_render_engine.dart',
    sampleContent: 'final res = await renderEngine.renderMp4(project);\nprint("Selesai: \${res.url}");',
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
    this.themeColor = '#2563EB',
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

  OlipSceneItem cloneWithId(String newId, String newName) => OlipSceneItem(
        id: newId,
        name: newName,
        sceneType: sceneType,
        title: title,
        subtitle: subtitle,
        content: content,
        durationInSeconds: durationInSeconds,
        themeColor: themeColor,
        transitionToNext: transitionToNext,
      );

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
