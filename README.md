# AIRTRACE Flutter UAS

Prototipe Android AIRTRACE dengan data IoT simulasi dan SQLite lokal. Tidak membutuhkan Laravel, server, atau database online.

## Fitur

### Mode Publik
- Beranda / ringkasan AQI
- Peta node sensor
- Riwayat grafik dan label validasi pembacaan
- Notifikasi peringatan simulasi
- Analisis dan prediksi sederhana
- Partisipasi publik (laporan kerusakan/usulan lokasi)
- Edukasi kualitas udara, termasuk arti label validasi
- Tentang AIRTRACE

### Mode Pengelola/Teknisi
- Peta node sensor
- Riwayat pembacaan
- Validasi dan mutu data
- Pencatatan pemeliharaan node
- Melihat laporan masyarakat dan mengubah statusnya

## Simulasi hak akses
Buka menu **Lainnya** → aktifkan **Mode Pengelola/Teknisi** → masukkan PIN demo `1234`.
Untuk kembali ke Mode Publik, nonaktifkan switch tersebut. Ini hanya simulasi alur hak akses di sisi aplikasi, bukan keamanan autentikasi produksi. Tanpa backend, pengguna yang menguasai perangkat dapat memodifikasi aplikasi atau database.

## Label validasi
- Hijau — **Terkalibrasi (simulasi)**: tingkat kepercayaan tinggi dalam skenario demo; bukan bukti kalibrasi instrumen.
- Biru — **Lolos pemeriksaan dasar**: lolos pemeriksaan rentang/kelengkapan simulasi, belum dibandingkan dengan instrumen referensi.
- Kuning — **Belum tervalidasi**: data belum melalui pemeriksaan mutu.

Status validasi disimpan terpisah dari kategori kualitas udara (`quality_status`).

## Menjalankan
```bash
flutter create . --platforms=android
flutter pub get
flutter run
```

Build APK:
```bash
flutter build apk --debug
```

Database `airtrace.db` dibuat otomatis pada penyimpanan aplikasi Android. Skema referensi tersedia di `database_schema.sql`. Versi database dinaikkan ke 2 untuk menambahkan kolom `validation_status`; instalasi lama akan dimigrasikan otomatis.

Seluruh pembacaan, status node, status validasi, prediksi, dan notifikasi adalah data simulasi lokal. Peta dasar OpenStreetMap memerlukan internet.
