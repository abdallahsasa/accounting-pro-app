import 'dart:io';

import 'package:accounting_pro/core/owner_api.dart';
import 'package:accounting_pro/features/report_pdf.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ByteData arabic;
  late ByteData latin;
  late ByteData mono;

  setUpAll(() async {
    arabic = await rootBundle.load('assets/fonts/Cairo-400.ttf');
    latin = await rootBundle.load('assets/fonts/PlusJakartaSans-400.ttf');
    mono = await rootBundle.load('assets/fonts/JetBrainsMono-400.ttf');
  });

  for (final rtl in [true, false]) {
    for (final kind in ReportKind.values) {
      test('${kind.name} exports a valid ${rtl ? 'Arabic' : 'English'} PDF', () async {
        // The inventory values are from the example in the API specification.
        final item = <String, dynamic>{
          'product_name': rtl ? 'شاشة الهاتف' : 'iPhone 13 Pro OLED Screen',
          'branch_name': rtl ? 'الفرع الرئيسي' : 'Main Branch',
          'sku': 'SCR-IP13P',
          'stock_qty': 2,
          'min_stock_alert': 3,
          'stock_value_usd': 190.0,
          'is_low_stock': true,
        };
        final Json data = switch (kind) {
          ReportKind.financial => {
            'totals': {'net_sales_usd': 13850, 'net_profit_usd': 4250},
            'daily_trend': [],
          },
          ReportKind.branches => {
            'branch_comparison': [
              {
                'name': rtl ? 'الفرع الرئيسي' : 'Main Branch',
                'net_sales_usd': 9200,
                'net_profit_usd': 2800,
              },
            ],
          },
          ReportKind.inventory => {'count': 70, 'items': List.filled(70, item)},
          // Boundary inputs exercise formatting and are never used by the app.
          ReportKind.shifts => {
            'shifts': [
              {
                'branch': rtl ? 'الفرع الرئيسي' : 'Main Branch',
                'business_date': '2026-12-06',
                'variance_usd': -0.01,
                'variance_syp': 0,
              },
            ],
          },
        };
        final report = PdfReport(
          kind: kind,
          data: data,
          query: kind == ReportKind.inventory
              ? {'q': 'SCR', 'low_stock_only': 1}
              : {'from': '2026-11-07', 'to': '2026-12-06'},
          organization: 'X Caffe',
          branch: rtl ? 'جميع الأفرع' : 'All branches',
          rtl: rtl,
          generatedAt: DateTime.utc(2026, 12, 6, 15),
          cachedAt: kind == ReportKind.financial
              ? '2026-12-06T15:00:00Z'
              : null,
        );
        final output = await generateReportPdf(
          PdfJob(report, arabic, latin, mono),
        );
        expect(String.fromCharCodes(output.bytes.take(5)), '%PDF-');
        expect(output.pages, kind == ReportKind.inventory ? greaterThan(1) : 1);
        final inspection = Platform.environment['OWNER_PDF_INSPECTION'];
        if (inspection != null) {
          final file = File.fromUri(
            Directory(inspection).uri
                .resolve('${kind.name}-${rtl ? 'ar' : 'en'}.pdf'),
          );
          await file.writeAsBytes(output.bytes);
        }
      });
    }
  }
}
