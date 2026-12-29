enum TokoKind {
  request('Permintaan'),
  stock('Laporan stok'),
  receipt('Penerimaan'),
  retur('Retur');

  const TokoKind(this.label);
  final String label;
}

class TokoEntry {
  const TokoEntry(
    this.kind,
    this.id,
    this.summary,
    this.status, [
    this.note = '',
  ]);

  final TokoKind kind;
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

typedef ReturnItem = (String product, String shipment);

class TokoOrder {
  TokoOrder(this.entry, this.product, this.units);

  TokoEntry entry;
  final String product;
  final int units;
  String? shipmentId;
  int? handedOver;
  TokoEntry? receipt;

  bool get retur => entry.kind == TokoKind.retur;
  bool get waiting =>
      entry.status == (retur ? 'Dalam peninjauan' : 'Menunggu persetujuan');
}

typedef TokoInput = ({ReturnItem item, int amount, int second, String note});
