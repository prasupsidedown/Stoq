part of 'dashboard_screen.dart';

const _salesRole = 'Sales · Rute Waru';
const _salesTabs = [_Tab.home, _Tab.tasks, _Tab.boxes, _Tab.history];
const _mint = (Color(0xFFC9EFDD), Color(0xFF13533B));
const _mutedMint = (Color(0xFFDDEEE7), Color(0xFF26473C));

class _SalesJob {
  static const delivery = _SalesJob(
    'KIR-024',
    'Pengiriman Barang',
    'Toko Immortal',
    'Jl. Raya Waru No. 24, Sidoarjo',
    '09.00–11.00',
    {_tea: 10, _coffee: 6},
  );
  static const pickup = _SalesJob(
    'RTR-013',
    'Pengambilan Retur',
    'Toko Mexico',
    'Jl. Ahmad Yani No. 18, Sidoarjo',
    '13.00–15.00',
    {_tea: 4},
    pickupJob: true,
  );

  const _SalesJob(
    this.id,
    this.title,
    this.store,
    this.address,
    this.time,
    this.items, {
    this.pickupJob = false,
    this.planId,
    this.origin,
    this.order,
  });
  final String id, title, store, address, time;
  final Map<String, int> items;
  final bool pickupJob;
  final String? planId, origin;
  final _TokoOrder? order;
  bool get deliveryJob => !pickupJob;
  int get units => items.values.fold(0, (a, b) => a + b);
  String get reference => '$id · $store';
  String get open => switch (title) {
    'Realokasi Stok' => 'Buka realokasi stok',
    _ => deliveryJob ? 'Buka pengiriman' : 'Buka pengambilan retur',
  };
  String get confirm =>
      deliveryJob ? 'Konfirmasi penyerahan' : 'Konfirmasi pengambilan';
  String get formTitle =>
      deliveryJob ? 'Konfirmasi Pengiriman' : 'Konfirmasi Retur';
  String get save => deliveryJob ? 'Simpan pengiriman' : 'Simpan retur';
  String get status => deliveryJob ? 'Diserahkan' : 'Diambil';
}

class _SalesActivity {
  const _SalesActivity(
    this.subject,
    this.kind,
    this.status,
    this.reference,
    this.resultTitle,
    this.summary,
    this.detail, {
    this.photos = const [],
  });

  final String subject, kind, status, reference, resultTitle, summary, detail;
  final List<_SalesPhoto> photos;
  bool get unsuccessful =>
      status == 'Tidak diserahkan' || status == 'Tidak diambil';
}

class _SalesData {
  _SalesData({bool empty = false})
    : jobs = empty ? [] : [_SalesJob.delivery, _SalesJob.pickup],
      _baseline = !empty;

  final List<_SalesJob> jobs;
  final bool _baseline;
  final completed = <_SalesJob, _SalesActivity>{};
  final recent = <_SalesActivity>[];
  final stock = <(String, String), int>{};
  int get completedCount => (_baseline ? 8 : 0) + completed.length;
  int get taskCount =>
      (_baseline ? 12 : 0) + jobs.where((job) => job.planId != null).length;
  _SalesJob? get next =>
      jobs.where((job) => !completed.containsKey(job)).firstOrNull;

  _SalesActivity recordJob(_SalesJob job, List<int> counts, String note) {
    final units = counts.fold(0, (a, b) => a + b);
    final details = [
      for (final (i, item) in job.items.entries.indexed)
        '${item.key}: ${counts[i]} dari ${item.value} unit',
      if (note.isNotEmpty) 'Catatan selisih: $note',
      if (job.deliveryJob && units > 0)
        'Toko masih perlu mengonfirmasi penerimaan.',
    ];
    final result = _SalesActivity(
      job.store,
      job.title,
      units == 0 ? 'Tidak ${job.status.toLowerCase()}' : job.status,
      job.reference,
      job.deliveryJob ? 'Pengiriman Tercatat' : 'Retur Tercatat',
      units == 0
          ? 'Tidak ada barang yang ${job.status.toLowerCase()}'
          : '$units unit ${job.status.toLowerCase()}',
      details.join('\n'),
    );
    completed[job] = result;
    recent.insert(0, result);
    return result;
  }

