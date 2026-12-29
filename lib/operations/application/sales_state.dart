part of 'stock_operations.dart';

class SalesState {
  SalesState({required List<SalesJob> jobs, required this._hasSeedTasks})
    : _jobs = List.of(jobs);

  late final jobs = UnmodifiableListView(_jobs);
  late final completed = UnmodifiableMapView(_completed);
  late final recent = UnmodifiableListView(_recent);
  late final stock = UnmodifiableMapView(_stock);

  final List<SalesJob> _jobs;
  final bool _hasSeedTasks;
  final _completed = <SalesJob, SalesActivity>{};
  final _recent = <SalesActivity>[];
  final _stock = <(String, String), int>{};
  int get completedCount => (_hasSeedTasks ? 8 : 0) + _completed.length;
  int get taskCount =>
      (_hasSeedTasks ? 12 : 0) +
      _jobs.where((job) => job.planId != null).length;
  SalesJob? get next =>
      _jobs.where((job) => !_completed.containsKey(job)).firstOrNull;

  SalesActivity _recordJob(SalesJob job, List<int> counts, String note) {
    final units = counts.fold(0, (a, b) => a + b);
    final details = [
      for (final (i, item) in job.items.entries.indexed)
        '${item.key}: ${counts[i]} dari ${item.value} unit',
      if (note.isNotEmpty) 'Catatan selisih: $note',
      if (job.deliveryJob && units > 0)
        'Toko masih perlu mengonfirmasi penerimaan.',
    ];
    final result = SalesActivity(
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
    _completed[job] = result;
    _recent.insert(0, result);
    return result;
  }

  SalesActivity _recordStock(SupervisorReport report) {
    final location = report.location, product = report.product;
    final units = report.actual, note = report.note;
    _stock[(location, product)] = units;
    final result = SalesActivity(
      location,
      'Pembaruan stok',
      'Tercatat',
      report.reference,
      'Laporan Tersimpan',
      'Stok aktual tercatat',
      'Laporan stok $units unit $product tersimpan di sesi demo.${note.isEmpty ? '' : '\nCatatan: $note'}',
      photos: report.photos,
    );
    _recent.insert(0, result);
    return result;
  }

  SalesActivity _recordVisit(
    String store,
    String result,
    String time,
    String note,
  ) {
    final activity = SalesActivity(
      store,
      'Kunjungan toko',
      'Tercatat',
      store,
      'Kunjungan Tercatat',
      'Hasil kunjungan tersimpan',
      '$time · $result${note.isEmpty ? '' : '\nCatatan: $note'}',
    );
    _recent.insert(0, activity);
    return activity;
  }
}
