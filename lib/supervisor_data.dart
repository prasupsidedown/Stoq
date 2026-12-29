part of 'dashboard_screen.dart';

const _supervisorTabs = [_Tab.home, _Tab.stock, _Tab.team, _Tab.ai];
const _hub = 'Gudang Sidoarjo';
const _immortal = 'Toko Immortal';
const _mexico = 'Toko Mexico';
const _smallCoffee = 'Kopi Susu 250 ml';
const _redStatus = (Color(0xFFFFE1DE), Color(0xFF852421));

enum _PlanStatus {
  pending('Menunggu', _amber),
  approved('Disetujui', _mint),
  replanning('Susun ulang diminta', _amber),
  rejected('Ditolak', _redStatus);

  const _PlanStatus(this.label, this.colors);
  final String label;
  final (Color, Color) colors;
}

enum _ReportStatus {
  pending('Menunggu', _amber),
  validated('Tervalidasi', _mint),
  returned('Menunggu revisi', _amber);

  const _ReportStatus(this.label, this.colors);
  final String label;
  final (Color, Color) colors;
}

class _SupervisorReport {
  _SupervisorReport(
    this.id,
    this.location,
    this.product,
    this.expected,
    this.actual,
    this.note, {
    this.photos = const [],
  });

  final String id, location, product;
  final int? expected;
  int actual;
  String note;
  List<_SalesPhoto> photos;
  _ReportStatus status = _ReportStatus.pending;
  String reason = '';
  String get reference => '$id · $location';
}

class _DistributionPlan {
  _DistributionPlan(this.id, this.revision, this.jobs);

  final String id;
  final int revision;
  final List<_SalesJob> jobs;
  _PlanStatus status = _PlanStatus.pending;
  String reason = '';
}

class _AuditEntry {
  const _AuditEntry(
    this.title,
    this.detail, {
    this.plan,
    this.report,
    this.history = false,
    this.time,
  });

  final String title, detail;
  final _DistributionPlan? plan;
  final _SupervisorReport? report;
  final bool history;
  final String? time;
}

class _SupervisorData {
  _SupervisorData({bool empty = false}) {
    if (empty) {
      audit.clear();
    } else {
      _createPlan();
    }
  }

  final reports = [
    _SupervisorReport(
      'LPR-021',
      _immortal,
      _smallCoffee,
      12,
      4,
      'Delapan unit terjual sejak kunjungan sebelumnya. Stok fisik dihitung bersama penjaga toko.',
    ),
  ];
  final audit = <_AuditEntry>[
    const _AuditEntry(
      'Pengiriman selesai',
      'AI-021 · 12 unit diterima Toko Sejahtera. Dicatat oleh Raka Pratama.',
      history: true,
      time: '15.42',
    ),
    const _AuditEntry(
      'Rencana disetujui',
      'AI-021 · Penugasan dikirim ke tim Sales oleh Supervisor.',
      history: true,
      time: '08.45',
    ),
  ];
  final stock = <(String, String), int>{
    (_hub, _tea): 10,
    (_hub, _coffee): 6,
    (_immortal, _smallCoffee): 12,
  };
  int stockRevision = 0;
  int _nextPlan = 22;
  int _nextReport = 22;
  _DistributionPlan? current;
  bool calculating = false, calculationFailed = false;
  _TokoOrder? failedOrder;

  int get pendingReports =>
      reports.where((report) => report.status == _ReportStatus.pending).length;
  _DistributionPlan? get pending =>
      current?.status == _PlanStatus.pending ? current : null;
  _SupervisorReport get latestReport =>
      reports.where((r) => r.status == _ReportStatus.pending).firstOrNull ??
      reports.first;

  int get warehouseUnits =>
      904 + (stock[(_hub, _tea)] ?? 0) + (stock[(_hub, _coffee)] ?? 0);
  int get storeUnits => 220 + (stock[(_immortal, _smallCoffee)] ?? 0);
  int get total => warehouseUnits + 96 + storeUnits;
  int get lowStock =>
      reports.firstWhere((report) => report.id == 'LPR-021').actual;

  _SupervisorReport? submitStock(
    String location,
    String product,
    int actual,
    String note,
    List<_SalesPhoto> photos, {
    _SupervisorReport? revision,
  }) {
    if (revision != null) {
      if (revision.status != _ReportStatus.returned) return null;
      revision.actual = actual;
      revision.note = note;
      revision.photos = photos;
      revision.status = _ReportStatus.pending;
      revision.reason = '';
      audit.insert(
        0,
        _AuditEntry(
          'Laporan diajukan ulang · ${revision.id}',
          'Revisi laporan stok diterima dari Sales.',
          report: revision,
        ),
      );
      return revision;
    }
    final key = (location == 'Gudang distributor' ? _hub : location, product);
    final report = _SupervisorReport(
      'LPR-${(_nextReport++).toString().padLeft(3, '0')}',
      location,
      product,
      stock[key],
      actual,
      note,
      photos: photos,
    );
    reports.insert(0, report);
    return report;
  }

