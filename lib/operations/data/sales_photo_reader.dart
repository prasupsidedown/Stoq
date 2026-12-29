import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';

import '../domain/sales_activity.dart';

const _photoSize = 5 * 1024 * 1024;

Future<SalesPhoto> readSalesPhoto(XFile file) async {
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
  return SalesPhoto(file.name, bytes);
}
