import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'demo_role.dart';
import 'stoq_surface.dart';

part 'toko_flow.dart';

const _navInk = Color(0xFFE0EDE7);
const _date = 'Selasa, 22 Desember 2026';
const _task = '16 unit · 2 produk · Jl. Raya Waru No. 24';
const _amber = (Color(0xFFFFEFCB), Color(0xFF714306));
const _deliveries = [
  (
    'Pengiriman #0248',
    '16 unit tiba di toko',
    'Konfirmasi',
    'stoq-delivery',
    (Color(0xFFD9EBFF), Color(0xFF19487A)),
  ),
  (
    'Pengiriman #0241',
    '8 unit diterima',
    'Diterima',
    'stoq-archive',
    (Color(0xFFC9F1DD), Color(0xFF13533B)),
  ),
  (
    'Pengiriman #0236',
    '12 unit dalam perjalanan',
    'Dikirim',
    'stoq-archive',
    _amber,
  ),
];

TextStyle _heading(
  double size, {
  Color color = stoqInk,
  double height = 1.28,
}) => TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w700,
  fontSize: size,
  height: height,
  letterSpacing: 0,
  color: color,
);

TextStyle _body(double size, {Color color = stoqMuted, bool bold = false}) =>
    TextStyle(
      fontSize: size,
      height: 1.4,
      letterSpacing: 0,
      color: color,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
    );

const _space = SizedBox(height: 16);
const _smallSpace = SizedBox(height: 8);

enum _Tab {
  home('Beranda', 'stoq-home'),
  request('Permintaan', 'stoq-request'),
  tasks('Penugasan', 'stoq-clipboard'),
  boxes('Stok', 'stoq-boxes'),
  stock('Stok', 'stoq-stock'),
  history('Riwayat', 'stoq-history'),
  team('Sales', 'stoq-team'),
  ai('AI Agent', 'stoq-ai');