  bool decideReport(_SupervisorReport report, bool validate, String reason) {
    if (report.status != _ReportStatus.pending ||
        (!validate && reason.trim().isEmpty)) {
      return false;
    }
    report.status = validate ? _ReportStatus.validated : _ReportStatus.returned;
    report.reason = reason;
    final location = report.location == 'Gudang distributor'
        ? _hub
        : report.location;
    final key = (location, report.product);
    if (validate && stock[key] != report.actual) {
      stock[key] = report.actual;
      stockRevision++;
    }
    audit.insert(
      0,
      _AuditEntry(
        validate
            ? 'Laporan divalidasi · ${report.id}'
            : 'Perbaikan diminta · ${report.id}',
        validate
            ? '${report.product}: ${report.actual} unit dikonfirmasi.'
            : 'Alasan: $reason',
        report: report,
      ),
    );
    return true;
  }

  bool decidePlan(
    _DistributionPlan plan,
    _PlanStatus action,
    String reason,
    _SalesData sales,
  ) {
    if (!identical(plan, pending) ||
        (action == _PlanStatus.approved && plan.revision != stockRevision) ||
        (action != _PlanStatus.approved && reason.trim().isEmpty)) {
      return false;
    }
    if (action == _PlanStatus.approved) sales.jobs.addAll(plan.jobs);
    plan.status = action;
    plan.reason = reason;
    audit.insert(
      0,
      _AuditEntry(
        switch (action) {
          _PlanStatus.approved => 'Rencana disetujui · ${plan.id}',
          _PlanStatus.replanning => 'Susun ulang diminta · ${plan.id}',
          _ => 'Rencana ditolak · ${plan.id}',
        },
        action == _PlanStatus.approved
            ? '${plan.jobs.length} tugas diterbitkan ke Sales demo.'
            : 'Alasan: $reason',
        plan: plan,
      ),
    );
    return true;
  }

  Future<void> recalculate({
    _DistributionPlan? replacing,
    _TokoOrder? order,
    int reserved = 0,
  }) async {
    if (calculating) return;
    calculating = true;
    calculationFailed = false;
    await Future<void>.delayed(const Duration(milliseconds: 550));
    final newPlan = _createPlan(order: order, reserved: reserved);
    failedOrder = newPlan == null ? order : null;
    if (newPlan == null) {
      calculationFailed = true;
    } else if (replacing?.status == _PlanStatus.pending) {
      replacing!.status = _PlanStatus.replanning;
      replacing.reason = 'Diganti dengan rencana ${newPlan.id}.';
      audit.insert(
        1,
        _AuditEntry(
          'Rencana diganti · ${replacing.id}',
          replacing.reason,
          plan: replacing,
        ),
      );
    }
    calculating = false;
  }

  _DistributionPlan? _createPlan({_TokoOrder? order, int reserved = 0}) {
    final id = 'AI-${_nextPlan.toString().padLeft(3, '0')}';
    final tea = (stock[(_hub, _tea)] ?? 0).clamp(0, 10);
    final coffee = (stock[(_hub, _coffee)] ?? 0).clamp(0, 6);
    final allocated = order == null
        ? 0
        : order.retur
        ? order.units
        : ((stock[(_hub, order.product)] ?? 0) - reserved).clamp(
            0,
            order.units,
          );
    if (order == null ? tea + coffee == 0 : !order.waiting || allocated == 0) {
      return null;
    }
    _nextPlan++;
    final plan = _DistributionPlan(id, stockRevision, [
      if (order != null)
        _SalesJob(
          '$id-01',
          order.retur ? 'Pengambilan Retur' : 'Pengiriman Barang',
          _immortal,
          _SalesJob.delivery.address,
          _SalesJob.delivery.time,
          {order.product: allocated},
          planId: id,
          origin: order.retur ? _immortal : _hub,
          pickupJob: order.retur,
          order: order,
        )
      else ...[
        _SalesJob(
          '$id-01',
          'Pengiriman Barang',
          _immortal,
          _SalesJob.delivery.address,
          _SalesJob.delivery.time,
          {if (tea > 0) _tea: tea, if (coffee > 0) _coffee: coffee},
          planId: id,
          origin: _hub,
        ),
        _SalesJob(
          '$id-02',
          'Realokasi Stok',
          'Toko Mekar',
          'Toko Mekar, Sidoarjo',
          '11.00–12.00',
          const {_tea: 8},
          planId: id,
          origin: 'Toko Sejahtera',
        ),
        _SalesJob(
          '$id-03',
          'Pengambilan Retur',
          _mexico,
          _SalesJob.pickup.address,
          _SalesJob.pickup.time,
          _SalesJob.pickup.items,
          planId: id,
          origin: _mexico,
          pickupJob: true,
        ),
      ],
    ]);
    current = plan;
    audit.insert(
      0,
      _AuditEntry(
        'Rencana $id',
        'Rencana Rute Waru siap ditinjau. Belum ada tugas yang diterbitkan.',
        plan: plan,
        time: id == 'AI-022' ? '08.30' : null,
      ),
    );
    return plan;
  }
}
