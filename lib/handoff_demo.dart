part of 'dashboard_screen.dart';

enum DemoScenario {
  normal('Demo normal', 'Jalankan alur utama dengan data contoh.'),
  empty(
    'Data kosong',
    'Coba stok, filter retur, penugasan, dan Audit Log kosong.',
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
  late final _sales = _SalesData(empty: scenario == DemoScenario.empty);
  late final _toko = _TokoData(empty: scenario == DemoScenario.empty);
  late final _supervisor = _SupervisorData(
    empty: scenario == DemoScenario.empty,
  );
  bool _reportFaultUsed = false;

  _TokoOrder? get _waitingOrder =>
      _toko.orders.where((order) => order.waiting).firstOrNull;

  _SalesActivity _recordJob(_SalesJob job, List<int> counts, String note) {
    final activity = _sales.recordJob(job, counts, note);
    final order = job.order;
    if (order == null) return activity;
    final actual = counts.single;
    final detail =
        '${order.entry.note}\n${order.product}: $actual dari ${job.units} unit.${note.isEmpty ? '' : '\nCatatan: $note'}'
            .trim();
    if (order.retur) {
      _toko.updateOrder(order, activity.status, note: detail);
    } else {
      order.handedOver = actual;
      _toko.updateOrder(
        order,
        actual > 0 ? 'Menunggu penerimaan' : activity.status,
        note: detail,
      );
      final key = (_hub, order.product);
      if (actual > 0) {
        _supervisor.stock[key] = ((_supervisor.stock[key] ?? 0) - actual).clamp(
          0,
          999999999,
        );
        _supervisor.stockRevision++;
      }
    }
    _supervisor.audit.insert(
      0,
      _AuditEntry(
        '${activity.status} · ${job.id}',
        '${order.entry.id} · ${activity.summary} · ${order.product}',
      ),
    );
    return activity;
  }

  DemoScenario _takeReportFault() {
    if (_reportFaultUsed ||
        (scenario != DemoScenario.saveFailure &&
            scenario != DemoScenario.saveUncertain)) {
      return DemoScenario.normal;
    }
    _reportFaultUsed = true;
    return scenario;
  }
}

const _handoffDelay = Duration(milliseconds: 650);

enum _ReadStatus { ready, loading, failed }

class _DemoListRead {
  int attempts = 0;
  DateTime? lastSuccess;
  _ReadStatus status = _ReadStatus.ready;

  bool get working => status == _ReadStatus.loading;
  bool get failed => status == _ReadStatus.failed;
  bool get hasCache => lastSuccess != null;

  Future<void> load() async {
    if (working) return;
    status = _ReadStatus.loading;
    final attempt = ++attempts;
    await Future<void>.delayed(_handoffDelay);
    if (attempt == 1 || attempt == 3) {
      status = _ReadStatus.failed;
    } else {
      status = _ReadStatus.ready;
      lastSuccess = DateTime.now();
    }
  }
}

extension _HandoffLists on _DashboardScreenState {
  _DemoListRead? _readFor(_Tab tab) =>
      switch ((widget.role, tab, _workspace.scenario)) {
        (DemoRole.toko, _Tab.boxes, DemoScenario.readFailure) => _demoRead,
        (DemoRole.sales, _Tab.tasks, DemoScenario.readFailure) => _demoRead,
        _ => null,
      };

  Future<void> _refreshDemoList(_DemoListRead read) async {
    if (read.working) return;
    final pending = read.load();
    _updateDashboard(() {});
    await pending;
    if (mounted) _updateDashboard(() {});
  }

  Widget? _readAction(_Tab tab) {
    final read = _readFor(tab);
    if (read == null || read.working || read.attempts == 0) return null;
    final label = switch ((tab, read.failed)) {
      (_Tab.boxes, true) => 'Muat ulang stok',
      (_Tab.tasks, true) => 'Muat ulang penugasan',
      (_Tab.boxes, false) => 'Segarkan stok',
      _ => 'Segarkan penugasan',
    };
    return _action(label, () => _refreshDemoList(read), primary: read.failed);
  }

  List<Widget> _handoffList({
    required bool toko,
    required _DemoListRead read,
    required List<Widget> Function(bool) content,
  }) {
    final name = toko ? 'stok toko' : 'penugasan';
    return [
      if (read.working) ...[
        _HandoffStateCard(
          'Memuat $name',
          toko
              ? 'Memeriksa jumlah terakhir yang tercatat untuk setiap produk.'
              : 'Mengambil daftar pengiriman dan retur untuk Rute Waru.',
          toko ? 'stoq-boxes' : 'stoq-clipboard',
          loading: true,
        ),
        _space,
      ] else if (read.failed) ...[
        _HandoffStateCard(
          toko ? 'Stok belum bisa dimuat' : 'Tugas belum bisa dimuat',
          read.hasCache
              ? 'Data terakhir pukul ${_handoffTime(read.lastSuccess!)} masih ditampilkan. Muat ulang sebelum memakai aksi terkait.'
              : 'Koneksi simulasi terputus. Muat ulang untuk melihat data terbaru.',
          toko ? 'stoq-boxes' : 'stoq-clipboard',
          failed: true,
        ),
        _space,
        if (!read.hasCache) ..._handoffShortcuts(toko),
      ],
      if (read.hasCache) ...content(read.status != _ReadStatus.ready),
    ];
  }

  List<Widget> _handoffShortcuts(bool toko) => [
    const _SectionTitle('Akses cepat'),
    _smallSpace,
    _InfoRow(
      toko ? 'Daftar permintaan' : 'Laporan stok',
      toko ? 'stoq-request' : 'stoq-report',
      detail: toko
          ? 'Lihat status permintaan barang'
          : 'Periksa stok yang kamu bawa',
      onTap: toko ? () => _select(_Tab.request) : () => _goSalesTab(_Tab.boxes),
    ),
    _smallSpace,
    _InfoRow(
      toko ? 'Riwayat transaksi' : 'Riwayat aktivitas',
      'stoq-history',
      detail: toko
          ? 'Penerimaan dan retur sebelumnya'
          : 'Lihat hasil tugas sebelumnya',
      onTap: () => _select(_Tab.history),
    ),
  ];
}

String _handoffTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}.${time.minute.toString().padLeft(2, '0')}';

class _HandoffStateCard extends StatelessWidget {
  const _HandoffStateCard(
    this.title,
    this.detail,
    this.icon, {
    this.failed = false,
    this.loading = false,
  });

  final String title, detail, icon;
  final bool failed, loading;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: StoqSurface(
      dark: true,
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0x22FFFFFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: StoqIcon(
                    icon,
                    color: failed ? const Color(0xFFFFCF85) : stoqLime,
                  ),
                ),
              ),
              const Spacer(),
              if (failed)
                const Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _Tag('Gagal', _redStatus),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: _heading(18, color: Colors.white)),
          _smallSpace,
          Text(detail, style: _body(14, color: _navInk)),
          if (loading) ...[
            _space,
            const LinearProgressIndicator(
              color: stoqLime,
              backgroundColor: Color(0xFF43594F),
            ),
          ],
        ],
      ),
    ),
  );
}
