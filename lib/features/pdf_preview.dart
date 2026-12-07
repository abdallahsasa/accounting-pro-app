import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../core/design.dart';
import 'report_pdf.dart';
import 'share_report_web.dart' if (dart.library.io) 'share_report_io.dart';

class ReportPdfPreview extends StatefulWidget {
  const ReportPdfPreview({
    super.key,
    required this.report,
    required this.output,
    required this.sessionActive,
  });

  final PdfReport report;
  final PdfOutput output;
  final bool Function() sessionActive;

  @override
  State<ReportPdfPreview> createState() => _ReportPdfPreviewState();
}

class _ReportPdfPreviewState extends State<ReportPdfPreview> {
  late Future<Uint8List> image = raster(0);
  bool busy = false;
  int page = 0;

  Future<Uint8List> raster(int index) async {
    if (!widget.sessionActive()) throw StateError('Locked');
    final rendered = await Printing.raster(
      widget.output.bytes,
      pages: [index],
      dpi: 105,
    ).first;
    return rendered.toPng();
  }

  void goTo(int index) => setState(() {
    page = index;
    image = raster(index);
  });

  Future<void> runAction(Future<void> Function() action) async {
    if (busy || !widget.sessionActive()) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted && widget.sessionActive()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'تعذّر إكمال إجراء PDF.',
                'Could not complete the PDF action.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.report.kind.title(widget.report.rtl))),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  tr(
                    context,
                    'النسخ المحفوظة أو المطبوعة أو المشتركة خارج حماية التطبيق.',
                    'Saved, printed or shared copies are outside app protection.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => runAction(() async {
                              await FilePicker.saveFile(
                                fileName: widget.report.filename,
                                mimeType: 'application/pdf',
                                bytes: widget.output.bytes,
                                allowedExtensions: const ['pdf'],
                              );
                            }),
                      icon: const Icon(Icons.download_outlined),
                      label: Text(tr(context, 'حفظ', 'Save')),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => runAction(() async {
                              await Printing.layoutPdf(
                                name: widget.report.filename,
                                format: PdfPageFormat.a4,
                                dynamicLayout: false,
                                onLayout: (_) {
                                  if (!widget.sessionActive()) {
                                    throw StateError('Locked');
                                  }
                                  return widget.output.bytes;
                                },
                              );
                            }),
                      icon: const Icon(Icons.print_outlined),
                      label: Text(tr(context, 'طباعة', 'Print')),
                    ),
                    if (!kIsWeb)
                      Builder(
                        builder: (anchorContext) => OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () {
                                  final box = anchorContext.findRenderObject();
                                  final origin = box is RenderBox
                                      ? box.localToGlobal(Offset.zero) &
                                            box.size
                                      : null;
                                  runAction(
                                    () => shareReport(
                                      widget.output.bytes,
                                      widget.report.filename,
                                      origin,
                                      widget.sessionActive,
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.share_outlined),
                          label: Text(tr(context, 'مشاركة', 'Share')),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          Expanded(
            child: FutureBuilder<Uint8List>(
              future: image,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final png = snapshot.data;
                if (png == null) {
                  return Center(
                    child: Text(
                      tr(
                        context,
                        'معاينة PDF غير متاحة على هذا الجهاز.',
                        'PDF preview is unavailable on this device.',
                      ),
                    ),
                  );
                }
                return Center(
                  child: InteractiveViewer(
                    child: Image.memory(png, fit: BoxFit.contain),
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: tr(context, 'الصفحة السابقة', 'Previous page'),
                onPressed: page > 0 ? () => goTo(page - 1) : null,
                icon: const Icon(Icons.navigate_before),
              ),
              Figure('${page + 1} / ${widget.output.pages}'),
              IconButton(
                tooltip: tr(context, 'الصفحة التالية', 'Next page'),
                onPressed: page + 1 < widget.output.pages
                    ? () => goTo(page + 1)
                    : null,
                icon: const Icon(Icons.navigate_next),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
