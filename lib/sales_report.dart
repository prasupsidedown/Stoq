part of 'dashboard_screen.dart';

const _carriedStock = 'Stok bawaan · Rute Waru';
const _salesLocations = [_carriedStock, 'Gudang distributor'];
const _salesProducts = [_tea, _coffee];
const _photoLimit = 3;
const _photoSize = 5 * 1024 * 1024;

class _SalesPhoto {
  const _SalesPhoto(this.name, this.bytes);
  final String name;
  final Uint8List bytes;

  static Future<_SalesPhoto> load(XFile file) async {
    if (await file.length() > _photoSize) {
      throw const FormatException('Foto melebihi 5 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > _photoSize) {
      throw const FormatException('Foto melebihi 5 MB.');
    }
    final png =
        bytes.length >= 8 &&
        const [
          137,
          80,
          78,
          71,
          13,
          10,
          26,
          10,
        ].indexed.every((b) => bytes[b.$1] == b.$2);
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) throw const FormatException('Pilih foto JPG atau PNG.');
    final preview = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 132,
      allowUpscaling: false,
    );
    try {
      (await preview.getNextFrame()).image.dispose();
    } finally {
      preview.dispose();
    }
    return _SalesPhoto(file.name, bytes);
  }
}

class _SalesStockReport extends StatefulWidget {
  const _SalesStockReport({
    required this.stock,
    required this.onTab,
    required this.onSave,
    required this.onSaved,
    required this.takeFault,
    required this.simulateSave,
    required this.revisions,
    required this.onRevise,
    this.revision,
  });

  final Map<(String, String), int> stock;
  final ValueChanged<_Tab> onTab;
  final _SupervisorReport? revision;
  final List<_SupervisorReport> revisions;
  final ValueChanged<_SupervisorReport> onRevise;
  final ValueChanged<_SalesActivity> onSaved;
  final DemoScenario Function() takeFault;
  final bool simulateSave;
  final _SalesActivity? Function(
    String location,
    String product,
    int units,
    String note,
    List<_SalesPhoto> photos,
  )
  onSave;

  @override
  State<_SalesStockReport> createState() => _SalesStockReportState();
}