  _SalesActivity recordStock(_SupervisorReport report) {
    final location = report.location, product = report.product;
    final units = report.actual, note = report.note;
    stock[(location, product)] = units;
    final result = _SalesActivity(
      location,
      'Pembaruan stok',
      'Tercatat',
      report.reference,
      'Laporan Tersimpan',
      'Stok aktual tercatat',
      'Laporan stok $units unit $product tersimpan di sesi demo.${note.isEmpty ? '' : '\nCatatan: $note'}',
      photos: report.photos,
    );
    recent.insert(0, result);
    return result;
  }

  _SalesActivity recordVisit(
    String store,
    String result,
    String time,
    String note,
  ) {
    final activity = _SalesActivity(
      store,
      'Kunjungan toko',
      'Tercatat',
      store,
      'Kunjungan Tercatat',
      'Hasil kunjungan tersimpan',
      '$time · $result${note.isEmpty ? '' : '\nCatatan: $note'}',
    );
    recent.insert(0, activity);
    return activity;
  }
}

_FieldPage _salesPage({
  required String title,
  required String subtitle,
  required _Tab active,
  required ValueChanged<_Tab> onTab,
  Widget? action,
  bool back = true,
  required List<Widget> children,
}) => _FieldPage(
  title: title,
  subtitle: subtitle,
  active: active,
  onTab: onTab,
  tabs: _salesTabs,
  roleLabel: _salesRole,
  backIcon: 'stoq-sales-back',
  back: back,
  action: action,
  children: children,
);

extension _SalesPages on _DashboardScreenState {
  String get _salesTabTitle =>
      _tab == _Tab.tasks ? 'Penugasan AI Agent' : 'Riwayat Aktivitas';
  String get _salesTabSubtitle {
    if (_tab != _Tab.tasks) return 'Lihat aktivitas lapangan yang tercatat.';
    final pending = _readFor(_Tab.tasks)?.hasCache == false
        ? 0
        : _salesData.jobs.length - _salesData.completed.length;
    return pending == 0
        ? 'Tugas hari ini · Rute Waru'
        : '$pending tugas untuk Rute Waru, disetujui supervisor.';
  }

  void _goSalesTab(_Tab tab) {
    final dashboard = ModalRoute.of(context);
    Navigator.of(
      context,
    ).popUntil((route) => route == dashboard || route.isFirst);
    if (tab == _Tab.boxes) {
      _openSalesStock();
    } else {
      _select(tab);
    }
  }

