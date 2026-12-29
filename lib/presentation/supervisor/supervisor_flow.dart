part of '../dashboard_screen.dart';

const _supervisorTabs = [_Tab.home, _Tab.stock, _Tab.team, _Tab.ai];
const _redStatus = (Color(0xFFFFE1DE), Color(0xFF852421));

extension _PlanPresentation on PlanStatus {
  String get label => switch (this) {
    PlanStatus.pending => 'Menunggu',
    PlanStatus.approved => 'Disetujui',
    PlanStatus.replanning => 'Susun ulang diminta',
    PlanStatus.rejected => 'Ditolak',
  };
  (Color, Color) get colors => switch (this) {
    PlanStatus.pending || PlanStatus.replanning => _amber,
    PlanStatus.approved => _mint,
    PlanStatus.rejected => _redStatus,
  };
}

extension _ReportPresentation on ReportStatus {
  String get label => switch (this) {
    ReportStatus.pending => 'Menunggu',
    ReportStatus.validated => 'Tervalidasi',
    ReportStatus.returned => 'Menunggu revisi',
  };
  (Color, Color) get colors => this == ReportStatus.validated ? _mint : _amber;
}

const _spvLabel = 'Supervisor';
const _spvWarm = (Color(0xFFFFF0CC), Color(0xFF714306));

