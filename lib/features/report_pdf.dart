import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/design.dart' show amount, quantity;
import '../core/owner_api.dart';

enum ReportKind {
  financial('الملخص المالي التنفيذي', 'Executive financial summary'),
  branches('مقارنة أداء الأفرع', 'Branch performance comparison'),
  inventory('المخزون والنواقص', 'Inventory and low stock'),
  shifts('الورديات وفروقات النقد', 'Cashier shifts and cash variance');

  const ReportKind(this.arabic, this.english);
  final String arabic;
  final String english;

  String title(bool rtl) => rtl ? arabic : english;
}

class PdfReport {
  PdfReport({
    required this.kind,
    required this.data,
    required this.query,
    required this.organization,
    required this.branch,
    required this.rtl,
    required this.generatedAt,
    this.cachedAt,
  });

  final ReportKind kind;
  final Json data;
  final Json query;
  final String organization;
  final String branch;
  final bool rtl;
  final DateTime generatedAt;
  final String? cachedAt;

  String tr(String ar, String en) => rtl ? ar : en;

  String get filename =>
      'threedigit-${kind.name}-${generatedAt.toUtc().millisecondsSinceEpoch}.pdf';

  List<Json> rows(String key) => jsonRows(data[key] ?? const []);
}

class PdfJob {
  PdfJob(this.report, this.arabic, this.latin, this.mono);
  final PdfReport report;
  final ByteData arabic;
  final ByteData latin;
  final ByteData mono;
}

const _obsidian = PdfColor.fromInt(0xFF0B1120);
const _canvas = PdfColor.fromInt(0xFFF8FAFC);
const _border = PdfColor.fromInt(0xFFE2E8F0);
const _muted = PdfColor.fromInt(0xFF475569);
const _blue = PdfColor.fromInt(0xFF2563EB);
const _green = PdfColor.fromInt(0xFF059669);
const _amber = PdfColor.fromInt(0xFFD97706);
const _rose = PdfColor.fromInt(0xFFDC2626);

typedef PdfOutput = ({Uint8List bytes, int pages});

Future<PdfOutput> generateReportPdf(PdfJob job) async {
  final report = job.report;
  final arabic = pw.Font.ttf(job.arabic);
  final latin = pw.Font.ttf(job.latin);
  final mono = pw.Font.ttf(job.mono);
  final title = report.kind.title(report.rtl);
  final document = pw.Document(
    title: title,
    author: 'Threedigit Accounting PRO',
  );
  final layout = _PdfLayout(report, arabic, latin, mono);
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(30, 26, 30, 24),
      maxPages: 1000,
      textDirection: report.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      header: (_) => layout.header(title),
      footer: (context) =>
          layout.footer(context.pageNumber, context.pagesCount),
      build: (_) => layout.content(),
    ),
  );
  final bytes = await document.save();
  return (bytes: bytes, pages: document.document.pdfPageList.pages.length);
}

class _PdfLayout {
  _PdfLayout(this.report, this.arabic, this.latin, this.mono);
  final PdfReport report;
  final pw.Font arabic;
  final pw.Font latin;
  final pw.Font mono;

  String tr(String ar, String en) => report.tr(ar, en);

  pw.Widget text(
    Object? value, {
    bool figure = false,
    bool latinOnly = false,
    double size = 9,
    PdfColor color = _obsidian,
    pw.TextAlign? alignment,
  }) {
    final string = value?.toString() ?? '—';
    final includesArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(string);
    return pw.Text(
      string,
      textAlign: alignment,
      textDirection: figure || latinOnly || (!report.rtl && !includesArabic)
          ? pw.TextDirection.ltr
          : pw.TextDirection.rtl,
      style: pw.TextStyle(
        font: figure
            ? mono
            : (report.rtl || includesArabic) && !latinOnly
            ? arabic
            : latin,
        fontFallback: [arabic, latin, mono],
        fontSize: size,
        color: color,
      ),
    );
  }