  void _openSalesStock([_SupervisorReport? revision]) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (page) => _SalesStockReport(
            takeFault: _workspace._takeReportFault,
            simulateSave:
                _workspace.scenario == DemoScenario.saveFailure ||
                _workspace.scenario == DemoScenario.saveUncertain,
            stock: _salesData.stock,
            revision: revision,
            revisions: _spv.reports
                .where((report) => report.status == _ReportStatus.returned)
                .toList(),
            onRevise: _openSalesStock,
            onTab: _goSalesTab,
            onSave: (location, product, units, note, photos) {
              final report = _spv.submitStock(
                location,
                product,
                units,
                note,
                photos,
                revision: revision,
              );
              if (report == null) return null;
              late _SalesActivity entry;
              _updateDashboard(() => entry = _salesData.recordStock(report));
              return entry;
            },
            onSaved: (entry) => Navigator.of(page).pushReplacement<void, void>(
              MaterialPageRoute(builder: (_) => _salesResult(entry)),
            ),
          ),
        ),
      );

  void _saveSales(BuildContext from, _SalesActivity Function() save) {
    late final _SalesActivity entry;
    _updateDashboard(() => entry = save());
    Navigator.of(from).pushReplacement<void, void>(
      MaterialPageRoute(builder: (_) => _salesResult(entry)),
    );
  }

  Widget _salesHomeAction() {
    final next = _salesData.next;
    return next == null
        ? _action('Lihat riwayat', () => _select(_Tab.history))
        : _action(next.open, () => _openSalesJob(next));
  }

  void _openSalesVisit() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (page) => _SalesVisit(
        onTab: _goSalesTab,
        onSave: (store, result, time, note) => _saveSales(
          page,
          () => _salesData.recordVisit(store, result, time, note),
        ),
      ),
    ),
  );

  List<Widget> _salesTasks({bool disabled = false}) => [
    if (_salesData.jobs.isEmpty) ...[
      const _HandoffStateCard(
        'Belum ada tugas hari ini',
        'Tugas akan muncul setelah Supervisor menyetujui rencana distribusi.',
        'stoq-clipboard',
      ),
      _space,
      ..._handoffShortcuts(false),
    ],
    for (final job in _salesData.jobs) ...[
      _salesTaskCard(job, disabled: disabled),
      _space,
    ],
  ];

  Widget _salesTaskCard(
    _SalesJob job, {
    bool compact = false,
    bool disabled = false,
  }) {
    final done = _salesData.completed[job];
    return _SalesPanel(
      children: [
        _salesPair(job.title, _Tag(job.time, _mutedMint), strong: true),
        const SizedBox(height: 12),
        Text(job.store, style: _body(18, color: stoqInk, bold: true)),
        const SizedBox(height: 4),
        if (compact)
          Text(
            '${job.units} unit · ${job.items.length} produk · ${job.address}',
            style: _body(14),
          )
        else ...[
          Text(job.address, style: _body(14)),
          if (job.planId case final id?) ...[
            const SizedBox(height: 4),
            Text(
              'Terbit dari $id',
              style: _body(13, color: _green, bold: true),
            ),
          ],
          if (job.order case final order?)
            Text(
              'Asal transaksi ${order.entry.id}${order.shipmentId == null ? '' : ' · Kiriman ${order.shipmentId}'}',
              style: _body(13),
            ),
          const SizedBox(height: 12),
          _salesPair(
            job.deliveryJob ? 'Muatan' : 'Target pengambilan',
            Text(
              '${job.units} unit · ${job.items.length} produk',
              textAlign: TextAlign.end,
              style: _body(14, color: stoqInk, bold: true),
            ),
          ),
          const SizedBox(height: 12),
          _action(
            done == null
                ? job.open
                : 'Lihat bukti ${job.deliveryJob ? 'penyerahan' : 'pengambilan'}',
            disabled ? null : () => _openSalesJob(job),
            primary: false,
          ),
        ],
      ],
    );
  }

  void _openSalesJob(_SalesJob job) {
    if (_salesData.completed[job] case final entry?) {
      _openSalesActivity(entry, _Tab.tasks);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (pageContext) {
          ModalRoute.isCurrentOf(pageContext);
          final done = _salesData.completed[job];
          final delivery = job.deliveryJob;
          return _salesPage(
            title: job.title,
            subtitle: delivery
                ? 'Periksa muatan, lalu laporkan barang yang diserahkan.'
                : 'Periksa barang yang dijadwalkan untuk diambil.',
            active: _Tab.tasks,
            onTab: _goSalesTab,
            action: done == null
                ? _action(job.confirm, () => _salesConfirmJob(pageContext, job))
                : _action(
                    'Lihat bukti',
                    () => _openSalesActivity(done, _Tab.tasks),
                  ),
            children: [
              _SalesPanel(
                children: [
                  _salesPair(
                    job.id,
                    _Tag(done?.status ?? 'Disetujui SPV', _mint),
                    strong: true,
                  ),
                  const SizedBox(height: 12),
                  Text(job.store, style: _body(18, color: stoqInk, bold: true)),
                  const SizedBox(height: 4),
                  Text(job.address, style: _body(14)),
                  if (job.origin case final origin?) ...[
                    _smallSpace,
                    Text('Asal: $origin', style: _body(14)),
                  ],
                  const SizedBox(height: 12),
                  _salesPair(
                    'Jadwal',
                    Text(
                      '22 Des · ${job.time}',
                      textAlign: TextAlign.end,
                      style: _body(14, color: stoqInk, bold: true),
                    ),
                  ),
                ],
              ),
              _space,
              _SectionTitle(
                delivery ? 'Barang yang dikirim' : 'Barang yang diambil',
              ),
              _smallSpace,
              _SalesPanel(
                children: [
                  for (final MapEntry(key: product, value: qty)
                      in job.items.entries) ...[
                    _salesPair(
                      product,
                      Text(
                        '$qty unit',
                        style: _body(14, color: stoqInk, bold: true),
                      ),
                    ),
                    _smallSpace,
                  ],
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5F2EE),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: _salesPair(
                        delivery ? 'Total muatan' : 'Alasan retur',
                        Text(
                          delivery ? '${job.units} unit' : 'Kemasan penyok',
                          textAlign: TextAlign.end,
                          style: _body(14, color: stoqInk, bold: true),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _salesConfirmJob(BuildContext from, _SalesJob job) {
    Navigator.of(from).push<void>(
      MaterialPageRoute(
        builder: (page) => _SalesJobForm(
          job: job,
          onTab: _goSalesTab,
          onSave: (counts, note) {
            if (_salesData.completed.containsKey(job)) return;
            _saveSales(page, () => _workspace._recordJob(job, counts, note));
          },
        ),
      ),
    );
  }

  List<Widget> _salesHistory() => [
    if (_salesData.recent.isEmpty)
      const _TokoCard(
        'Belum ada aktivitas sesi ini',
        'Aktivitas yang dicatat di demo muncul di sini.',
      )
    else ...[
      const _SectionTitle('Sesi demo ini'),
      _smallSpace,
      for (final activity in _salesData.recent) ...[
        _salesActivityRow(activity),
        _smallSpace,
      ],
    ],
    _smallSpace,
    const _SectionTitle('Senin, 21 Desember'),
    _smallSpace,
    _salesActivityRow(
      const _SalesActivity(
        'Distribusi rute Waru',
        'Penugasan AI Agent',
        'Disetujui',
        'Rute Waru · 21 Desember',
        'Persetujuan penugasan',
        '08.00 · Penugasan AI Agent',
        'Rute Waru telah disetujui Supervisor dalam data contoh.',
      ),
    ),
  ];

  Widget _salesActivityRow(_SalesActivity entry) => StoqSurface(
    onTap: () => _openSalesActivity(entry, _Tab.history),
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _salesPair(
          entry.subject,
          _Tag(entry.status, entry.unsuccessful ? _amber : _mint),
          strong: true,
        ),
        const SizedBox(height: 4),
        Text('${entry.kind} · ${entry.summary}', style: _body(14)),
      ],
    ),
  );

  void _openSalesActivity(_SalesActivity entry, _Tab tab) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _salesPage(
            title: entry.resultTitle,
            subtitle: entry.reference,
            active: tab,
            onTab: _goSalesTab,
            children: [
              _TokoCard(entry.status, '${entry.summary}\n${entry.detail}'),
              if (entry.photos.isNotEmpty) ...[
                const _SectionTitle('Lampiran foto'),
                _smallSpace,
                _SalesPanel(children: [_SalesAttachments(entry.photos)]),
              ],
            ],
          ),
        ),
      );

  Widget _salesResult(_SalesActivity entry) => _salesPage(
    title: entry.resultTitle,
    subtitle: entry.reference,
    active: _Tab.history,
    onTab: _goSalesTab,
    back: false,
    action: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _action('Lihat riwayat', () => _goSalesTab(_Tab.history)),
        _smallSpace,
        _action(
          'Kembali ke beranda',
          () => _goSalesTab(_Tab.home),
          primary: false,
        ),
      ],
    ),
    children: [
      _SalesPanel(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _mint.$1,
                borderRadius: BorderRadius.circular(12),
              ),
              child: StoqIcon('stoq-sales-check', size: 22, color: _mint.$2),
            ),
          ),
          const SizedBox(height: 12),
          Text(entry.summary, style: _heading(18)),
          _smallSpace,
          Text(entry.detail, style: _body(14)),
          if (entry.photos.isNotEmpty) ...[
            _smallSpace,
            Text(
              '${entry.photos.length} foto tersimpan di sesi demo.',
              style: _body(13),
            ),
          ],
        ],
      ),
    ],
  );
}

