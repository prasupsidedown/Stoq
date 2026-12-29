part of 'dashboard_screen.dart';

const _tokoTabs = [_Tab.home, _Tab.request, _Tab.boxes, _Tab.history];
const _coffee = 'Kopi Sachet 20 g';
const _tea = 'Teh Celup Kotak';
const _manifest = {_tea: 10, _coffee: 6};
const _green = Color(0xFF13533B);
const _brown = Color(0xFF714306);

enum _TokoKind {
  request(
    'Permintaan',
    'Permintaan Barang',
    'Ajukan stok ke distributor.',
    'Kirim permintaan',
    _Tab.request,
  ),
  stock(
    'Laporan stok',
    'Konfirmasi Stok Sisa',
    'Laporkan jumlah aktual di rak dan gudang.',
    'Konfirmasi stok sisa',
    _Tab.boxes,
  ),
  receipt(
    'Penerimaan',
    'Konfirmasi Penerimaan',
    'Cocokkan barang dengan kiriman dari sales.',
    'Konfirmasi penerimaan',
    _Tab.home,
  ),
  retur(
    'Retur',
    'Retur Barang',
    'Ajukan pengembalian ke distributor.',
    'Kirim retur',
    _Tab.history,
  );

  const _TokoKind(this.label, this.title, this.subtitle, this.action, this.tab);
  final String label, title, subtitle, action;
  final _Tab tab;
}

class _TokoEntry {
  const _TokoEntry(
    this.kind,
    this.id,
    this.summary,
    this.status, [
    this.note = '',
  ]);

  final _TokoKind kind;
  final String id, summary, status, note;
  String get title => '${kind.label} $id';
  bool get pending => const {
    'Menunggu persetujuan',
    'Dalam pengiriman',
    'Dalam peninjauan',
    'Pengambilan dijadwalkan',
    'Menunggu penerimaan',
    'Ada selisih',
  }.contains(status);
}

typedef _ReturnItem = (String product, String shipment);

class _TokoOrder {
  _TokoOrder(this.entry, this.product, this.units);

  _TokoEntry entry;
  final String product;
  final int units;
  String? shipmentId;
  int? handedOver;
  _TokoEntry? receipt;

  bool get retur => entry.kind == _TokoKind.retur;
  bool get waiting =>
      entry.status == (retur ? 'Dalam peninjauan' : 'Menunggu persetujuan');
}

class _TokoData {
  _TokoData({bool empty = false}) {
    if (empty) {
      stock.clear();
      history.removeWhere((entry) => entry.kind == _TokoKind.retur);
    }
  }

  static const _seedRequest = _TokoEntry(
    _TokoKind.request,
    '#REQ-012',
    '$_coffee · 24 unit',
    'Menunggu persetujuan',
  );

  final stock = {
    _coffee: 8,
    'Teh Melati 250 ml': 64,
    'Air Mineral 600 ml': 176,
  };
  final returnable = <_ReturnItem, int>{(_coffee, '#0241'): 8};
  final requests = <_TokoEntry>[
    _seedRequest,
    const _TokoEntry(
      _TokoKind.request,
      '#REQ-011',
      'Teh Melati 250 ml · 16 unit',
      'Dalam pengiriman',
    ),
    const _TokoEntry(
      _TokoKind.request,
      '#REQ-010',
      'Air Mineral 600 ml · 8 unit',
      'Selesai',
    ),
  ];
  final history = <_TokoEntry>[
    _seedRequest,
    const _TokoEntry(
      _TokoKind.receipt,
      '#0241',
      '8 unit',
      'Diterima',
      '$_coffee · 8 unit',
    ),
    const _TokoEntry(
      _TokoKind.retur,
      '#RET-003',
      '$_coffee · 2 unit',
      'Dalam peninjauan',
    ),
  ];
  int _nextRequest = 13;
  int _nextReturn = 4;
  int _nextStock = 1;
  int _nextShipment = 249;
  final orders = <_TokoOrder>[];
  _TokoEntry? receipt;

  int get totalStock => stock.values.fold(0, (sum, count) => sum + count);
  int get lowStock => stock.values.where((count) => count < 10).length;
  int get activeRequests => requests.where((entry) => entry.pending).length;