  const _Tab(this.label, this.icon);
  final String label;
  final String icon;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.role});

  final DemoRole role;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  _Tab _tab = _Tab.home;
  final _tokoData = _TokoData();
  _TokoKind? _historyFilter;

  void _select(_Tab tab) => setState(() => _tab = tab);

  void _filterHistory(_TokoKind? kind) => setState(() => _historyFilter = kind);

  void _recordToko(VoidCallback update) => setState(update);

  void _showDetail(String title, String description) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFFF3FAF4),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: _heading(20))),
                  IconButton(
                    tooltip: 'Tutup pratinjau',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              _smallSpace,
              Text(description, style: _body(16)),
              _space,
              Text('Data demo. Tidak ada data yang dikirim.', style: _body(13)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (role, title, subtitle, tabs) = switch (widget.role) {
      DemoRole.toko => (
        'Mitra Toko',
        'Selamat pagi, Mitra Toko!',
        'Pantau stok, permintaan, dan pengiriman.',
        _tokoTabs,
      ),
      DemoRole.sales => (
        'Sales · Rute Waru',
        'Selamat pagi, Raka',
        _date,
        const [_Tab.home, _Tab.tasks, _Tab.boxes, _Tab.history],
      ),
      DemoRole.supervisor => (
        'Supervisor',
        'Dashboard Operasional',
        '$_date · Area Sidoarjo',
        const [_Tab.home, _Tab.stock, _Tab.team, _Tab.ai],
      ),
    };
    final home = _tab == _Tab.home;
    final toko = widget.role == DemoRole.toko;
    final footer = home
        ? _footer()
        : toko
        ? _tokoTabAction()
        : null;
    final inlineActions =
        MediaQuery.textScalerOf(context).scale(13) > 18 ||
        MediaQuery.sizeOf(context).height < 500;
    final top = MediaQuery.paddingOf(context).top == 0 ? 20.0 : 4.0;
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
                          key: toko ? PageStorageKey(_tab) : ValueKey(_tab),
                          padding: EdgeInsets.only(top: top, bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('STOQ', style: _heading(18)),
                                  ),
                                  Flexible(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: _roleChip(role),
                                    ),
                                  ),
                                ],
                              ),
                              _space,
                              Semantics(
                                header: true,
                                child: Text(
                                  home
                                      ? title
                                      : toko
                                      ? _tokoTabTitle
                                      : _tab.label,
                                  style: _heading(24),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                home
                                    ? subtitle
                                    : toko
                                    ? _tokoTabSubtitle
                                    : 'Pratinjau akun demo',
                                style: _body(14),
                              ),
                              _space,
                              if (home)
                                ...switch (widget.role) {
                                  DemoRole.toko => _toko(),
                                  DemoRole.sales => _sales(),
                                  DemoRole.supervisor => _supervisor(),
                                }
                              else
                                ..._tabContent(),
                              _smallSpace,
                              Text('Data demo', style: _body(12)),
                              if (inlineActions && footer != null) ...[
                                _space,
                                footer,
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (!inlineActions && footer != null) ...[
                        SizedBox(width: double.infinity, child: footer),
                        _space,
                      ],
                      _dashboardNav(tabs, _tab, _select),
                      const SizedBox(height: 16),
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

  Widget _roleChip(String label) => Tooltip(
    message: 'Ganti akun demo',
    child: TextButton(
      onPressed: () => Navigator.of(context).maybePop(),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(vertical: 8),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xB3FFFFFF),
          border: Border.all(color: Colors.white),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
        child: Text(
          label,
          style: _body(12, color: const Color(0xFF1C4034), bold: true),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  List<Widget> _toko() => [
    StoqSurface(
      dark: true,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      onTap: () => _select(_Tab.boxes),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: Color(0x22FFFFFF),
            child: StoqIcon('stoq-archive', color: Color(0xFFC5F65B), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stok saat ini', style: _body(14, color: _navInk)),
                const SizedBox(height: 4),
                Text(
                  '${_tokoData.totalStock} unit',
                  style: _heading(26, color: Colors.white, height: 1.23),
                ),
              ],
            ),
          ),
          const StoqIcon('stoq-chevron', color: _navInk, size: 12),
        ],
      ),
    ),
    _space,
    _metrics([
      ('${_tokoData.lowStock}', 'Hampir habis'),
      ('${_tokoData.activeRequests}', 'Permintaan aktif'),
    ], padding: 16),
    _space,
    Row(
      children: [
        const Expanded(child: _SectionTitle('Pengiriman')),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _openTracking,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              child: Text(
                'Lihat semua',
                textAlign: TextAlign.end,
                style: _body(14, color: stoqInk, bold: true),
              ),
            ),
          ),
        ),
      ],
    ),
    ..._shipmentRows(),
  ];

  List<Widget> _shipmentRows() => [
    for (final (index, (name, detail, status, icon, colors))
        in _deliveries.indexed)
      Padding(
        padding: EdgeInsets.only(bottom: name == _deliveries.last.$1 ? 0 : 8),
        child: _InfoRow(
          name,
          icon,
          detail: index == 0 && _tokoData.receipt != null
              ? _deliveryDescription(index)
              : detail,
          trailing: index == 0 && _tokoData.receipt != null
              ? _Tag(_tokoData.receipt!.status, const (
                  Color(0xFFC9F1DD),
                  Color(0xFF13533B),
                ))
              : _Tag(status, colors),
          onTap: () => _openDelivery(context, index),
        ),
      ),
  ];

  Widget _nextTask() => StoqSurface(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Pengiriman barang', style: _body(14, bold: true)),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: _Tag('09.00–11.00', (
                  Color(0xFFDDEEE7),
                  Color(0xFF26473C),
                )),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Toko Immortal', style: _body(18, color: stoqInk, bold: true)),
        const SizedBox(height: 10),
        Text(_task, style: _body(14)),
      ],
    ),
  );

  void _showDelivery() =>
      _showDetail('Pengiriman barang', 'Toko Immortal · 09.00–11.00\n$_task');

  List<Widget> _sales() => [
    StoqSurface(
      dark: true,
      radius: 22,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tugas selesai hari ini',
            style: _body(14, color: Colors.white, bold: true),
          ),
          _smallSpace,
          Row(
            children: [
              Expanded(
                child: Text(
                  '8 / 12',
                  style: _heading(32, color: Colors.white, height: 1.2),
                ),
              ),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '4 tugas tersisa',
                    textAlign: TextAlign.end,
                    style: _body(14, color: stoqLime, bold: true),
                  ),
                ),
              ),
            ],
          ),
          _smallSpace,
          const LinearProgressIndicator(
            value: 8 / 12,
            minHeight: 8,
            color: stoqLime,
            backgroundColor: Color(0xFF43594F),
            trackGap: 0,
            stopIndicatorRadius: 0,
            borderRadius: BorderRadius.all(Radius.circular(4)),
            semanticsLabel: 'Tugas selesai, 8 dari 12',
          ),
        ],
      ),
    ),
    _space,
    const _SectionTitle('Tugas berikutnya'),
    _smallSpace,
    _nextTask(),
    _space,
    const _SectionTitle('Akses cepat'),
    _smallSpace,
    _InfoRow(
      'Catat kunjungan toko',
      'stoq-pin',
      compact: true,
      arrow: 'stoq-next',
      onTap: () => _showDetail(
        'Catat kunjungan toko',
        'Kunjungan berikutnya: Toko Immortal · Jl. Raya Waru No. 24. Pencatatan kunjungan belum terhubung.',
      ),
    ),
    _smallSpace,
    _InfoRow(
      'Lihat semua penugasan',
      'stoq-clipboard',
      compact: true,
      arrow: 'stoq-next',
      onTap: () => _select(_Tab.tasks),
    ),
  ];

  List<Widget> _supervisor() => [
    StoqSurface(
      dark: true,
      radius: 22,
      padding: const EdgeInsets.all(16),
      onTap: _showPlan,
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
              const Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _Tag('Perlu ditinjau', _amber),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final label in ['Rencana AI', 'Laporan masuk'])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: _body(12, color: _navInk)),
                      const SizedBox(height: 2),
                      Text('1', style: _heading(24, color: Colors.white)),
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
    _metrics(const [('1.248', 'Unit tersedia'), ('6', 'Permintaan toko')]),
    _smallSpace,
    _metrics(const [
      ('8 / 12', 'Tugas selesai'),
      ('4 unit', 'Retur dijadwalkan'),
    ]),
    _space,
    const _SectionTitle('Tindak lanjut'),
    _smallSpace,
    _InfoRow(
      'Validasi Laporan',
      'stoq-report',
      detail: '1 laporan stok menunggu tinjauan',
      onTap: () => _showDetail(
        'Validasi Laporan',
        'Satu laporan stok menunggu tinjauan. Validasi laporan belum terhubung.',
      ),
    ),
    _smallSpace,
    _InfoRow(
      'Riwayat & Audit Log',
      'stoq-history',
      detail: 'Keputusan dan hasil eksekusi',
      onTap: () => _showDetail(
        'Riwayat & Audit Log',
        'Belum ada keputusan yang dieksekusi dalam sesi demo ini.',
      ),
    ),
  ];

  void _showPlan() => _showDetail(
    'Rencana AI',
    'Rekomendasi distribusi: kirim 24 unit Kopi Sachet ke Toko A. Rencana ini masih perlu ditinjau.',
  );

  List<Widget> _tabContent() => switch (_tab) {
    _Tab.request => _tokoRequests(),
    _Tab.boxes when widget.role == DemoRole.toko => _tokoStock(),
    _Tab.boxes || _Tab.stock => [
      if (widget.role == DemoRole.supervisor)
        _metrics(const [
          ('1.248', 'Unit tersedia'),
          ('4 unit', 'Retur dijadwalkan'),
        ])
      else
        StoqSurface(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Muatan pengiriman berikutnya: 16 unit untuk Toko Immortal.',
            style: _body(14),
          ),
        ),
    ],
    _Tab.tasks => [
      _nextTask(),
      _space,
      _action('Buka pengiriman', _showDelivery),
    ],
    _Tab.history when widget.role == DemoRole.toko => _tokoHistory(),
    _Tab.history => [
      StoqSurface(
        padding: const EdgeInsets.all(16),
        child: Text(
          '8 dari 12 tugas selesai hari ini. Rincian riwayat belum terhubung.',
          style: _body(14),
        ),
      ),
    ],
    _Tab.team => [
      _metrics(const [('8 / 12', 'Tugas selesai')]),
      _space,
      _nextTask(),
    ],
    _Tab.ai => [
      _InfoRow(
        'Rencana AI',
        'stoq-ai',
        detail: '1 rencana perlu ditinjau',
        onTap: _showPlan,
      ),
    ],
    _Tab.home => [],
  };

  Widget? _footer() => switch (widget.role) {
    DemoRole.toko => LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(13) > 18;
        final actions = [
          _action(
            'Minta barang',
            () => _openTokoForm(_TokoKind.request),
            size: 13,
          ),
          _action(
            'Lapor stok',
            () => _openTokoForm(_TokoKind.stock),
            size: 13,
            primary: false,
          ),
          _action(
            'Retur barang',
            () => _openTokoForm(_TokoKind.retur),
            size: 13,
            primary: false,
          ),
        ];
        if (largeText || constraints.maxWidth < 255) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              actions[0],
              _smallSpace,
              actions[1],
              _smallSpace,
              actions[2],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: actions[0]),
            const SizedBox(width: 8),
            Expanded(child: actions[1]),
            const SizedBox(width: 8),
            Expanded(child: actions[2]),
          ],
        );
      },
    ),
    DemoRole.sales => SizedBox(
      width: double.infinity,
      child: _action('Buka pengiriman', _showDelivery),
    ),
    DemoRole.supervisor => null,
  };
}

