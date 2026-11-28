# Olip & Diary Video Studio (Flutter)

Aplikasi Flutter gabungan **Diary Motion Studio** (PIL + FFmpeg) dan **Olip Video Studio** (Remotion 9:16) yang merender video MP4 langsung melalui Google Cloud Run (`asia-southeast2`).

## Fitur Utama
- **Diary Studio**: Editor multi-halaman, preset & musik BGM langsung dari Cloud Run, preview gambar, dan render MP4.
- **Olip Studio**: 10+ template Remotion siap pakai, editor timeline adegan (judul, subjudul, konten, durasi, transisi), dan render MP4 via `/api/render-job`.
- **Galeri Hasil**: Preview MP4 in-app (`video_player`), Share ke medsos (`share_plus`), kirim ke Telegram (`/api/send-telegram`), dan pengaturan endpoint Cloud Run.