  pw.Widget header(String title) => pw.Container(
    decoration: const pw.BoxDecoration(color: _obsidian),
    margin: const pw.EdgeInsets.only(bottom: 12),
    padding: const pw.EdgeInsets.all(14),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        text('Threedigit Accounting PRO', latinOnly: true, color: _canvas),
        text(title, color: _canvas, size: 19),
        text(report.organization, color: _canvas, size: 11),
      ],
    ),
  );

  pw.Widget footer(int page, int count) => pw.Container(
    margin: const pw.EdgeInsets.only(top: 8),
    padding: const pw.EdgeInsets.only(top: 5),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _border)),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        text('Threedigit Owner', latinOnly: true, color: _muted),
        text('$page / $count', figure: true, color: _muted),
      ],
    ),
  );

  pw.Widget metadata(
    String caption,
    Object? value, {
    bool figure = false,
    PdfColor color = _muted,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: pw.Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        text(caption, color: color),
        text(value, figure: figure, color: color),
      ],
    ),
  );

  String iso(DateTime time) => time.toUtc().toIso8601String();
  String money(Json row, String key, [String unit = 'USD']) =>
      amount(row[key], unit);

  List<pw.Widget> content() {
    final serverTime = report.data['generated_at'];
    final query = report.query;
    return [
      metadata(tr('الفرع', 'Branch'), report.branch),
      if (report.kind != ReportKind.inventory)
        metadata(
          tr('الفترة', 'Period'),
          '${query['from']} – ${query['to']}',
          figure: true,
        )
      else
        metadata(
          tr('نطاق البيانات', 'Data scope'),
          tr('لقطة المخزون الحالي', 'Current inventory snapshot'),
        ),
      if (query['q'] case final String search)
        metadata(tr('البحث', 'Search'), search),
      if (query['low_stock_only'] == 1) text(tr('نواقص فقط', 'Low stock only')),
      metadata(
        tr('وقت التوليد', 'Generated at'),
        iso(report.generatedAt),
        figure: true,
      ),
      metadata(
        tr('وقت بيانات الخادم', 'Server data time'),
        serverTime,
        figure: true,
      ),
      if (report.cachedAt case final cached?) ...[
        text(
          tr('نسخة محفوظة دون اتصال', 'Offline cached snapshot'),
          color: _amber,
          size: 11,
        ),
        metadata(
          tr('وقت حفظ اللقطة', 'Snapshot saved at'),
          cached,
          figure: true,
          color: _amber,
        ),
      ],
      pw.SizedBox(height: 10),
      ...switch (report.kind) {
        ReportKind.financial => financial(),
        ReportKind.branches => branches(),
        ReportKind.inventory => inventory(),
        ReportKind.shifts => shifts(),
      },
    ];
  }

  pw.Widget table(
    List<String> headers,
    List<List<String>> values,
    Set<int> numbers, {
    Map<int, PdfColor Function(String)> colors = const {},
  }) {
    if (values.isEmpty) {
      return text(tr('لا توجد بيانات مطابقة.', 'No matching data.'));
    }
    final indices = List.generate(headers.length, (index) => index);
    final order = report.rtl ? indices.reversed : indices;
    return pw.Table(
      defaultColumnWidth: const pw.FlexColumnWidth(),
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _border, width: .5),
      ),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: _obsidian),
          children: [
            for (final index in order)
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: text(
                  headers[index],
                  color: _canvas,
                  size: 8,
                  alignment: numbers.contains(index)
                      ? pw.TextAlign.center
                      : null,
                ),
              ),
          ],
        ),
        for (final (rowIndex, row) in values.indexed)
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: rowIndex.isEven ? _canvas : PdfColors.white,
            ),
            children: [
              for (final index in order)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 6,
                  ),
                  child: text(
                    row[index],
                    figure: numbers.contains(index),
                    size: 8,
                    alignment: numbers.contains(index)
                        ? pw.TextAlign.center
                        : null,
                    color: colors[index]?.call(row[index]) ?? _obsidian,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  List<pw.Widget> financial() {
    final totals = jsonObject(report.data['totals']);
    final fields = [
      ('gross_sales_usd', 'إجمالي المبيعات', 'Gross sales'),
      ('returns_usd', 'المرتجعات', 'Returns'),
      ('discounts_usd', 'الخصومات', 'Discounts'),
      ('net_sales_usd', 'صافي المبيعات', 'Net sales'),
      ('cogs_usd', 'تكلفة البضاعة المباعة', 'Cost of goods sold'),
      ('gross_profit_usd', 'مجمل الربح', 'Gross profit'),
      ('expenses_usd', 'المصروفات', 'Expenses'),
      ('net_profit_usd', 'صافي الربح', 'Net profit'),
      ('cash_in_usd', 'النقد الداخل', 'Cash in'),
      ('cash_out_usd', 'النقد الخارج', 'Cash out'),
      ('receivables_total_usd', 'ذمم العملاء', 'Receivables'),
      ('payables_total_usd', 'ذمم الموردين', 'Payables'),
      ('inventory_value_usd', 'قيمة لقطة المخزون', 'Inventory snapshot value'),
    ];
    return [
      text(
        tr('المؤشرات المالية', 'Financial indicators'),
        color: _blue,
        size: 12,
      ),
      table(
        [tr('المؤشر', 'Indicator'), 'USD'],
        [
          for (final (key, ar, en) in fields) [tr(ar, en), money(totals, key)],
        ],
        {1},
      ),
      if (report.rows('daily_trend').isNotEmpty) ...[
        pw.SizedBox(height: 12),
        text(tr('الاتجاه اليومي', 'Daily trend'), color: _blue, size: 12),
        table(
          [
            tr('تاريخ العمل', 'Business date'),
            tr('صافي المبيعات', 'Net sales'),
            tr('صافي الربح', 'Net profit'),
          ],
          [
            for (final row in report.rows('daily_trend'))
              [
                value(row, 'business_date'),
                money(row, 'net_sales_usd'),
                money(row, 'net_profit_usd'),
              ],
          ],
          {0, 1, 2},
        ),
      ],
    ];
  }

  List<pw.Widget> branches() {
    final rows = report.rows('branch_comparison');
    return [
      if (rows.isNotEmpty)
        pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text(tr('صافي المبيعات', 'Net sales'), color: _blue),
              text(tr('صافي الربح', 'Net profit'), color: _green),
              for (final row in rows.take(8)) ...[
                text(value(row, 'name')),
                ...branchBars(row, rows),
              ],
            ],
          ),
        ),
      table(
        [
          tr('الفرع', 'Branch'),
          tr('المبيعات', 'Net sales'),
          tr('الربح', 'Net profit'),
          tr('المصروفات', 'Expenses'),
          tr('الفواتير', 'Invoices'),
          tr('آخر مزامنة', 'Last sync'),
        ],
        [
          for (final row in rows)
            [
              value(row, 'name'),
              money(row, 'net_sales_usd'),
              money(row, 'net_profit_usd'),
              money(row, 'expenses_usd'),
              quantity(row['invoice_count']),
              value(row, 'last_synced_at'),
            ],
        ],
        {1, 2, 3, 4, 5},
      ),
    ];
  }

  List<pw.Widget> branchBars(Json row, List<Json> rows) {
    final metrics = [('net_sales_usd', _blue), ('net_profit_usd', _green)];
    final maxValue = rows
        .expand((item) => metrics.map((metric) => item[metric.$1]))
        .whereType<num>()
        .fold<num>(0, (max, number) => number.abs() > max ? number.abs() : max);
    if (maxValue == 0) return [];
    return [
      for (final (key, color) in metrics)
        if (row[key] case final num value)
          pw.Directionality(
            textDirection: pw.TextDirection.ltr,
            child: pw.Row(
              children: [
                pw.SizedBox(
                  width: 120,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Container(
                      width: value < 0 ? 120 * value.abs() / maxValue : 0,
                      height: 5,
                      color: color,
                    ),
                  ),
                ),
                pw.Container(width: .5, height: 7, color: _muted),
                pw.Container(
                  width: value > 0 ? 120 * value / maxValue : 0,
                  height: 5,
                  color: color,
                ),
                pw.SizedBox(width: 8),
                text(amount(value, 'USD'), figure: true, size: 7),
              ],
            ),
          ),
    ];
  }

  List<pw.Widget> inventory() => [
    metadata(
      tr('الأصناف المطابقة', 'Matching items'),
      quantity(report.data['count']),
      figure: true,
    ),
    table(
      [
        tr('الصنف', 'Product'),
        tr('الفرع', 'Branch'),
        'SKU',
        tr('الكمية', 'Qty'),
        tr('حد التنبيه', 'Minimum'),
        tr('القيمة', 'Value'),
        tr('الحالة', 'Status'),
      ],
      [
        for (final row in report.rows('items'))
          [
            value(row, 'product_name'),
            value(row, 'branch_name'),
            value(row, 'sku'),
            quantity(row['stock_qty']),
            quantity(row['min_stock_alert']),
            money(row, 'stock_value_usd'),
            switch (row['is_low_stock']) {
              true => tr('ناقص', 'Low'),
              false => tr('متاح', 'Available'),
              _ => '—',
            },
          ],
      ],
      {2, 3, 4, 5},
      colors: {6: (status) => status == tr('ناقص', 'Low') ? _rose : _muted},
    ),
  ];

  List<pw.Widget> shifts() => [
    for (final unit in ['USD', 'SYP']) ...[
      text(unit, figure: true, color: _blue, size: 12),
      table(
        [
          tr('الكاشير', 'Cashier'),
          tr('الفرع', 'Branch'),
          tr('تاريخ العمل', 'Business date'),
          tr('المتوقع', 'Expected'),
          tr('المعدود', 'Counted'),
          tr('الفرق', 'Variance'),
        ],
        [
          for (final row in report.rows('shifts'))
            [
              value(row, 'cashier_name'),
              row['branch'] is Json
                  ? value(row['branch'] as Json, 'name')
                  : value(row, 'branch'),
              value(row, 'business_date'),
              money(row, 'expected_${unit.toLowerCase()}', unit),
              money(row, 'counted_${unit.toLowerCase()}', unit),
              money(row, 'variance_${unit.toLowerCase()}', unit),
            ],
        ],
        {2, 3, 4, 5},
        colors: {
          5: (sign) => sign == '—'
              ? _muted
              : sign.startsWith('-')
              ? _rose
              : sign == amount(0, unit)
              ? _green
              : _amber,
        },
      ),
      pw.SizedBox(height: 12),
    ],
  ];

  String value(Json row, String field) => row[field]?.toString() ?? '—';
}
