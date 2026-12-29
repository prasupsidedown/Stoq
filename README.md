# STOQ

Frontend MVP Flutter/Dart untuk operasional stok dan distribusi pada Tech League. Aplikasi mengikuti desain FigCraft untuk Android, iOS, dan web. Demo dapat dijalankan tanpa server: login, transaksi lintas peran, dan hasil AI memakai simulasi lokal. API, autentikasi, dan penyimpanan transaksi produksi belum terhubung.

## Menjalankan demo

Gunakan Flutter `>=3.44.0` dengan Dart `>=3.12.2 <4.0.0`. Dari root repo:

```sh
flutter pub get
flutter run -d chrome
```

Untuk Android atau iOS, jalankan `flutter devices`, lalu `flutter run -d <id-perangkat>`. iOS Simulator memerlukan macOS dan Xcode.

Di layar login, pilih **Demo Toko**, **Demo Sales**, atau **Demo Supervisor**, lalu tekan **Masuk** tanpa kata sandi. Berganti peran tidak menghapus transaksi selama aplikasi masih berjalan. Memilih skenario lain lewat **Skenario handoff** mengulang data demo. Status onboarding tersimpan di perangkat secara terpisah.

Alur uji singkat: Toko membuat permintaan **Kopi Sachet 20 g** → Supervisor menyusun dan menyetujui rencana di **AI Agent** → Sales mencatat penyerahan → Toko mengonfirmasi penerimaan. Lihat [handoff FigCraft](docs/handoff-mvp.md) untuk rute per peran, variasi kosong/gagal, alur retur, dan cara memeriksa hasilnya.

## Struktur kode

| Bagian | Tanggung jawab |
| --- | --- |
| [`lib/presentation/`](lib/presentation/) | Dashboard, navigasi, dan form Toko, Sales, serta Supervisor. [`lib/LoginScreen.dart`](lib/LoginScreen.dart) menangani layar masuk. |
| [`lib/operations/domain/`](lib/operations/domain/) | Model transaksi Toko, penugasan Sales, dan keputusan Supervisor. |
| [`lib/operations/application/`](lib/operations/application/) | `StockOperations` mengoordinasikan perubahan lintas peran, seperti persetujuan yang menerbitkan tugas dan penerimaan yang menambah stok aktual. |
| [`lib/operations/data/`](lib/operations/data/) | `DemoWorkspace`, data awal, simulasi respons, dan pembacaan foto lampiran. |

Lapisan domain dan aplikasi tidak mengimpor Flutter atau data demo. Dashboard masih membaca state dari `DemoWorkspace` dan memanggil `StockOperations` secara langsung. Untuk data server, sambungkan sumber data pada batas tersebut tanpa memindahkan panggilan HTTP ke widget.

## Menghubungkan ke backend

Mulai dari kontrak API staging bersama tim backend. Repo ini belum punya klien HTTP, URL API yang bisa dikonfigurasi, atau spesifikasi endpoint. Nama seperti `saveToko` di bawah adalah operasi Dart saat ini. Tim backend menentukan URL, metode HTTP, skema JSON, dan mekanisme autentikasinya.

1. **Sambungkan login.** Gunakan `LoginScreen.onLogin` sebagai titik masuk pengiriman email dan kata sandi. Callback saat ini bertipe `void` dan belum menangani hasil asinkron. Hubungkan pengelola sesi pada kedua jalur masuk ke login (splash dan onboarding), tampilkan status memuat/gagal, lalu arahkan pengguna sesuai peran dan cakupan dari server. Pisahkan pemilih akun demo dari build produksi. Saat keluar atau sesi kedaluwarsa, hapus data sesi sebelum kembali ke login.
2. **Ganti sumber data dashboard.** Buat adapter API di `lib/operations/data/` dan petakan respons JSON ke model yang dibaca layar. Suntikkan sumber data saat membuka [`DashboardScreen`](lib/presentation/dashboard_screen.dart) sebagai pengganti ketergantungan langsung pada `DemoWorkspace` untuk mode server. Pertahankan implementasi demo untuk uji widget. Pakai satu konfigurasi URL dasar yang dapat dibedakan antara staging dan produksi. Jangan menyimpan rahasia backend di aplikasi.
3. **Sambungkan operasi per peran.** Mulai dari login dan baca daftar, lalu hubungkan satu alur lengkap permintaan sampai penerimaan. Ganti juga angka, nama, serta kiriman contoh yang masih berasal dari UI atau data demo. Panggil operasi simpan secara asinkron dan tampilkan bukti dari server setelah berhasil.

