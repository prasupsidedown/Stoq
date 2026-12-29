# Stoq

Proyek Flutter dan Dart untuk Tech League dengan target Android, iOS, dan web.

## Mulai pengembangan

```sh
flutter pub get
flutter devices
flutter run -d <id-perangkat>
```

Untuk menjalankan di Chrome, gunakan `flutter run -d chrome`.

## Struktur Flutter

- `lib/presentation/`: dashboard, layar tiap peran, navigasi, dan widget bersama. Layar hanya membaca koleksi state dan memanggil operasi untuk mengubah transaksi.
- `lib/operations/domain/`: model transaksi, pekerjaan Sales, dan keputusan Supervisor, tanpa Flutter.
- `lib/operations/application/`: `StockOperations` menjalankan perubahan stok, persetujuan, penyerahan, penerimaan, dan revisi laporan antarperan.
- `lib/operations/data/`: data awal dan simulasi demo, serta pemuatan foto. Satu workspace demo dipakai bersama saat berganti peran dari layar login.

Domain dan application tidak mengimpor UI atau adapter demo. Uji aturan lintas peran di `test/stock_operations_test.dart`; uji navigasi dan tampilan di widget test per peran.

## Pemeriksaan

```sh
flutter analyze
flutter test
```