  void updateOrder(_TokoOrder order, String status, {String? note}) {
    final old = order.entry;
    final entry = _TokoEntry(
      old.kind,
      old.id,
      old.summary,
      status,
      note ?? old.note,
    );
    final index = requests.indexOf(old);
    if (index >= 0) requests[index] = entry;
    history[history.indexOf(old)] = entry;
    order.entry = entry;
  }

  void assign(_TokoOrder order) {
    if (!order.retur) {
      order.shipmentId = '#${(_nextShipment++).toString().padLeft(4, '0')}';
    }
    updateOrder(
      order,
      order.retur ? 'Pengambilan dijadwalkan' : 'Dalam pengiriman',
    );
  }

  _TokoEntry? save(_TokoKind kind, _TokoInput input, {_TokoOrder? order}) {
    if (kind == _TokoKind.receipt && order != null) {
      if (order.receipt != null) return order.receipt;
      final handed = order.handedOver;
      if (handed == null ||
          handed <= 0 ||
          input.amount < 0 ||
          input.amount > handed ||
          (input.amount != handed && input.note.isEmpty)) {
        return null;
      }
      final id = order.shipmentId!;
      final status = input.amount == handed ? 'Diterima' : 'Ada selisih';
      final entry = _TokoEntry(
        kind,
        id,
        '${input.amount} unit diterima',
        status,
        '${order.product}: ${input.amount} dari $handed unit. ${order.entry.id}.${input.note.isEmpty ? '' : '\nAlasan: ${input.note}'}',
      );
      stock.update(
        order.product,
        (n) => n + input.amount,
        ifAbsent: () => input.amount,
      );
      returnable[(order.product, id)] = input.amount;
      updateOrder(
        order,
        status,
        note: '${order.entry.note}\nPengiriman $id · ${entry.summary}'.trim(),
      );
      history.insert(0, entry);
      return order.receipt = entry;
    }
    if (kind == _TokoKind.receipt && receipt != null) return receipt;
    final (product, shipment) = input.item;
    final units = '${input.amount} unit';
    final entry = switch (kind) {
      _TokoKind.request => _TokoEntry(
        kind,
        _id('REQ', _nextRequest++),
        '$product · $units',
        'Menunggu persetujuan',
        input.note,
      ),
      _TokoKind.stock => _TokoEntry(
        kind,
        _id('STK', _nextStock++),
        '$product · $units',
        'Jumlah aktual tercatat',
        'Sebelumnya tercatat ${stock[product]} unit.',
      ),
      _TokoKind.receipt => _TokoEntry(
        kind,
        '#0248',
        '${input.amount + input.second} unit diterima',
        input.note.isEmpty ? 'Diterima' : 'Ada selisih',
        '$_tea: $units dari 10 unit.\n$_coffee: ${input.second} unit dari 6 unit.${input.note.isEmpty ? '' : '\nAlasan: ${input.note}'}',
      ),
      _TokoKind.retur => _TokoEntry(
        kind,
        _id('RET', _nextReturn++),
        '$product · $units',
        'Dalam peninjauan',
        'Pengiriman $shipment. Alasan: ${input.note}',
      ),
    };
    switch (kind) {
      case _TokoKind.request:
        requests.insert(0, entry);
        orders.add(_TokoOrder(entry, product, input.amount));
      case _TokoKind.stock:
        stock[product] = input.amount;
      case _TokoKind.receipt:
        receipt = entry;
        stock.update(
          _tea,
          (n) => n + input.amount,
          ifAbsent: () => input.amount,
        );
        stock.update(
          _coffee,
          (n) => n + input.second,
          ifAbsent: () => input.second,
        );
        returnable[(_tea, '#0248')] = input.amount;
        returnable[(_coffee, '#0248')] = input.second;
      case _TokoKind.retur:
        returnable[input.item] = returnable[input.item]! - input.amount;
        orders.add(_TokoOrder(entry, product, input.amount));
    }
    history.insert(0, entry);
    return entry;
  }

  String _id(String prefix, int number) =>
      '#$prefix-${number.toString().padLeft(3, '0')}';
}

typedef _TokoInput = ({_ReturnItem item, int amount, int second, String note});

extension _TokoPages on _DashboardScreenState {
  String get _tokoTabTitle => switch (_tab) {
    _Tab.request => 'Daftar Permintaan',
    _Tab.boxes => 'Daftar Stok',
    _ => 'Riwayat Transaksi',
  };