class _SalesStockReportState extends State<_SalesStockReport> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _photos = <_SalesPhoto>[];
  String _location = _salesLocations.first;
  String _product = _salesProducts.first;
  String? _photoFeedback;
  bool _picking = false, _saving = false;
  String? _saveError;
  _SalesActivity? _committed;

  @override
  void initState() {
    super.initState();
    if (widget.revision case final report?) {
      _location = report.location;
      _product = report.product;
      _amount.text = '${report.actual}';
      _note.text = report.note;
      _photos.addAll(report.photos);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_saving && _committed != null) {
      widget.onSaved(_committed!);
      return;
    }
    if (_picking ||
        _saving ||
        !await _validateSalesForm(_form) ||
        !mounted ||
        _saving) {
      return;
    }
    final location = _location,
        product = _product,
        units = _salesInteger(_amount.text)!;
    final note = _note.text.trim();
    final photos = List<_SalesPhoto>.unmodifiable(_photos);
    setState(() {
      _saving = true;
      _saveError = null;
    });
    FocusScope.of(context).unfocus();
    final fault = widget.takeFault();
    if (widget.simulateSave) await Future<void>.delayed(_handoffDelay);
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent == false) {
      setState(() => _saving = false);
      return;
    }
    if (fault == DemoScenario.saveFailure) {
      setState(() {
        _saving = false;
        _saveError = 'Koneksi terputus. Isi laporan masih ada.';
      });
      return;
    }
    final entry = widget.onSave(location, product, units, note, photos);
    if (entry != null && fault != DemoScenario.saveUncertain) {
      widget.onSaved(entry);
      return;
    }
    setState(() {
      _saving = false;
      _committed = entry;
      _saveError = entry == null
          ? 'Laporan sudah berubah. Buka ulang laporan dari daftar.'
          : 'Konfirmasi belum diterima. Cek hasil sebelum mengirim ulang.';
    });
  }

  void _step(int step) {
    final value = ((_salesInteger(_amount.text) ?? 0) + step)
        .clamp(0, 999999999)
        .toString();
    _amount.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  Future<void> _pickPhotos() async {
    if (_picking || _photos.length >= _photoLimit) return;
    setState(() {
      _picking = true;
      _photoFeedback = null;
    });
    final added = <_SalesPhoto>[];
    String? feedback;
    try {
      final selected = await openFiles(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Foto JPG atau PNG',
            extensions: ['jpg', 'jpeg', 'png'],
            mimeTypes: ['image/jpeg', 'image/png'],
            uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
          ),
        ],
      );
      final capacity = _photoLimit - _photos.length;
      for (final file in selected.take(capacity)) {
        if (!mounted) return;
        try {
          added.add(await _SalesPhoto.load(file));
        } on FormatException catch (error) {
          feedback = error.message;
        } catch (_) {
          feedback =
              'Foto tidak bisa dibaca. Pilih ulang atau gunakan foto lain.';
        }
      }
      if (selected.length > capacity) {
        feedback =
            'Maksimal $_photoLimit foto per laporan.${feedback == null ? '' : ' $feedback'}';
      }
    } catch (_) {
      feedback =
          'Pemilih foto tidak bisa dibuka. Coba lagi tanpa mengisi ulang laporan.';
    }
    if (!mounted) return;
    setState(() {
      _photos.addAll(added);
      _photoFeedback = feedback;
      _picking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.stock[(_location, _product)];
    final revision = widget.revision;
    final locked = _saving || _committed != null;
    return _salesPage(
      title: revision == null ? 'Laporan Stok' : 'Perbaiki Laporan Stok',
      subtitle: revision?.reference ?? 'Perbarui jumlah stok yang kamu bawa.',
      active: _Tab.boxes,
      onTab: (tab) {
        if (tab != _Tab.boxes) widget.onTab(tab);
      },
      action: _action(
        _saving
            ? 'Sedang menyimpan…'
            : _committed != null
            ? 'Cek hasil simpan'
            : _saveError != null
            ? 'Kirim ulang laporan'
            : revision == null
            ? 'Simpan laporan'
            : 'Kirim ulang laporan',
        _picking || _saving ? null : _submit,
      ),
      children: [
        if (_saveError case final message?) ...[
          _HandoffStateCard(
            'Penyimpanan laporan',
            message,
            'stoq-report',
            failed: true,
          ),
          _space,
        ],
        if (revision == null)
          for (final report in widget.revisions.where(
            (r) => !locked && r.status == _ReportStatus.returned,
          )) ...[
            _InfoRow(
              'Perbaiki laporan ${report.id}',
              'stoq-report',
              detail: report.reason,
              onTap: () => widget.onRevise(report),
            ),
            _smallSpace,
          ]
        else
          _TokoCard('Alasan perbaikan', revision.reason),
        ExcludeFocus(
          excluding: locked,
          child: IgnorePointer(
            ignoring: locked,
            child: Form(
              key: _form,
              child: _SalesPanel(
                children: [
                  if (revision == null)
                    _salesDropdown(
                      'Lokasi stok',
                      _salesLocations,
                      _location,
                      (value) => setState(() => _location = value),
                    )
                  else
                    _SalesField(
                      'Lokasi stok',
                      child: _salesReadOnly(_location),
                    ),
                  const SizedBox(height: 12),
                  if (revision == null)
                    _salesDropdown(
                      'Produk',
                      _salesProducts,
                      _product,
                      (value) => setState(() => _product = value),
                    )
                  else
                    _SalesField('Produk', child: _salesReadOnly(_product)),
                  const SizedBox(height: 12),
                  _SalesField(
                    'Stok aktual (unit)',
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _stepButton(
                          'Kurangi satu unit',
                          'stoq-sales-minus',
                          -1,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _salesQuantity(
                            'Stok aktual (unit)',
                            _amount,
                            stepper: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _stepButton('Tambah satu unit', 'stoq-sales-plus', 1),
                      ],
                    ),
                  ),
                  if (last != null) ...[
                    const SizedBox(height: 4),
                    Text('Laporan terakhir: $last unit', style: _body(12)),
                  ],
                  const SizedBox(height: 12),
                  _salesNotes(
                    'Catatan selisih (opsional)',
                    'Contoh: 2 unit rusak kemasan, 1 unit hilang',
                    _note,
                  ),
                  const SizedBox(height: 12),
                  _salesPair(
                    'Lampiran foto (opsional)',
                    Text(
                      'Maks. $_photoLimit foto',
                      textAlign: TextAlign.end,
                      style: _body(13),
                    ),
                    strong: true,
                  ),
                  _smallSpace,
                  if (_photos.length < _photoLimit)
                    OutlinedButton.icon(
                      onPressed: _picking ? null : _pickPhotos,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: stoqInk,
                        backgroundColor: const Color(0xFFE4F1ED),
                        side: const BorderSide(color: Color(0xFF68847A)),
                        minimumSize: const Size(0, 64),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      icon: const StoqIcon('stoq-sales-camera', size: 24),
                      label: Text(
                        _picking ? 'Membaca foto…' : 'Pilih foto',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (_picking) ...[
                    _smallSpace,
                    const LinearProgressIndicator(
                      semanticsLabel: 'Membaca lampiran',
                    ),
                  ],
                  if (_photoFeedback case final feedback?) ...[
                    _smallSpace,
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        feedback,
                        style: _body(13, color: const Color(0xFF852421)),
                      ),
                    ),
                  ],
                  if (_photos.isNotEmpty) ...[
                    _smallSpace,
                    _SalesAttachments(
                      _photos,
                      onRemove: _picking
                          ? null
                          : (i) => setState(() {
                              _photos.removeAt(i);
                              _photoFeedback = null;
                            }),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'JPG/PNG, maks. 5 MB per foto. Foto tidak diunggah di mode demo.',
                    style: _body(12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepButton(String label, String icon, int step) => IconButton(
    tooltip: label,
    onPressed: () => _step(step),
    style: IconButton.styleFrom(
      minimumSize: const Size.square(48),
      backgroundColor: step > 0 ? stoqLime : Colors.white,
      side: const BorderSide(color: Color(0xFF68847A)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: StoqIcon(icon, size: 16),
  );
}

Widget _salesDropdown(
  String label,
  List<String> options,
  String? value,
  ValueChanged<String> onChanged, {
  String? hint,
}) => _SalesField(
  label,
  child: DropdownButtonFormField<String>(
    initialValue: value,
    hint: hint == null ? null : Text(hint, style: _body(14)),
    isExpanded: true,
    isDense: false,
    itemHeight: null,
    iconSize: 16,
    icon: const Padding(
      padding: EdgeInsets.only(left: 6),
      child: StoqIcon('stoq-sales-down', size: 16),
    ),
    decoration: _salesDecoration(label),
    selectedItemBuilder: (_) => [
      for (final option in options)
        Align(
          alignment: Alignment.centerLeft,
          child: Text(option, style: _body(14, color: stoqInk)),
        ),
    ],
    items: [
      for (final option in options)
        DropdownMenuItem(
          value: option,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(option, style: _body(14, color: stoqInk)),
          ),
        ),
    ],
    onChanged: (selected) {
      if (selected != null) onChanged(selected);
    },
    validator: (selected) => selected == null || !options.contains(selected)
        ? 'Pilih ${label.toLowerCase()}.'
        : null,
  ),
);

class _SalesVisit extends StatefulWidget {
  const _SalesVisit({required this.onTab, required this.onSave});

  final ValueChanged<_Tab> onTab;
  final void Function(String store, String result, String time, String note)
  onSave;

  @override
  State<_SalesVisit> createState() => _SalesVisitState();
}

class _SalesVisitState extends State<_SalesVisit> {
  static const _stores = ['Toko Awas Ombak', 'Toko Immortal', 'Toko Mexico'];
  static const _outcomes = [
    'Bertemu penanggung jawab toko',
    'Toko tutup',
    'Perlu kunjungan ulang',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  final _time = DateTime.now();
  String _store = _stores.first;
  String? _outcome;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String get _timestamp =>
      '${_time.day} ${_months[_time.month - 1]} ${_time.year}, ${_time.hour.toString().padLeft(2, '0')}.${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_saving || !await _validateSalesForm(_form) || !mounted || _saving) {
      return;
    }
    setState(() => _saving = true);
    FocusScope.of(context).unfocus();
    widget.onSave(_store, _outcome!, _timestamp, _note.text.trim());
  }

  @override
  Widget build(BuildContext context) => _salesPage(
    title: 'Kunjungan Toko',
    subtitle: 'Catat hasil kunjungan ke toko mitra.',
    active: _Tab.tasks,
    onTab: widget.onTab,
    action: _action('Simpan kunjungan', _saving ? null : _submit),
    children: [
      Form(
        key: _form,
        child: _SalesPanel(
          children: [
            _salesDropdown(
              'Toko',
              _stores,
              _store,
              (value) => setState(() => _store = value),
            ),
            _space,
            _SalesField('Waktu kunjungan', child: _salesReadOnly(_timestamp)),
            _space,
            _salesDropdown(
              'Hasil kunjungan',
              _outcomes,
              _outcome,
              (value) => setState(() => _outcome = value),
              hint: 'Pilih hasil kunjungan',
            ),
            _space,
            _salesNotes(
              'Catatan kunjungan (opsional)',
              'Tambahkan kebutuhan atau tindak lanjut toko',
              _note,
            ),
          ],
        ),
      ),
    ],
  );
}

class _SalesAttachments extends StatelessWidget {
  const _SalesAttachments(this.photos, {this.onRemove});
  final List<_SalesPhoto> photos;
  final ValueChanged<int>? onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, photo) in photos.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  photo.bytes,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  cacheWidth: 132,
                  excludeFromSemantics: true,
                  errorBuilder: (context, _, _) => const SizedBox.square(
                    dimension: 44,
                    child: StoqIcon('stoq-sales-camera'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(photo.name, softWrap: true, style: _body(13)),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Hapus foto ${index + 1}',
                  onPressed: () => onRemove!(index),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
    ],
  );
}