Widget _dashboardNav(List<_Tab> tabs, _Tab active, ValueChanged<_Tab> select) =>
    StoqSurface(
      dark: true,
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: Semantics(
                selected: tab == active,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  focusColor: const Color(0x6696EB14),
                  onTap: () => select(tab),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 30,
                          decoration: BoxDecoration(
                            color: tab == active
                                ? stoqLime
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: StoqIcon(
                            tab.icon,
                            color: tab == active ? stoqInk : _navInk,
                            size: 21,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tab.label,
                          textAlign: TextAlign.center,
                          style: _body(
                            12,
                            color: tab == active ? Colors.white : _navInk,
                            bold: tab == active,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

Widget _action(
  String label,
  VoidCallback? onPressed, {
  bool primary = true,
  double size = 15,
  FocusNode? focusNode,
  BorderSide? border,
}) => FilledButton(
  onPressed: onPressed,
  focusNode: focusNode,
  style: FilledButton.styleFrom(
    backgroundColor: primary ? stoqLime : const Color(0xCCFFFFFF),
    foregroundColor: stoqInk,
    side: border ?? (primary ? null : const BorderSide(color: Colors.white)),
    minimumSize: const Size(0, 48),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    textStyle: _body(size, bold: true),
  ),
  child: Text(label, textAlign: TextAlign.center),
);

Widget _metrics(List<(String, String)> items, {double padding = 12}) =>
    IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i != 0) const SizedBox(width: 12),
            Expanded(
              child: StoqSurface(
                padding: EdgeInsets.all(padding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(items[i].$1, style: _heading(24, height: 1.2)),
                    const SizedBox(height: 4),
                    Text(items[i].$2, style: _body(14)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
  final String label;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(label, style: _heading(18)));
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.colors);
  final String label;
  final (Color, Color) colors;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: colors.$1,
      borderRadius: BorderRadius.circular(10),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: _body(12, color: colors.$2, bold: true),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(
    this.title,
    this.icon, {
    this.detail,
    this.trailing,
    this.arrow = 'stoq-chevron',
    this.compact = false,
    required this.onTap,
  });

  final String title;
  final String icon;
  final String? detail;
  final Widget? trailing;
  final String arrow;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => StoqSurface(
    radius: compact ? 14 : 18,
    onTap: onTap,
    padding: compact
        ? const EdgeInsets.all(8)
        : trailing != null
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 16)
        : const EdgeInsets.all(12),
    child: Row(
      children: [
        Container(
          alignment: Alignment.center,
          width: compact ? 32 : (trailing != null ? 40 : 44),
          height: compact ? 32 : (trailing != null ? 40 : 44),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F0EA),
            borderRadius: BorderRadius.circular(compact ? 8 : 12),
          ),
          child: StoqIcon(icon, size: 20),
        ),
        SizedBox(width: compact ? 8 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: _body(
                  trailing != null ? 16 : 14,
                  color: stoqInk,
                  bold: true,
                ),
              ),
              if (detail case final text?) ...[
                const SizedBox(height: 2),
                Text(text, style: _body(14)),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (trailing case final badge?)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 104),
            child: badge,
          )
        else
          StoqIcon(arrow, color: stoqMuted, size: compact ? 16 : 14),
      ],
    ),
  );
}