  String get _tokoTabSubtitle => switch (_tab) {
    _Tab.request => 'Pantau status permintaan stok.',
    _Tab.boxes =>
      _tokoData.stock.isEmpty || _readFor(_Tab.boxes)?.hasCache == false
          ? 'Persediaan produk di toko.'
          : '${_tokoData.totalStock} unit tercatat di toko.',
    _ => 'Permintaan, penerimaan, dan retur toko.',
  };

  Widget? _tokoTabAction() => switch (_tab) {
    _Tab.request => _action(
      'Buat permintaan',
      () => _openTokoForm(_TokoKind.request),
    ),
    _Tab.boxes when _tokoData.stock.isEmpty => _action(
      'Buka pengiriman',
      _openTracking,
    ),
    _Tab.history => _action('Lacak pengiriman', _openTracking, primary: false),
    _ => null,
  };

  List<Widget> _tokoRequests() => [
    if (_tokoData.requests.isEmpty)
      const _TokoCard(
        'Belum ada permintaan',
        'Buat permintaan ketika toko memerlukan tambahan stok.',
      ),
    for (final entry in _tokoData.requests)
      _TokoCard(
        entry.id,
        entry.summary,
        status: entry.status,
        pending: entry.pending,
        onTap: () => _openTokoEntry(context, entry, _Tab.request),
      ),
  ];

  List<Widget> _tokoStock({bool disabled = false}) => [
    if (_tokoData.stock.isEmpty) ...[
      const _HandoffStateCard(
        'Belum ada stok tercatat',
        'Stok akan muncul setelah kamu mencatat barang yang diterima dari Sales.',
        'stoq-boxes',
      ),
      _space,
      ..._handoffShortcuts(true),
    ],
    for (final MapEntry(key: product, value: count) in _tokoData.stock.entries)
      _TokoCard(
        product,
        '$count unit tercatat',
        status: count < 10
            ? (disabled ? 'Hampir habis' : 'Hampir habis · Konfirmasi stok')
            : 'Stok cukup',
        pending: count < 10,
        onTap: disabled
            ? null
            : () => _openTokoForm(_TokoKind.stock, initialProduct: product),
      ),
  ];

