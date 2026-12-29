import 'dart:typed_data';

import 'toko_transaction.dart';

class SalesPhoto {
  const SalesPhoto(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

class SalesJob {
  const SalesJob(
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
  final TokoOrder? order;
  bool get deliveryJob => !pickupJob;
  int get units => items.values.fold(0, (a, b) => a + b);
  String get reference => '$id · $store';
  String get status => deliveryJob ? 'Diserahkan' : 'Diambil';
}

class SalesActivity {
  const SalesActivity(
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
  final List<SalesPhoto> photos;
  bool get unsuccessful =>
      status == 'Tidak diserahkan' || status == 'Tidak diambil';
}
