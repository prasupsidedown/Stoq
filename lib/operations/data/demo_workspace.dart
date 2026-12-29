import 'demo_seed.dart';

enum DemoScenario {
  normal('Demo normal', 'Jalankan alur utama dengan data contoh.'),
  empty(
    'Data kosong',
    'Coba stok, permintaan, pengiriman, penugasan, dan Audit Log kosong.',
  ),
  emptyReturnFilter(
    'Filter retur kosong',
    'Coba filter tanpa retur saat permintaan dan penerimaan masih ada.',
  ),
  readFailure(
    'Gagal muat daftar',
    'Stok Toko dan Penugasan Sales gagal dimuat sekali lalu bisa dicoba lagi.',
  ),
  saveFailure(
    'Gagal simpan laporan',
    'Simpan laporan Sales gagal sekali sebelum data tercatat.',
  ),
  saveUncertain(
    'Respons simpan tertunda',
    'Laporan tercatat, tetapi konfirmasi simulasi terputus.',
  ),
  badCredentials(
    'Kredensial keliru',
    'Masukkan kata sandi apa pun untuk melihat error. Kosongkan untuk memakai akun demo.',
  ),
  loginOffline(
    'Koneksi login terputus',
    'Percobaan masuk pertama gagal karena koneksi simulasi.',
  );

  const DemoScenario(this.label, this.description);
  final String label, description;
}

class DemoWorkspace {
  DemoWorkspace([this.scenario = DemoScenario.normal]);

  final DemoScenario scenario;
  late final operations = createDemoOperations(
    empty: scenario == DemoScenario.empty,
    emptyReturnFilter: scenario == DemoScenario.emptyReturnFilter,
  );
  bool get hasSeedShipments => scenario != DemoScenario.empty;
  bool _reportFaultUsed = false;

  bool get simulateReportSave =>
      scenario == DemoScenario.saveFailure ||
      scenario == DemoScenario.saveUncertain;

  DemoScenario takeReportFault() {
    if (_reportFaultUsed ||
        (scenario != DemoScenario.saveFailure &&
            scenario != DemoScenario.saveUncertain)) {
      return DemoScenario.normal;
    }
    _reportFaultUsed = true;
    return scenario;
  }
}

const demoDelay = Duration(milliseconds: 650);

enum DemoReadStatus { ready, loading, failed }

class DemoListRead {
  int attempts = 0;
  DateTime? lastSuccess;
  DemoReadStatus status = DemoReadStatus.ready;

  bool get working => status == DemoReadStatus.loading;
  bool get failed => status == DemoReadStatus.failed;
  bool get hasCache => lastSuccess != null;

  Future<void> load() async {
    if (working) return;
    status = DemoReadStatus.loading;
    final attempt = ++attempts;
    await Future<void>.delayed(demoDelay);
    if (attempt == 1 || attempt == 3) {
      status = DemoReadStatus.failed;
    } else {
      status = DemoReadStatus.ready;
      lastSuccess = DateTime.now();
    }
  }
}