extension _SupervisorPages on _DashboardScreenState {
  List<Widget> _supervisor() => [
    StoqSurface(
      dark: true,
      radius: 22,
      padding: const EdgeInsets.all(16),
      onTap: () => _select(_Tab.ai),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Keputusan hari ini',
                  style: _body(14, color: Colors.white, bold: true),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _spv.pending != null || _spv.pendingReports > 0
                      ? const _Tag('Perlu ditinjau', _amber)
                      : const _Tag('Tidak ada antrean', _mint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (label, count) in [
                ('Rencana AI', _spv.pending == null ? 0 : 1),
                ('Laporan masuk', _spv.pendingReports),
              ])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: _body(12, color: _navInk)),
                      const SizedBox(height: 2),
                      Text('$count', style: _heading(24, color: Colors.white)),
                    ],
                  ),
                ),
            ],
          ),
          _smallSpace,
          Text(
            'Tinjau rencana AI',
            style: _body(14, color: stoqLime, bold: true),
          ),
        ],
      ),
    ),
    _space,
    const _SectionTitle('Ringkasan distribusi'),
    _smallSpace,
    _metrics([(_spvTotal, 'Unit tersedia'), ('6', 'Permintaan toko')]),
    _smallSpace,
    _metrics([
      (
        '${_salesData.completedCount} / ${_salesData.taskCount}',
        'Tugas selesai',
      ),
      ('4 unit', 'Retur dijadwalkan'),
    ]),
    _space,
    const _SectionTitle('Tindak lanjut'),
    _smallSpace,
    _InfoRow(
      'Validasi Laporan',
      'stoq-report',
      detail: _spv.pendingReports == 0
          ? 'Tidak ada laporan yang menunggu'
          : '${_spv.pendingReports} laporan stok menunggu tinjauan',
      onTap: _openLatestReport,
    ),
    _smallSpace,
    _InfoRow(
      'Riwayat & Audit Log',
      'stoq-history',
      detail: 'Keputusan dan hasil eksekusi',
      onTap: _openAuditLog,
    ),
  ];

  String get _spvTitle => switch (_tab) {
    _Tab.stock => 'Monitoring Stok',
    _Tab.team => 'Monitoring Sales',
    _ => 'AI Agent Recap',
  };

  String get _spvSubtitle => switch (_tab) {
    _Tab.stock => 'Persediaan di gudang, sales, dan toko.',
    _Tab.team => 'Penugasan dan aktivitas lapangan hari ini.',
    _ =>
      _spv.pending?.id == 'AI-022' && !_spv.calculating
          ? 'Analisis 22 Des 2026, 08.30 · Area Sidoarjo'
          : 'Rencana distribusi · Area Sidoarjo',
  };

  _FieldPage _spvPage(
    String title,
    String subtitle,
    _Tab active, {
    Widget? action,
    required List<Widget> children,
  }) => _FieldPage(
    title: title,
    subtitle: subtitle,
    active: active,
    onTab: _goSpvTab,
    roleLabel: _spvLabel,
    tabs: _supervisorTabs,
    backIcon: 'stoq-supervisor-back',
    action: action,
    children: children,
  );

  void _goSpvTab(_Tab tab) {
    final dashboard = ModalRoute.of(context);
    Navigator.of(
      context,
    ).popUntil((route) => route == dashboard || route.isFirst);
    _select(tab);
  }

  Widget? _spvTabAction() => switch (_tab) {
    _Tab.team => _action('Tinjau laporan operasional', _openLatestReport),
    _Tab.ai when _spv.calculating => null,
    _Tab.ai when _spv.calculationFailed => _action(
      'Coba susun ulang',
      () => _spvRecalculate(
        replacing: _spv.pending,
        order: _operations.waitingOrder ?? _spv.failedOrder,
      ),
    ),
    _Tab.ai when _spv.pending != null => _stackActions([
      _action('Buka pengajuan AI Agent', () => _openPlan(_spv.pending!)),
      ?_spvOrderAction(),
      _action('Lihat riwayat keputusan', _openAuditLog, primary: false),
    ]),
    _Tab.ai =>
      _spvOrderAction() ?? _action('Pantau stok', () => _select(_Tab.stock)),
    _ => null,
  };

  String get _spvTotal {
    final total = _spv.total;
    return total >= 1000
        ? '${total ~/ 1000}.${(total % 1000).toString().padLeft(3, '0')}'
        : '$total';
  }

  List<Widget> _spvStock() => [
    _spvPanel([
      Text('Total unit tercatat', style: _body(14, bold: true)),
      const SizedBox(height: 6),
      Text('$_spvTotal unit', style: _heading(26)),
      const SizedBox(height: 6),
      Text(
        _spv.stockRevision == 0
            ? 'Terakhir diperbarui 22 Des 2026, 08.15'
            : 'Termasuk laporan yang divalidasi di sesi demo.',
        style: _body(14),
      ),
    ]),
    _space,
    const _SectionTitle('Stok per lokasi'),
    _smallSpace,
    for (final (name, subtitle, units, icon) in [
      (
        warehouse,
        'Persediaan pusat distribusi',
        _spv.warehouseUnits,
        'stoq-stock',
      ),
      ('Tim Sales', 'Stok dibawa tim lapangan', 96, 'stoq-team'),
      ('Toko mitra', 'Stok tercatat di 8 toko', _spv.storeUnits, 'stoq-home'),
    ]) ...[
      _spvListRow(name, subtitle, icon, badge: _Tag('$units unit', _mutedMint)),
      _smallSpace,
    ],
    _smallSpace,
    const _SectionTitle('Stok perlu perhatian'),
    _smallSpace,
    _spvPanel([
      _salesPair(
        immortalStore,
        const _Tag('Stok rendah', _spvWarm),
        strong: true,
      ),
      _smallSpace,
      Text(
        '$bottledCoffee tersisa ${_spv.lowStock} unit. Batas minimum 12 unit.',
        style: _body(14),
      ),
      _smallSpace,
      _action('Lihat usulan pengisian', () => _select(_Tab.ai), primary: false),
    ]),
  ];

  List<Widget> _spvSales() => [
    _spvPanel([
      Text('Penyelesaian tim', style: _body(14, bold: true)),
      const SizedBox(height: 6),
      Text(
        '${_salesData.completedCount} / ${_salesData.taskCount} tugas selesai',
        style: _heading(24),
      ),
      _smallSpace,
      Text(
        '${_salesData.taskCount - _salesData.completedCount} tugas belum selesai',
        style: _body(14),
      ),
    ]),
    _space,
    const _SectionTitle('Aktivitas terbaru'),
    _smallSpace,
    for (final entry in _salesData.recent.take(3)) ...[
      _spvListRow(
        entry.subject,
        '${entry.kind} · ${entry.summary}',
        'stoq-team',
        badge: _Tag(entry.status, entry.unsuccessful ? _redStatus : _mint),
      ),
      _smallSpace,
    ],
    for (final (name, task, badge) in const [
      ('Raka Pratama', 'Kirim · Toko Immortal', '09.00–11.00'),
      ('Nadia Putri', 'Kunjungan · Toko Mekar', 'Selesai'),
      ('Dimas Satria', 'Ambil retur · Toko Mexico', '13.00–15.00'),
    ]) ...[
      _spvListRow(name, task, 'stoq-team', badge: _Tag(badge, _mutedMint)),
      _smallSpace,
    ],
  ];

  List<Widget> _spvRecap() {
    final plan = _spv.pending;
    if (_spv.calculating || _spv.calculationFailed || plan == null) {
      final loading = _spv.calculating;
      final failed = _spv.calculationFailed;
      return [
        _HandoffStateCard(
          loading
              ? 'Menyusun ulang rencana'
              : failed
              ? 'Rencana gagal disusun'
              : 'Tidak ada rencana tertunda',
          loading
              ? 'Menyesuaikan jumlah barang dan urutan kunjungan dengan stok terbaru.'
              : failed
              ? 'Coba hitung ulang dengan data stok terbaru. Keputusan sebelumnya tetap tersimpan.'
              : 'Pengajuan baru akan muncul di sini saat AI selesai menyusun rencana.',
          !loading && !failed ? 'stoq-supervisor-check' : 'stoq-ai',
          loading: loading,
          failed: failed && !loading,
        ),
        if (!loading) ...[
          _space,
          const _SectionTitle('Akses cepat'),
          _smallSpace,
          _InfoRow(
            'Validasi laporan',
            'stoq-report',
            detail: 'Periksa laporan stok Sales',
            onTap: _openLatestReport,
          ),
          _smallSpace,
          _InfoRow(
            'Riwayat & Audit Log',
            'stoq-history',
            detail: 'Lihat keputusan sebelumnya',
            onTap: _openAuditLog,
          ),
        ],
      ];
    }
    return [
      _spvPanel([
        Row(
          children: [
            Expanded(
              child: Text(
                'Prioritas hari ini',
                style: _body(14, color: Colors.white, bold: true),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(child: _Tag('${plan.jobs.length} temuan', _spvWarm)),
          ],
        ),
        _smallSpace,
        Text(
          'Stok, distribusi, dan retur',
          style: _heading(18, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(
          'Ada satu rencana untuk ditinjau.',
          style: _body(14, color: _navInk),
        ),
      ], dark: true),
      _space,
      const _SectionTitle('Temuan dan rekomendasi'),
      _smallSpace,
      if (plan.jobs.first.order case final order?)
        _spvListRow(
          order.retur ? 'Retur dari Toko' : 'Permintaan dari Toko',
          '${order.entry.id} · ${plan.jobs.first.units} unit ${order.product}',
          order.retur ? 'stoq-history' : 'stoq-request',
        )
      else ...[
        _spvListRow(
          'Stok menipis',
          'Toko Immortal · isi ulang ${plan.jobs.first.units} unit',
          'stoq-stock',
        ),
        _smallSpace,
        _spvListRow(
          'Redistribusi stok',
          'Alihkan ${plan.jobs[1].units} unit ke Toko Mekar',
          'stoq-team',
        ),
        _smallSpace,
        _spvListRow(
          'Retur siap diambil',
          'Ambil ${plan.jobs.last.units} unit dari Toko Mexico',
          'stoq-history',
        ),
      ],
    ];
  }

  Widget? _spvOrderAction() {
    final order = _operations.waitingOrder;
    if (order == null ||
        _spv.calculating ||
        identical(_spv.pending?.jobs.first.order, order)) {
      return null;
    }
    return _action(
      order.retur ? 'Susun rencana retur' : 'Susun rencana permintaan',
      () => _spvRecalculate(replacing: _spv.pending, order: order),
      primary: _spv.pending == null,
    );
  }

  void _openPlan(DistributionPlan plan) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (page) {
        ModalRoute.isCurrentOf(page);
        return _spvPage(
          'Pengajuan AI Agent',
          'Rencana operasional untuk tim lapangan.',
          _Tab.ai,
          action: identical(plan, _spv.pending)
              ? _action('Tinjau keputusan', () => _openApproval(plan))
              : _action('Buka Audit Log', _openAuditLog, primary: false),
          children: [
            _spvPanel([
              _salesPair(
                'Rencana ${plan.id}',
                _Tag(plan.status.label, plan.status.colors),
                strong: true,
              ),
              _smallSpace,
              Text('Rute Waru · 22 Desember 2026', style: _body(14)),
              if (plan.reason.isNotEmpty) ...[
                _smallSpace,
                Text('Alasan: ${plan.reason}', style: _body(14)),
              ],
            ]),
            _space,
            const _SectionTitle('Rincian kegiatan'),
            _smallSpace,
            for (final (index, job) in plan.jobs.indexed) ...[
              _spvPanel([
                _salesPair(
                  index == 0 && !job.pickupJob ? 'Distribusi' : job.title,
                  _Tag('${job.units} unit', _mutedMint),
                  strong: true,
                ),
                _smallSpace,
                Text(
                  '${job.origin} → ${job.pickupJob ? warehouse : job.store}',
                  style: _body(14),
                ),
                if (job.order case final order?)
                  Text(
                    '${order.entry.id} · ${order.product} · diajukan ${order.units} unit',
                    style: _body(14),
                  ),
                const SizedBox(height: 4),
                Text(
                  '${const ['Raka Pratama', 'Nadia Putri', 'Dimas Satria'][index]} · ${job.time}',
                  style: _body(14, color: stoqInk, bold: true),
                ),
              ]),
              _smallSpace,
            ],
          ],
        );
      },
    ),
  );

  void _openApproval(DistributionPlan plan) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (page) {
        ModalRoute.isCurrentOf(page);
        final pending = identical(plan, _spv.pending);
        final stale = pending && plan.revision != _spv.stockRevision;
        return _spvPage(
          'Approval & Replanning',
          'Tentukan tindak lanjut untuk rencana ${plan.id}.',
          _Tab.ai,
          action: pending
              ? _stackActions([
                  if (stale)
                    _action(
                      'Muat rencana terbaru',
                      () => _spvRecalculate(replacing: plan),
                      primary: false,
                    ),
                  _action(
                    'Setujui rencana',
                    stale || _spv.calculating
                        ? null
                        : () =>
                              _confirmSpvPlan(page, plan, PlanStatus.approved),
                  ),
                  if (!stale) ...[
                    _action(
                      'Minta AI susun ulang',
                      () => _confirmSpvPlan(page, plan, PlanStatus.replanning),
                      primary: false,
                    ),
                    _action(
                      'Tolak rencana',
                      () => _confirmSpvPlan(page, plan, PlanStatus.rejected),
                      primary: false,
                      foreground: Color(0xFF852421),
                    ),
                  ],
                ])
              : _action('Buka Audit Log', _openAuditLog, primary: false),
          children: [
            _spvPanel([
              _salesPair(
                'Rute Waru',
                _Tag(
                  stale ? 'Perlu dicek' : plan.status.label,
                  stale ? _spvWarm : plan.status.colors,
                ),
                strong: true,
              ),
              for (final (index, job) in plan.jobs.indexed) ...[
                _space,
                _salesPair(
                  job.order == null
                      ? const [
                          'Distribusi ke Toko Immortal',
                          'Realokasi ke Toko Mekar',
                          'Retur dari Toko Mexico',
                        ][index]
                      : '${job.title} · ${job.order!.entry.id}',
                  _spvNumber('${job.units} unit'),
                  labelFlex: 2,
                ),
              ],
            ]),
            _space,
            if (stale) ...[
              _spvPanel([
                Text(
                  'Stok berubah sejak rencana dibuat',
                  style: _heading(18, color: _spvWarm.$2),
                ),
                _smallSpace,
                Text(
                  'Muat rencana terbaru dan periksa kembali jumlah barang sebelum menyetujui.',
                  style: _body(14),
                ),
              ]),
              _space,
            ],
            const _SectionTitle('Dampak persetujuan'),
            _smallSpace,
            _spvPanel([
              Text(
                '${plan.jobs.length} tugas diteruskan ke tim Sales demo setelah persetujuan. Keputusan dicatat di Audit Log.',
                style: _body(14),
              ),
            ]),
            _space,
            _action(
              'Lihat alasan rekomendasi',
              () => _openReasoning(plan),
              primary: false,
              border: const BorderSide(color: Color(0xFF68847A)),
            ),
          ],
        );
      },
    ),
  );

  void _openReasoning(
    DistributionPlan plan,
  ) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _spvPage(
        'Alasan Rekomendasi',
        '${plan.id} · Sumber data demo',
        _Tab.ai,
        children: [
          _spvPanel([
            const _SectionTitle('Dasar yang tersedia'),
            _smallSpace,
            Text(
              plan.revision == 0
                  ? 'Snapshot stok: 22 Des 2026, 08.15.'
                  : 'Snapshot stok: revisi ${plan.revision} dari laporan tervalidasi.',
              style: _body(14),
            ),
            _smallSpace,
            Text(
              'Jumlah pengiriman dibatasi kuota tiap produk di gudang. Realokasi dan retur menggunakan usulan dari data contoh.',
              style: _body(14),
            ),
          ]),
          _space,
          for (final job in plan.jobs) ...[
            _spvPanel([
              Text(job.title, style: _heading(16)),
              _smallSpace,
              Text(
                '${job.origin} → ${job.pickupJob ? warehouse : job.store}',
                style: _body(14),
              ),
              Text(
                job.items.entries
                    .map((e) => '${e.key}: ${e.value} unit')
                    .join('\n'),
                style: _body(14),
              ),
            ]),
            _smallSpace,
          ],
          Text(
            'Alasan pemilihan rute dan urutan kunjungan tidak tersedia dalam data demo.',
            style: _body(13),
          ),
        ],
      ),
    ),
  );

  Future<void> _spvRecalculate({
    DistributionPlan? replacing,
    bool openNew = true,
    TokoOrder? order,
  }) async {
    if (_spv.calculating) return;
    final work = _operations.recalculatePlan(
      replacing: replacing,
      order: order,
    );
    _updateDashboard(() {});
    if (openNew) _goSpvTab(_Tab.ai);
    await work;
    if (!mounted) return;
    _updateDashboard(() {});
  }

  Future<void> _confirmSpvPlan(
    BuildContext from,
    DistributionPlan plan,
    PlanStatus action,
  ) async {
    final (title, note, label) = switch (action) {
      PlanStatus.approved => (
        'Setujui rencana ${plan.id}?',
        '${plan.jobs.length} tugas akan diterbitkan ke Sales dalam sesi demo. Stok belum berpindah.',
        'Konfirmasi persetujuan',
      ),
      PlanStatus.replanning => (
        'Minta AI susun ulang?',
        'Rencana ini ditutup dan rencana demo pengganti harus ditinjau lagi.',
        'Konfirmasi susun ulang',
      ),
      _ => (
        'Tolak rencana ${plan.id}?',
        'Rencana ditutup tanpa menerbitkan tugas baru ke Sales.',
        'Konfirmasi penolakan',
      ),
    };
    final reason = await _spvConfirm(
      from,
      title,
      note,
      label,
      reasonRequired: action != PlanStatus.approved,
    );
    if (!mounted || !from.mounted || reason == null) return;
    var saved = false;
    _updateDashboard(
      () => saved = _operations.decidePlan(plan, action, reason),
    );
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rencana berubah. Tinjau data terbaru.')),
      );
      return;
    }
    final (heading, status, detail, icon) = switch (action) {
      PlanStatus.approved => (
        'Rencana Disetujui',
        'Persetujuan tercatat',
        '${plan.jobs.length} tugas tersedia di Penugasan Demo Sales. Tidak ada stok yang dipindahkan saat persetujuan.',
        'stoq-supervisor-check',
      ),
      PlanStatus.replanning => (
        'Replanning Diminta',
        'Menunggu rencana baru',
        'Rencana demo pengganti akan kembali menunggu tinjauan.\n\nAlasan: $reason',
        'stoq-supervisor-clock',
      ),
      _ => (
        'Rencana Ditolak',
        'Penolakan tercatat',
        'Tidak ada tugas yang diterbitkan dari ${plan.id}.\n\nAlasan: $reason',
        'stoq-history',
      ),
    };
    Navigator.of(from).pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => _spvResult(
          heading,
          '${plan.id} · Rute Waru',
          status,
          detail,
          icon,
          action.colors,
          plan: true,
        ),
      ),
    );
    if (action == PlanStatus.replanning) {
      await _spvRecalculate(openNew: false, order: plan.jobs.first.order);
    }
  }

  void _openLatestReport() {
    final reports = _spv.reports;
    if (reports.length == 1) {
      _openSpvReport(reports.single);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (page) {
          ModalRoute.isCurrentOf(page);
          return _spvPage(
            'Laporan Operasional',
            'Laporan stok yang masuk dari Sales.',
            _Tab.team,
            children: [
              for (final report in reports) ...[
                _InfoRow(
                  report.reference,
                  'stoq-report',
                  detail: '${report.product} · ${report.status.label}',
                  onTap: () => _openSpvReport(report),
                ),
                _smallSpace,
              ],
            ],
          );
        },
      ),
    );
  }

  void _openSpvReport(SupervisorReport report) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (page) {
            ModalRoute.isCurrentOf(page);
            final baseline = report.expected;
            final difference = baseline == null
                ? null
                : report.actual - baseline;
            return _spvPage(
              'Validasi Laporan',
              'Periksa data stok dan catatan aktivitas sales.',
              _Tab.team,
              action: report.status == ReportStatus.pending
                  ? _stackActions([
                      _action(
                        'Validasi laporan',
                        () => _confirmSpvReport(page, report, true),
                      ),
                      _action(
                        'Minta perbaikan',
                        () => _confirmSpvReport(page, report, false),
                        primary: false,
                      ),
                    ])
                  : _action('Buka Audit Log', _openAuditLog, primary: false),
              children: [
                _spvPanel([
                  _salesPair(
                    'Laporan stok',
                    _Tag(report.status.label, report.status.colors),
                    strong: true,
                  ),
                  _smallSpace,
                  Text(
                    report.id == 'LPR-021'
                        ? '${report.id} · 22 Des 2026, 08.15'
                        : report.id,
                    style: _body(14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Raka Pratama · ${report.location}',
                    style: _body(14, color: stoqInk, bold: true),
                  ),
                ]),
                _space,
                const _SectionTitle('Hasil pencatatan'),
                _smallSpace,
                _spvPanel([
                  Text(
                    report.product,
                    style: _body(16, color: stoqInk, bold: true),
                  ),
                  for (final (label, value) in [
                    (
                      'Stok di sistem',
                      baseline == null ? 'Tidak tersedia' : '$baseline unit',
                    ),
                    ('Stok fisik', '${report.actual} unit'),
                    (
                      'Selisih',
                      difference == null
                          ? 'Belum dapat dihitung'
                          : '${difference > 0 ? '+' : ''}$difference unit',
                    ),
                  ]) ...[_space, _salesPair(label, _spvNumber(value))],
                ]),
                _space,
                const _SectionTitle('Catatan kunjungan'),
                _smallSpace,
                _spvPanel([
                  Text(
                    report.note.isEmpty
                        ? 'Tidak ada catatan dari Sales.'
                        : report.note,
                    style: _body(14),
                  ),
                ]),
                if (report.reason.isNotEmpty) ...[
                  _smallSpace,
                  Text('Alasan perbaikan: ${report.reason}', style: _body(14)),
                ],
                if (report.photos.isNotEmpty) ...[
                  _space,
                  const _SectionTitle('Lampiran foto'),
                  _smallSpace,
                  _spvPanel([_SalesAttachments(report.photos)]),
                ],
              ],
            );
          },
        ),
      );

  Future<void> _confirmSpvReport(
    BuildContext from,
    SupervisorReport report,
    bool validate,
  ) async {
    final reason = await _spvConfirm(
      from,
      validate ? 'Validasi laporan ${report.id}?' : 'Minta perbaikan laporan?',
      validate
          ? '${report.actual} unit ${report.product} akan tercatat sebagai stok terverifikasi.'
          : 'Alasan dikirim kembali ke laporan asal. Stok tidak berubah.',
      validate ? 'Konfirmasi validasi' : 'Kirim permintaan perbaikan',
      reasonRequired: !validate,
    );
    if (!mounted || !from.mounted || reason == null) return;
    var saved = false;
    _updateDashboard(
      () => saved = _operations.decideReport(report, validate, reason),
    );
    if (!saved) return;
    Navigator.of(from).pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => _spvResult(
          validate ? 'Laporan Tervalidasi' : 'Perbaikan Diminta',
          report.reference,
          validate ? 'Validasi selesai' : 'Menunggu revisi',
          validate
              ? 'Stok fisik yang dikonfirmasi adalah ${report.actual} unit ${report.product}.'
              : 'Sales dapat membuka laporan asal untuk memperbaiki data.\n\nAlasan: $reason',
          validate ? 'stoq-supervisor-check' : 'stoq-report',
          validate ? _mint : _amber,
        ),
      ),
    );
  }

  Widget _spvResult(
    String title,
    String subtitle,
    String status,
    String detail,
    String icon,
    (Color, Color) colors, {
    bool plan = false,
  }) => _spvPage(
    title,
    subtitle,
    plan ? _Tab.ai : _Tab.team,
    action: plan
        ? _stackActions([
            _action('Buka Audit Log', _openAuditLog),
            _action(
              'Kembali ke AI Agent',
              () => _goSpvTab(_Tab.ai),
              primary: false,
            ),
          ])
        : _action('Kembali ke beranda', () => _goSpvTab(_Tab.home)),
    children: [
      _spvPanel([
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.$1,
              borderRadius: BorderRadius.circular(12),
            ),
            child: StoqIcon(icon, color: colors.$2, size: 22),
          ),
        ),
        const SizedBox(height: 12),
        Text(status, style: _heading(18)),
        _smallSpace,
        Text(detail, style: _body(14)),
      ]),
    ],
  );

  void _openAuditLog() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (page) {
        ModalRoute.isCurrentOf(page);
        final session = _spv.audit.where(
          (entry) => !entry.history && entry.time == null,
        );
        return _spvPage(
          'Riwayat & Audit Log',
          'Jejak keputusan dan hasil eksekusi AI Agent.',
          _Tab.ai,
          action: _spv.audit.isEmpty
              ? _action('Buka AI Agent', () => _goSpvTab(_Tab.ai))
              : null,
          children: [
            if (_spv.audit.isEmpty)
              const _HandoffStateCard(
                'Belum ada keputusan',
                'Riwayat akan muncul saat rencana dibuat atau Supervisor mencatat keputusan.',
                'stoq-history',
              ),
            if (session.isNotEmpty) ...[
              const _SectionTitle('Sesi demo ini'),
              _smallSpace,
              for (final entry in session) ...[
                _spvAuditCard(entry),
                _smallSpace,
              ],
              _smallSpace,
            ],
            if (_spv.audit.any(
              (entry) => !entry.history && entry.time != null,
            )) ...[
              const _SectionTitle('22 Desember 2026'),
              _smallSpace,
              for (final entry in _spv.audit.where(
                (e) => !e.history && e.time != null,
              )) ...[_spvAuditCard(entry), _smallSpace],
              _smallSpace,
            ],
            if (_spv.audit.any((entry) => entry.history)) ...[
              const _SectionTitle('21 Desember 2026'),
              _smallSpace,
              for (final entry in _spv.audit.where((e) => e.history)) ...[
                _spvAuditCard(entry),
                _smallSpace,
              ],
            ],
          ],
        );
      },
    ),
  );

  Widget _spvAuditCard(AuditEntry entry) => _spvPanel([
    if (entry.time case final time?)
      _salesPair(entry.title, _Tag(time, _mutedMint), strong: true)
    else
      Text(entry.title, style: _body(15, color: stoqInk, bold: true)),
    _smallSpace,
    Text(entry.detail, style: _body(14)),
    if (entry.plan case final plan?) ...[
      _smallSpace,
      _action(
        entry.time != null
            ? 'Buka rencana ${plan.id}'
            : 'Lihat rincian keputusan',
        () => _openPlan(plan),
        primary: false,
      ),
    ],
    if (entry.report case final report?) ...[
      _smallSpace,
      _action(
        'Buka laporan ${report.id}',
        () => _openSpvReport(report),
        primary: false,
      ),
    ],
  ]);
}

