import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareReport(
  Uint8List bytes,
  String filename,
  Rect? anchor,
  bool Function() sessionActive,
) async {
  final cache = await getTemporaryDirectory();
  final directory = await cache.createTemp('owner-report-');
  final file = File.fromUri(directory.uri.resolve(filename));
  try {
    await file.writeAsBytes(bytes, flush: true);
    if (!sessionActive()) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf', name: filename)],
        sharePositionOrigin: anchor,
      ),
    );
  } finally {
    if (await file.exists()) await file.delete();
    await directory.delete();
  }
}
