import 'package:accounting_pro/core/design.dart';
import 'package:accounting_pro/core/owner_api.dart';
import 'package:accounting_pro/core/owner_state.dart';
import 'package:accounting_pro/features/portal_reports.dart';
import 'package:accounting_pro/features/report_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _EmptyReportsApi extends OwnerApi {
  _EmptyReportsApi({required this.populated});

  final bool populated;
  final requests = <(String, Json?)>[];

  @override
  Future<Json> read(
    OwnerSession session,
    String endpoint,
    String language, [
    Json? query,
  ]) async {
    requests.add((endpoint, query));
    return switch (endpoint) {
      'dashboard' => {
        'filters': query,
        'totals': <String, dynamic>{},
        'branch_comparison': [
          if (populated)
            {
              'id': 1,
              'name': 'Main Branch',
              'branch_code': 'BR01',
              'status': 'ACTIVE',
              'net_sales_usd': 9200,
              'net_profit_usd': 2800,
            },
        ],
        'daily_trend': [
          if (populated) ...[
            {
              'business_date': '2026-12-01',
              'net_sales_usd': 9200,
              'net_profit_usd': 2800,
            },
            {
              'business_date': '2026-12-02',
              'net_sales_usd': 0,
              'net_profit_usd': 0,
            },
          ],
        ],
        'top_products': [],
        'alerts': [],
      },
      'branches' => {'branches': []},
      'inventory' => {
        'count': populated ? 1 : 0,
        'items': [
          if (populated)
            {
              'product_name': 'iPhone 13 Pro OLED Screen',
              'sku': 'SCR-IP13P',
              'branch_code': 'BR01',
              'stock_qty': 2,
              'min_stock_alert': 3,
              'is_low_stock': true,
            },
        ],
      },
      'shifts' => {'shifts': []},
      _ => throw StateError('Unexpected endpoint'),
    };
  }
}

class _NoDiskVault extends OwnerVault {
  @override
  Future<void> saveSnapshot(
    OwnerSession session,
    Json query,
    Json data,
  ) async {}
}

void main() {
  for (final (width, language) in [
    (360.0, 'ar'),
    (800.0, 'en'),
    (1040.0, 'en'),
    (1520.0, 'ar'),
  ]) {
    testWidgets('Report tabs render at ${width.toInt()}px in $language', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = _EmptyReportsApi(populated: width >= 1520);
      final owner = OwnerState(api, _NoDiskVault())
        ..language = language
        ..session = OwnerSession(
          server: serverUri(defaultServer),
          token: 'test-token',
          owner: {'id': 1},
          organization: {'id': 1, 'name': 'X Caffe'},
        );
      addTearDown(owner.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ownerTheme(language == 'ar'),
          home: ReportShell(owner: owner),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final wide = width >= portalBreakpoint;
      final sidebar = find.byType(PortalSidebar);
      expect(sidebar, wide ? findsOneWidget : findsNothing);
      if (wide) {
        final position = tester.getRect(sidebar);
        expect(
          language == 'ar' ? position.right : position.left,
          language == 'ar' ? width : 0,
        );
        expect(
          find.descendant(
            of: sidebar,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Material &&
                  widget.color == const Color(0xFF102044) &&
                  widget.shape is RoundedRectangleBorder &&
                  (widget.shape! as RoundedRectangleBorder).side.color ==
                      const Color(0xFF204282),
            ),
          ),
          findsOneWidget,
        );
      }
      final tabs = wide
          ? find.descendant(of: sidebar, matching: find.byType(ListTile))
          : find.byType(NavigationDestination);
      for (final index in [1, 2, 3]) {
        await tester.tap(tabs.at(index));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          api.requests.last.$1,
          ['dashboard', 'dashboard', 'inventory', 'shifts'][index],
        );
        if (wide && index == 3) {
          expect(find.byType(Table), findsNWidgets(2));
        }
        if (index == 2) {
          if (!wide) {
            final search = tester.getRect(find.byType(TextFormField));
            final filter = tester.getRect(find.byType(FilterChip));
            expect(filter.top - search.bottom, greaterThanOrEqualTo(8));
          }
          if (api.populated) {
            expect(find.text('iPhone 13 Pro OLED Screen'), findsWidgets);
          }
          await tester.enterText(find.byType(TextFormField), 'SCR');
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(api.requests.last.$2, {'q': 'SCR', 'low_stock_only': 0});
        }
      }
    });
  }
}