class _SalesPanel extends StatelessWidget {
  const _SalesPanel({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => StoqSurface(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

Widget _salesPair(
  String label,
  Widget value, {
  bool strong = false,
  int labelFlex = 1,
}) => Row(
  children: [
    Expanded(
      flex: labelFlex,
      child: Text(
        label,
        style: _body(14, color: strong ? stoqInk : stoqMuted, bold: strong),
      ),
    ),
    const SizedBox(width: 8),
    Flexible(
      child: Align(alignment: Alignment.centerRight, child: value),
    ),
  ],
);

class _SalesJobForm extends StatefulWidget {
  const _SalesJobForm({
    required this.job,
    required this.onTab,
    required this.onSave,
  });
  final _SalesJob job;
  final ValueChanged<_Tab> onTab;
  final void Function(List<int> counts, String note) onSave;

  @override
  State<_SalesJobForm> createState() => _SalesJobFormState();
}

class _SalesJobFormState extends State<_SalesJobForm> {
  final _form = GlobalKey<FormState>();
  late final _counts = [
    for (final qty in widget.job.items.values)
      TextEditingController(text: '$qty'),
  ];
  final _note = TextEditingController();
  final _submitFocus = FocusNode();
  bool _confirming = false;

  @override
  void dispose() {
    for (final controller in [..._counts, _note]) {
      controller.dispose();
    }
    _submitFocus.dispose();
    super.dispose();
  }

  bool get _hasDifference => widget.job.items.values.indexed.any(
    (item) => _salesInteger(_counts[item.$1].text) != item.$2,
  );

  Future<void> _submit() async {
    if (_confirming || !await _validateSalesForm(_form)) return;
    if (!mounted || _confirming) return;
    final job = widget.job;
    final counts = _counts.map((c) => _salesInteger(c.text)!).toList();
    final note = _note.text.trim();
    final units = counts.fold(0, (a, b) => a + b);
    FocusScope.of(context).unfocus();
    setState(() => _confirming = true);
    final ok = await _salesConfirmation(
      context,
      title: job.deliveryJob
          ? 'Catat barang diserahkan?'
          : 'Catat pengambilan retur?',
      detail: job.deliveryJob
          ? '$units unit akan dicatat sebagai diserahkan. Toko masih perlu mengonfirmasi jumlah yang diterima.'
          : '$units unit akan dicatat sebagai diambil untuk dikembalikan ke distributor.',
      label: job.deliveryJob ? 'Catat penyerahan' : 'Catat pengambilan',
    );
    if (!mounted) return;
    if (ok == true) {
      widget.onSave(counts, note);
    } else {
      setState(() => _confirming = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _submitFocus.requestFocus();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    return _salesPage(
      title: job.formTitle,
      subtitle: job.deliveryJob
          ? 'Masukkan jumlah yang diserahkan ke toko.'
          : 'Masukkan jumlah retur yang berhasil diambil.',
      active: _Tab.tasks,
      onTab: widget.onTab,
      action: _action(
        job.save,
        _confirming ? null : _submit,
        focusNode: _submitFocus,
      ),
      children: [
        Form(
          key: _form,
          child: _SalesPanel(
            children: [
              _SalesField('Penugasan', child: _salesReadOnly(job.reference)),
              for (final (i, item) in job.items.entries.indexed) ...[
                _space,
                _salesQuantity(
                  '${item.key} · target ${item.value} unit',
                  _counts[i],
                  maximum: item.value,
                ),
              ],
              _space,
              _salesNotes(
                'Catatan selisih',
                job.deliveryJob
                    ? 'Catat barang yang kurang atau ditolak'
                    : 'Catat barang yang kurang atau gagal diambil',
                _note,
                validator: (value) =>
                    _hasDifference && (value ?? '').trim().isEmpty
                    ? 'Isi catatan untuk menjelaskan selisih.'
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<bool?> _salesConfirmation(
  BuildContext context, {
  required String title,
  required String detail,
  required String label,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: const Color(0xFFF9FFFC),
  barrierColor: const Color(0x70102920),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Builder(
        builder: (sheet) {
          final cancel = _action(
            'Batal',
            () => Navigator.pop(sheet, false),
            primary: false,
            border: const BorderSide(color: Color(0xFF68847A)),
          );
          final confirm = _action(label, () => Navigator.pop(sheet, true));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(header: true, child: Text(title, style: _heading(18))),
              _smallSpace,
              Text(detail, style: _body(14)),
              _space,
              LayoutBuilder(
                builder: (context, c) =>
                    c.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(15) > 22
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [cancel, _smallSpace, confirm],
                      )
                    : Row(
                        children: [
                          Expanded(child: cancel),
                          const SizedBox(width: 12),
                          Expanded(flex: 2, child: confirm),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    ),
  ),
);

int? _salesInteger(String? value) =>
    value != null && RegExp(r'^\d{1,9}$').hasMatch(value.trim())
    ? int.tryParse(value.trim())
    : null;

Future<bool> _validateSalesForm(GlobalKey<FormState> key) async {
  final errors = key.currentState!.validateGranularly();
  if (errors.isEmpty) return true;
  await Scrollable.ensureVisible(
    errors.first.context,
    alignment: .5,
    duration: const Duration(milliseconds: 180),
  );
  return false;
}

class _SalesField extends StatelessWidget {
  const _SalesField(this.label, {required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: _body(14, color: stoqInk, bold: true)),
      const SizedBox(height: 6),
      child,
    ],
  );
}

Widget _salesReadOnly(String text) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: const Color(0xFFE4F1ED),
    borderRadius: BorderRadius.circular(12),
  ),
  constraints: const BoxConstraints(minHeight: 48),
  alignment: Alignment.centerLeft,
  child: Text(text, style: _body(14, color: stoqInk)),
);

Widget _salesQuantity(
  String label,
  TextEditingController controller, {
  int? maximum,
  bool stepper = false,
}) {
  final field = TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    textAlign: stepper ? TextAlign.center : TextAlign.start,
    style: _body(16, color: stoqInk, bold: true),
    decoration: _salesDecoration(
      label,
      hint: stepper ? '0' : 'Isi jumlah',
    ).copyWith(suffixText: stepper ? null : 'unit'),
    validator: (value) {
      final count = _salesInteger(value);
      if (count == null) return 'Isi jumlah bulat, minimal 0 unit.';
      if (maximum != null && count > maximum) return 'Maksimal $maximum unit.';
      return null;
    },
  );
  return stepper ? field : _SalesField(label, child: field);
}

Widget _salesNotes(
  String label,
  String hint,
  TextEditingController controller, {
  FormFieldValidator<String>? validator,
}) => _SalesField(
  label,
  child: TextFormField(
    controller: controller,
    minLines: 2,
    maxLines: 4,
    maxLength: 240,
    validator: validator,
    style: _body(14, color: stoqInk),
    decoration: _salesDecoration(label, hint: hint).copyWith(counterText: ''),
  ),
);

InputDecoration _salesDecoration(String label, {String? hint}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
        gapPadding: 0,
      );
  return InputDecoration(
    labelText: label,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    labelStyle: const TextStyle(color: Colors.transparent, fontSize: 1),
    floatingLabelStyle: const TextStyle(color: Colors.transparent, fontSize: 1),
    hintText: hint,
    hintStyle: _body(14),
    errorMaxLines: 6,
    filled: true,
    fillColor: const Color(0xFFE4F1ED),
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    enabledBorder: border(const Color(0xFF68847A)),
    focusedBorder: border(_green, 2),
    errorBorder: border(const Color(0xFF852421)),
    focusedErrorBorder: border(const Color(0xFF852421), 2),
  );
}