  List<Widget> _tokoHistory() {
    final entries = _tokoData.history
        .where(
          (entry) => _historyFilter == null || entry.kind == _historyFilter,
        )
        .toList();
    return [
      LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              constraints.maxWidth >= 330 &&
                  MediaQuery.textScalerOf(context).scale(12) <= 14
              ? 4
              : 2;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kind in <_TokoKind?>[
                null,
                _TokoKind.request,
                _TokoKind.receipt,
                _TokoKind.retur,
              ])
                SizedBox(
                  width: width,
                  child: Semantics(
                    selected: kind == _historyFilter,
                    child: _action(
                      kind?.label ?? 'Semua',
                      () => _filterHistory(kind),
                      primary: kind == _historyFilter,
                      size: 12,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
      if (entries.isEmpty) ...[
        _TokoCard(
          'Belum ada ${_historyFilter?.label.toLowerCase() ?? 'transaksi'}',
          _historyFilter == null
              ? 'Aktivitas muncul setelah kamu mencatat transaksi pertama.'
              : _historyFilter == _TokoKind.retur
              ? 'Tidak ada transaksi retur. Pilih Semua untuk melihat permintaan dan penerimaan.'
              : 'Pilih Semua untuk melihat transaksi lain.',
        ),
        if (_historyFilter != null)
          _action(
            'Tampilkan semua transaksi',
            () => _filterHistory(null),
            primary: false,
          ),
      ],
      for (final entry in entries)
        _TokoCard(
          _historyFilter == null ? entry.title : entry.id,
          _historyFilter == null
              ? '${entry.summary} · ${entry.status}'
              : entry.summary,
          status: _historyFilter == null ? null : entry.status,
          pending: entry.pending,
          onTap: () => _openTokoEntry(context, entry, _Tab.history),
        ),
    ];
  }

  void _goTokoTab(_Tab tab, {bool clearFilter = false}) {
    final dashboard = ModalRoute.of(context);
    Navigator.of(
      context,
    ).popUntil((route) => route == dashboard || route.isFirst);
    if (clearFilter) _filterHistory(null);
    _select(tab);
  }

  void _openTracking() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (pageContext) {
          ModalRoute.isCurrentOf(pageContext);
          final _TokoEntry? receipt = _tokoData.receipt;
          return _FieldPage(
            title: 'Lacak Pengiriman',
            subtitle: 'Pantau permintaan dan pengiriman barang.',
            active: _Tab.home,
            onTab: _goTokoTab,
            action: _action(
              receipt == null
                  ? 'Buka pengiriman #0248'
                  : 'Lihat penerimaan #0248',
              () => _openDelivery(pageContext, 0),
            ),
            children: [
              for (final order in _tokoData.orders.reversed.where(
                (order) => order.shipmentId != null,
              ))
                _TokoCard(
                  'Pengiriman ${order.shipmentId}',
                  _linkedShipmentDetail(order),
                  onTap: () => _openLinkedShipment(pageContext, order),
                ),
              for (final (index, delivery) in _deliveries.indexed)
                _TokoCard(
                  delivery.$1,
                  _deliveryDescription(index),
                  onTap: () => _openDelivery(pageContext, index),
                ),
            ],
          );
        },
      ),
    );
  }

  String _linkedShipmentDetail(_TokoOrder order) =>
      '${order.entry.id} · ${order.receipt?.summary ?? (order.handedOver == null ? order.product : '${order.handedOver} unit diserahkan')} · ${order.entry.status}';

  void _openLinkedShipment(BuildContext from, _TokoOrder order) {
    if (order.receipt case final receipt?) {
      _openTokoEntry(from, receipt, _Tab.home);
    } else if ((order.handedOver ?? 0) > 0) {
      _openTokoForm(_TokoKind.receipt, from: from, order: order);
    } else {
      Navigator.of(from).push<void>(
        MaterialPageRoute(
          builder: (_) => _FieldPage(
            title: 'Pengiriman ${order.shipmentId}',
            subtitle: _linkedShipmentDetail(order),
            active: _Tab.home,
            onTab: _goTokoTab,
            children: [
              _TokoCard(
                order.entry.status,
                order.handedOver == 0
                    ? 'Sales tidak menyerahkan barang. Tidak ada stok yang perlu dicatat.'
                    : 'Konfirmasi tersedia setelah Sales mencatat barang yang diserahkan.',
              ),
            ],
          ),
        ),
      );
    }
  }

  String _deliveryDescription(int index) => switch (index) {
    0 =>
      _tokoData.receipt == null
          ? '16 unit · Tiba di toko'
          : '${_tokoData.receipt!.summary} · ${_tokoData.receipt!.status}',
    1 => '8 unit · Diterima',
    _ => '12 unit · Dalam perjalanan',
  };

  void _openDelivery(BuildContext from, int index) {
    if (index == 0) {
      final receipt = _tokoData.receipt;
      if (receipt == null) {
        _openTokoForm(_TokoKind.receipt, from: from);
      } else {
        _openTokoEntry(from, receipt, _Tab.home);
      }
      return;
    }
    Navigator.of(from).push<void>(
      MaterialPageRoute(
        builder: (_) => _FieldPage(
          title: _deliveries[index].$1,
          subtitle: _deliveryDescription(index),
          active: _Tab.home,
          onTab: _goTokoTab,
          action:
              index == 1 && (_tokoData.returnable[(_coffee, '#0241')] ?? 0) > 0
              ? _action(
                  'Retur barang',
                  () =>
                      _openTokoForm(_TokoKind.retur, initialShipment: '#0241'),
                )
              : null,
          children: [
            _TokoCard(
              index == 1 ? 'Diterima' : 'Dalam perjalanan',
              index == 1
                  ? '$_coffee · 8 unit tercatat di toko.'
                  : 'Konfirmasi tersedia setelah barang tiba di toko.',
            ),
          ],
        ),
      ),
    );
  }

  void _openTokoEntry(BuildContext from, _TokoEntry entry, _Tab active) =>
      Navigator.of(from).push<void>(
        MaterialPageRoute(
          builder: (_) => _FieldPage(
            title: entry.title,
            subtitle: entry.summary,
            active: active,
            onTab: _goTokoTab,
            children: [
              _TokoCard(
                entry.status,
                entry.note.isEmpty ? entry.summary : entry.note,
                pending: entry.pending,
              ),
            ],
          ),
        ),
      );

  void _openTokoForm(
    _TokoKind kind, {
    BuildContext? from,
    String? initialProduct,
    String? initialShipment,
    _TokoOrder? order,
  }) {
    Navigator.of(from ?? context).push<void>(
      MaterialPageRoute(
        builder: (pageContext) => _TokoForm(
          kind: kind,
          data: _tokoData,
          initialProduct: initialProduct,
          initialShipment: initialShipment,
          order: order,
          onTab: _goTokoTab,
          onSave: (input) {
            _TokoEntry? entry;
            _updateDashboard(
              () => entry = _tokoData.save(kind, input, order: order),
            );
            if (entry == null) {
              Navigator.of(pageContext).pop();
              return;
            }
            Navigator.of(pageContext).pushReplacement<void, void>(
              MaterialPageRoute(builder: (_) => _tokoResult(entry!)),
            );
          },
        ),
      ),
    );
  }

  Widget _tokoResult(_TokoEntry entry) {
    final (title, status, description) = switch (entry.kind) {
      _TokoKind.request => (
        'Permintaan Terkirim',
        entry.status,
        'Permintaan ${entry.id} tercatat di demo. Pantau statusnya di Daftar Permintaan.',
      ),
      _TokoKind.stock => (
        'Stok Diperbarui',
        entry.status,
        '${entry.summary} tercatat di stok demo. ${entry.note}',
      ),
      _TokoKind.receipt => (
        'Penerimaan Tercatat',
        '${entry.summary}${entry.pending ? ' · Ada selisih' : ''}',
        entry.note,
      ),
      _TokoKind.retur => (
        'Retur Terkirim',
        'Retur sedang ditinjau',
        'Pengajuan ${entry.summary} tercatat di demo. ${entry.note}',
      ),
    };
    return _FieldPage(
      title: title,
      subtitle: entry.kind == _TokoKind.receipt
          ? 'Pengiriman ${entry.id}'
          : entry.summary,
      active: _Tab.history,
      onTab: _goTokoTab,
      back: false,
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _action(
            'Lihat riwayat',
            () => _goTokoTab(_Tab.history, clearFilter: true),
          ),
          _smallSpace,
          _action(
            'Kembali ke beranda',
            () => _goTokoTab(_Tab.home),
            primary: false,
          ),
        ],
      ),
      children: [
        StoqSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: entry.pending ? _amber.$1 : const Color(0xFFCFF3DD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: StoqIcon(
                  entry.pending ? 'stoq-toko-clock' : 'stoq-toko-check',
                  color: entry.pending ? _brown : _green,
                  size: 22,
                ),
              ),
              const SizedBox(height: 12),
              Text(status, style: _heading(18)),
              _smallSpace,
              Text(description, style: _body(14)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldPage extends StatelessWidget {
  const _FieldPage({
    required this.title,
    required this.subtitle,
    required this.active,
    required this.onTab,
    required this.children,
    this.action,
    this.back = true,
    this.tabs = _tokoTabs,
    this.roleLabel = 'Mitra Toko',
    this.backIcon = 'stoq-toko-back',
  });

  final String title, subtitle;
  final String roleLabel, backIcon;
  final List<_Tab> tabs;
  final _Tab active;
  final ValueChanged<_Tab> onTab;
  final List<Widget> children;
  final Widget? action;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final inline =
        keyboard ||
        MediaQuery.sizeOf(context).height < 500 ||
        MediaQuery.textScalerOf(context).scale(15) > 23;
    final top = MediaQuery.paddingOf(context).top == 0 ? 20.0 : 4.0;
    final footer = action;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: StoqBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(top: top, bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                ),
                                child: Row(
                                  children: [
                                    if (back) ...[
                                      IconButton(
                                        onPressed: () =>
                                            Navigator.maybePop(context),
                                        tooltip: 'Kembali',
                                        style: IconButton.styleFrom(
                                          minimumSize: const Size.square(44),
                                          backgroundColor: const Color(
                                            0xB3FFFFFF,
                                          ),
                                          side: const BorderSide(
                                            color: Colors.white,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                        ),
                                        icon: StoqIcon(backIcon, size: 18),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: Text('STOQ', style: _heading(18)),
                                    ),
                                    Flexible(
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: _Tag(roleLabel, (
                                          Colors.white.withValues(alpha: .68),
                                          _green,
                                        )),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _space,
                              Semantics(
                                header: true,
                                child: Text(title, style: _heading(24)),
                              ),
                              const SizedBox(height: 4),
                              Text(subtitle, style: _body(14)),
                              _space,
                              ...children,
                              _smallSpace,
                              Text('Data demo', style: _body(12)),
                              if (inline && footer != null) ...[_space, footer],
                            ],
                          ),
                        ),
                      ),
                      if (!inline && footer != null) ...[
                        SizedBox(width: double.infinity, child: footer),
                        _space,
                      ],
                      if (!keyboard) ...[
                        _dashboardNav(tabs, active, onTab),
                        _space,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TokoCard extends StatelessWidget {
  const _TokoCard(
    this.title,
    this.subtitle, {
    this.status,
    this.pending = false,
    this.dark = false,
    this.onTap,
  });

  final String title, subtitle;
  final String? status;
  final bool pending, dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: StoqSurface(
      dark: dark,
      radius: dark ? 22 : 18,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: _body(16, color: dark ? Colors.white : stoqInk, bold: true),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: _body(14, color: dark ? _navInk : stoqMuted)),
          if (status case final label?) ...[
            const SizedBox(height: 6),
            Text(
              label,
              style: _body(14, color: pending ? _brown : _green, bold: true),
            ),
          ],
        ],
      ),
    ),
  );
}

class _TokoForm extends StatefulWidget {
  const _TokoForm({
    required this.kind,
    required this.data,
    required this.onTab,
    required this.onSave,
    this.initialProduct,
    this.initialShipment,
    this.order,
  });
  final _TokoKind kind;
  final _TokoData data;
  final String? initialProduct, initialShipment;
  final _TokoOrder? order;
  final ValueChanged<_Tab> onTab;
  final ValueChanged<_TokoInput> onSave;

  @override
  State<_TokoForm> createState() => _TokoFormState();
}

class _TokoFormState extends State<_TokoForm> {
  static const _reasons = ['Kemasan rusak', 'Kedaluwarsa', 'Lainnya'];
  final _form = GlobalKey<FormState>();
  final _focus = List.generate(3, (_) => FocusNode());
  final _submitFocus = FocusNode();
  final _fields = List.generate(3, (_) => GlobalKey<FormFieldState<String>>());
  late final TextEditingController _amount, _second, _note;
  late final List<_ReturnItem> _items;
  late _ReturnItem _item;
  String _reason = _reasons.first;
  bool _saving = false;

  _TokoKind get _kind => widget.kind;
  int get _limit => widget.data.returnable[_item] ?? 0;
  Map<String, int> get _sent => widget.order == null
      ? _manifest
      : {widget.order!.product: widget.order!.handedOver!};
  MapEntry<String, int> get _firstSent => _sent.entries.first;
  MapEntry<String, int>? get _secondSent => _sent.entries.skip(1).firstOrNull;

  @override
  void initState() {
    super.initState();
    final data = widget.data;
    _items = _kind == _TokoKind.retur
        ? [
            for (final entry in data.returnable.entries)
              if (entry.value > 0) entry.key,
          ]
        : [
            for (final product
                in _kind == _TokoKind.request
                    ? {...data.stock.keys, _coffee, _tea}
                    : data.stock.keys)
              (product, ''),
          ];
    _item = (widget.initialProduct ?? _coffee, widget.initialShipment ?? '');
    if (!_items.contains(_item) && _items.isNotEmpty) _item = _items.first;
    _amount = TextEditingController(
      text: switch (_kind) {
        _TokoKind.request => '24',
        _TokoKind.stock => '',
        _TokoKind.receipt => '${_firstSent.value}',
        _TokoKind.retur => _limit == 1 ? '1' : '2',
      },
    );
    _second = TextEditingController(
      text: '${_kind == _TokoKind.receipt ? (_secondSent?.value ?? 0) : 0}',
    );
    _note = TextEditingController();
  }

  @override
  void dispose() {
    for (final node in _focus) {
      node.dispose();
    }
    _submitFocus.dispose();
    _amount.dispose();
    _second.dispose();
    _note.dispose();
    super.dispose();
  }

  int? _number(String? text) =>
      text != null && RegExp(r'^[0-9]{1,9}$').hasMatch(text.trim())
      ? int.tryParse(text.trim())
      : null;

  String? _difference() {
    final a = _number(_amount.text), b = _number(_second.text);
    final first = _firstSent, second = _secondSent;
    if (a == null || b == null || a > first.value || b > (second?.value ?? 0)) {
      return null;
    }
    final differences = [
      if (a != first.value) '${first.value - a} unit ${first.key}',
      if (second != null && b != second.value)
        '${second.value - b} unit ${second.key}',
    ];
    return differences.isEmpty ? null : differences.join(' dan ');
  }

  Future<void> _submit() async {
    if (_saving) return;
    final errors = _form.currentState!.validateGranularly();
    if (errors.isNotEmpty) {
      final first = errors.first;
      final slot = _fields.indexWhere((key) => key.currentState == first);
      if (slot >= 0) _focus[slot].requestFocus();
      await Scrollable.ensureVisible(
        first.context,
        alignment: .5,
        duration: const Duration(milliseconds: 180),
      );
      return;
    }
    final note = _note.text.trim();
    final input = (
      item: _item,
      amount: _number(_amount.text)!,
      second: _kind == _TokoKind.receipt ? _number(_second.text)! : 0,
      note: switch (_kind) {
        _TokoKind.retur => _reason == 'Lainnya' ? note : _reason,
        _TokoKind.receipt when _difference() == null => '',
        _ => note,
      },
    );
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    if (_kind == _TokoKind.receipt || _kind == _TokoKind.retur) {
      final receipt = _kind == _TokoKind.receipt;
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: const Color(0xFFF9FFFC),
        barrierColor: const Color(0x70102920),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheet) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  receipt ? 'Catat penerimaan?' : 'Kirim pengajuan retur?',
                  style: _heading(18),
                ),
                _smallSpace,
                Text(
                  receipt
                      ? '${input.amount + input.second} unit akan ditambahkan ke stok demo. ${_difference() == null ? '' : 'Penerimaan dicatat dengan selisih.'}'
                      : '${input.amount} unit ${input.item.$1} akan tercatat sebagai pengajuan demo. Stok tidak berubah.',
                  style: _body(14),
                ),
                _space,
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cancel = _action(
                      'Batal',
                      () => Navigator.pop(sheet, false),
                      primary: false,
                      border: const BorderSide(color: Color(0xFF68847A)),
                    );
                    final confirm = _action(
                      receipt ? 'Catat penerimaan' : 'Kirim retur',
                      () => Navigator.pop(sheet, true),
                    );
                    if (constraints.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(15) > 22) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [cancel, _smallSpace, confirm],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: cancel),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: confirm),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted) return;
      if (confirmed != true) {
        setState(() => _saving = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _submitFocus.requestFocus();
        });
        return;
      }
    }
    widget.onSave(input);
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = _items.isNotEmpty || _kind == _TokoKind.receipt;
    final (product, _) = _item;
    return _FieldPage(
      title: _kind.title,
      subtitle: _kind.subtitle,
      active: _kind.tab,
      onTab: widget.onTab,
      action: canEdit
          ? _action(
              _kind.action,
              _saving ? null : _submit,
              focusNode: _submitFocus,
            )
          : null,
      children: [
        if (_kind == _TokoKind.stock)
          _TokoCard(
            'Total stok tercatat',
            '${widget.data.totalStock} unit',
            dark: true,
          ),
        if (_kind == _TokoKind.receipt)
          _TokoCard(
            'Pengiriman ${widget.order?.shipmentId ?? '#0248'}',
            '${_sent.length} produk · Dikirim ${_sent.values.fold(0, (sum, units) => sum + units)} unit',
            dark: true,
          ),
        if (!canEdit)
          const _TokoCard(
            'Belum ada produk',
            'Barang bisa dipilih setelah penerimaan dicatat.',
          ),
        if (canEdit)
          StoqSurface(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_kind == _TokoKind.request ||
                      _kind == _TokoKind.retur) ...[
                    _fieldLabel(
                      'Produk',
                      DropdownButtonFormField<_ReturnItem>(
                        initialValue: _item,
                        isExpanded: true,
                        decoration: _fieldDecoration('Produk'),
                        items: [
                          for (final option in _items)
                            DropdownMenuItem(
                              value: option,
                              child: Text(
                                option.$2.isEmpty
                                    ? option.$1
                                    : '${option.$1} · Pengiriman ${option.$2}',
                                style: _body(14, color: stoqInk),
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _item = value);
                        },
                      ),
                    ),
                    _space,
                  ],
                  if (_kind == _TokoKind.stock) ...[
                    _fieldLabel(
                      product,
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE4F1ED),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Stok tercatat ${widget.data.stock[product]} unit',
                          style: _body(14, color: stoqInk),
                        ),
                      ),
                    ),
                    _space,
                  ],
                  _quantity(
                    switch (_kind) {
                      _TokoKind.request => 'Jumlah yang diminta',
                      _TokoKind.stock => 'Jumlah aktual',
                      _TokoKind.receipt =>
                        '${_firstSent.key} · dikirim ${_firstSent.value} unit',
                      _TokoKind.retur => 'Jumlah retur',
                    },
                    _amount,
                    0,
                    minimum:
                        _kind == _TokoKind.request || _kind == _TokoKind.retur
                        ? 1
                        : 0,
                    maximum: switch (_kind) {
                      _TokoKind.receipt => _firstSent.value,
                      _TokoKind.retur => _limit,
                      _ => null,
                    },
                  ),
                  if (_kind == _TokoKind.receipt) ...[
                    if (_secondSent case final second?) ...[
                      _space,
                      _quantity(
                        '${second.key} · dikirim ${second.value} unit',
                        _second,
                        1,
                        maximum: second.value,
                      ),
                    ],
                    _space,
                    _notes(
                      'Alasan selisih (wajib jika berbeda)',
                      'Tidak ada selisih',
                      (_) {
                        final difference = _difference();
                        return difference != null && _note.text.trim().isEmpty
                            ? 'Isi alasan untuk selisih $difference.'
                            : null;
                      },
                    ),
                  ],
                  if (_kind == _TokoKind.request) ...[
                    _space,
                    _notes('Catatan opsional', 'Tulis kebutuhan toko'),
                  ],
                  if (_kind == _TokoKind.retur) ...[
                    _space,
                    _fieldLabel(
                      'Alasan retur',
                      DropdownButtonFormField<String>(
                        initialValue: _reason,
                        isExpanded: true,
                        decoration: _fieldDecoration('Alasan retur'),
                        items: [
                          for (final reason in _reasons)
                            DropdownMenuItem(
                              value: reason,
                              child: Text(
                                reason,
                                style: _body(14, color: stoqInk),
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _reason = value);
                        },
                      ),
                    ),
                    if (_reason == 'Lainnya') ...[
                      _space,
                      _notes(
                        'Alasan lain',
                        'Jelaskan alasan retur',
                        (value) => (value ?? '').trim().isEmpty
                            ? 'Isi alasan retur.'
                            : null,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _quantity(
    String label,
    TextEditingController controller,
    int slot, {
    int minimum = 0,
    int? maximum,
  }) => _fieldLabel(
    label,
    TextFormField(
      key: _fields[slot],
      controller: controller,
      focusNode: _focus[slot],
      keyboardType: TextInputType.number,
      style: _body(14, color: stoqInk),
      decoration: _fieldDecoration(
        label,
        hint: '0',
      ).copyWith(suffixText: 'unit'),
      validator: (value) {
        final amount = _number(value);
        if (amount == null || amount < minimum) {
          return minimum == 0
              ? 'Isi jumlah bulat, minimal 0 unit.'
              : 'Isi jumlah minimal 1 unit.';
        }
        if (maximum != null && amount > maximum) {
          return 'Maksimal $maximum unit dari kiriman ini.';
        }
        return null;
      },
    ),
  );

  Widget _notes(
    String label,
    String hint, [
    FormFieldValidator<String>? validator,
  ]) => _fieldLabel(
    label,
    TextFormField(
      key: _fields[2],
      controller: _note,
      focusNode: _focus[2],
      minLines: 1,
      maxLines: 4,
      maxLength: 240,
      decoration: _fieldDecoration(label, hint: hint).copyWith(counterText: ''),
      style: _body(14, color: stoqInk),
      validator: validator,
    ),
  );

  Widget _fieldLabel(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(label, style: _body(14, color: stoqInk, bold: true)),
      ),
      const SizedBox(height: 6),
      field,
    ],
  );

  InputDecoration _fieldDecoration(String label, {String? hint}) {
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
      floatingLabelStyle: const TextStyle(
        color: Colors.transparent,
        fontSize: 1,
      ),
      hintText: hint,
      hintStyle: _body(14),
      errorMaxLines: 5,
      filled: true,
      fillColor: const Color(0xFFE4F1ED),
      constraints: const BoxConstraints(minHeight: 48),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      enabledBorder: border(const Color(0xFF68847A)),
      focusedBorder: border(_green, 2),
      errorBorder: border(const Color(0xFF852421)),
      focusedErrorBorder: border(const Color(0xFF852421), 2),
    );
  }
}