Widget _spvNumber(String value) => Text(
  value,
  textAlign: TextAlign.end,
  style: _body(14, color: stoqInk, bold: true),
);

Widget _spvPanel(List<Widget> children, {bool dark = false}) => StoqSurface(
  dark: dark,
  padding: const EdgeInsets.all(16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  ),
);

Widget _spvListRow(String title, String detail, String icon, {Widget? badge}) =>
    StoqSurface(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F0EA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: StoqIcon(icon),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _body(14, color: stoqInk, bold: true)),
                const SizedBox(height: 3),
                Text(detail, style: _body(14)),
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Align(alignment: Alignment.centerRight, child: badge),
            ),
          ],
        ],
      ),
    );

Future<String?> _spvConfirm(
  BuildContext context,
  String title,
  String detail,
  String label, {
  required bool reasonRequired,
}) async {
  final focus = FocusManager.instance.primaryFocus;
  final answer = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: const Color(0xFFF9FFFC),
    barrierColor: const Color(0x70102920),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        _SupervisorConfirmation(title, detail, label, reasonRequired),
  );
  if (answer == null && context.mounted && focus?.context != null) {
    focus?.requestFocus();
  }
  return answer;
}

class _SupervisorConfirmation extends StatefulWidget {
  const _SupervisorConfirmation(
    this.title,
    this.detail,
    this.label,
    this.reasonRequired,
  );
  final String title, detail, label;
  final bool reasonRequired;
  @override
  State<_SupervisorConfirmation> createState() =>
      _SupervisorConfirmationState();
}

class _SupervisorConfirmationState extends State<_SupervisorConfirmation> {
  String _reason = '';
  bool _submitted = false;

  @override
  Widget build(BuildContext context) => AnimatedPadding(
    duration: const Duration(milliseconds: 160),
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(widget.title, style: _heading(18)),
            ),
            _smallSpace,
            Text(widget.detail, style: _body(14)),
            if (widget.reasonRequired) ...[
              _space,
              _SalesField(
                'Alasan (wajib)',
                child: TextFormField(
                  onChanged: (value) => setState(() => _reason = value.trim()),
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 240,
                  decoration: _salesDecoration(
                    'Alasan (wajib)',
                    hint: 'Jelaskan alasan keputusan',
                  ),
                  style: _body(14, color: stoqInk),
                ),
              ),
            ],
            _space,
            _stackActions([
              _action(
                widget.label,
                _submitted || (widget.reasonRequired && _reason.isEmpty)
                    ? null
                    : () {
                        _submitted = true;
                        Navigator.pop(context, _reason);
                      },
              ),
              _action(
                'Batal',
                () => Navigator.pop(context),
                primary: false,
                border: const BorderSide(color: Color(0xFF68847A)),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}