| Area | Rujukan Flutter | Data dan tindakan yang perlu disediakan backend |
| --- | --- | --- |
| Toko | [`toko_flow.dart`](lib/presentation/toko/toko_flow.dart), `saveToko` | Baca katalog, stok, permintaan, kiriman, kuota retur, dan riwayat. Simpan permintaan, stok sisa, penerimaan aktual, dan pengajuan retur. |
| Sales | [`sales_flow.dart`](lib/presentation/sales/sales_flow.dart), `recordJob`, `recordVisit`, `submitStock` | Baca penugasan dan riwayat. Simpan penyerahan atau pengambilan aktual per produk, kunjungan, dan laporan stok. Revisi memakai ID laporan asal. |
| Supervisor | [`supervisor_flow.dart`](lib/presentation/supervisor/supervisor_flow.dart), `decideReport`, `recalculatePlan`, `decidePlan` | Baca monitoring, laporan, rencana, dan Audit Log. Jalankan kalkulasi, validasi atau kembalikan laporan, lalu catat persetujuan, penolakan, atau susun ulang rencana. |

### Hal yang perlu disepakati di kontrak API

- **Identitas dan status transaksi.** Gunakan ID produk, toko, permintaan, rencana, tugas, dan kiriman dari server. Tugas Sales dan kiriman Toko punya ID berbeda meski terkait. Sepakati kode status, jumlah dalam satuan yang sama, dan waktu pembaruan. Petakan kode status ke label pada UI.
- **Aturan transaksi.** Server memeriksa peran, cakupan akses, kuota retur, jumlah aktual, dan versi stok/rencana. Persetujuan menerbitkan tugas satu kali. Penyerahan Sales belum berarti Toko menerima barang; stok Toko bertambah saat server menerima konfirmasi penerimaan aktual. Catat keputusan pada Audit Log di server.
- **Kegagalan dan kirim ulang.** Sepakati format kesalahan untuk sesi kedaluwarsa, akses ditolak, validasi kolom, dan data yang berubah. Pertahankan isi form saat gagal simpan. Jika koneksi putus setelah pengiriman, periksa status operasi atau lakukan percobaan ulang dengan kunci idempotensi yang sama agar transaksi tidak tercatat dua kali. Jika versi rencana sudah berubah, muat ulang dan minta pengguna meninjau kembali.
- **Lampiran.** [`sales_photo_reader.dart`](lib/operations/data/sales_photo_reader.dart) membaca foto JPG/PNG untuk pratinjau lokal. Form Sales mendukung maksimal tiga foto, masing-masing sampai 5 MiB. Sepakati cara unggah, batas server, hak akses, dan ID lampiran yang masuk ke laporan.
- **Akses jaringan.** Pakai HTTPS. Untuk web lintas origin, atur CORS pada backend untuk origin frontend. Periksa izin `INTERNET` Android di manifest utama sebelum menguji build rilis; saat ini izin tersebut ada di varian *debug* dan *profile*.

## Pengujian

```sh
flutter analyze
flutter test
```

[`test/stock_operations_test.dart`](test/stock_operations_test.dart) menguji aturan transaksi dalam demo. [`test/handoff_flow_test.dart`](test/handoff_flow_test.dart) menguji alur lintas peran dan kondisi khusus. Setelah API tersambung, jalankan juga di staging dengan akun per peran: cek alur permintaan sampai penerimaan, angka yang berselisih, retur, rencana yang kedaluwarsa, dan percobaan ulang setelah koneksi putus. Tes demo tidak menggantikan pengujian terhadap server.
