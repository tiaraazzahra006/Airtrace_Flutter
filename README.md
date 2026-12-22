# AIRTRACE Mobile (Flutter + SQLite)

Prototipe Android untuk UAS Pemrograman Mobile berdasarkan gagasan PKM-GFT AIRTRACE. Semua data sensor dan status perangkat adalah **simulasi/dummy**.

## Fitur
- Dashboard ringkasan AQI demo dan daftar node.
- Peta node simulasi Banjarbaru, Banjarmasin, Martapura, dan Liang Anggang (tile peta memerlukan internet).
- Detail node: PM2.5, PM10, CO, NO2, SO2, O3, suhu, kelembapan, status koneksi, daya, firmware, pemeliharaan.
- Riwayat PM2.5 berbentuk grafik.
- Simulasi pembacaan baru otomatis setiap 20 detik dan melalui tombol sync.
- Notifikasi dalam aplikasi berdasarkan ambang demo.
- Label validasi data, analisis tren/estimasi sederhana, laporan publik, catatan pemeliharaan, edukasi, dan halaman tentang.
- SQLite otomatis dibuat dan diisi seed data pada peluncuran pertama.

## Menjalankan
1. Install Flutter SDK dan Android SDK.
2. Ekstrak folder project.
3. Buat scaffold Android standar di folder project (karena arsip berisi source aplikasi, bukan folder Gradle hasil generate):

```bash
flutter create . --platforms=android
```

4. Dari terminal pada folder project jalankan:

```bash
flutter doctor
flutter pub get
flutter run
```

Untuk APK debug:

```bash
flutter build apk --debug
```

APK berada di `build/app/outputs/flutter-apk/app-debug.apk`.

## Database
Database SQLite dibuat otomatis pada perangkat dengan nama `airtrace.db`.

Tabel:
- `nodes`: metadata node dan status perangkat.
- `readings`: data deret waktu hasil simulasi.
- `notifications`: peringatan simulasi.
- `reports`: laporan masyarakat.
- `maintenance`: catatan pemeliharaan.

Tidak perlu membuat database secara manual atau menginstal MySQL. Untuk mengulang seed awal, hapus data aplikasi dari Android (Settings > Apps > AIRTRACE Mobile > Storage > Clear data) atau uninstall lalu install ulang.

## Catatan teknis dan batasan
- AQI dihitung dengan pendekatan demo `PM2.5 x 2`, bukan rumus AQI resmi. Jangan gunakan untuk keputusan kesehatan.
- Estimasi tren adalah kalkulasi sederhana dari enam pembacaan terakhir, bukan model prediksi tervalidasi.
- Label `Terkalibrasi (simulasi)` hanya label demonstrasi. Kalibrasi nyata perlu pembandingan terhadap instrumen referensi.
- Notifikasi tampil di dalam aplikasi; belum memakai push notification sistem Android.
- Peta OpenStreetMap memerlukan koneksi internet. Data sensor/database tetap lokal.
- Simulasi otomatis berjalan selama aplikasi aktif. Tidak berjalan di background ketika aplikasi ditutup.

## Dependensi
`sqflite`, `path`, `fl_chart`, `flutter_map`, `latlong2`.
