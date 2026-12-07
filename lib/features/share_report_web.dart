import 'dart:typed_data';
import 'dart:ui';

Future<void> shareReport(
  Uint8List bytes,
  String filename,
  Rect? anchor,
  bool Function() sessionActive,
) => throw UnsupportedError('Use the report download action on web');
