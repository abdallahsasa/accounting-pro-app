import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design.dart';
import '../core/owner_api.dart';
import 'report_content.dart';

const portalBreakpoint = 1040.0;

class PortalSidebar extends StatelessWidget {
  const PortalSidebar({
    super.key,
    required this.session,
    required this.sections,
    required this.icons,
    required this.selected,
    required this.onSelect,
    required this.onProfile,
    this.dashboard,
  });

  final OwnerSession session;
  final List<String> sections;
  final List<IconData> icons;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onProfile;
  final Json? dashboard;

  @override
  Widget build(BuildContext context) {
    final organization = dashboard?['organization'];
    final details = organization is Json ? organization : session.organization;
    final used = details['used_branches'];
    final limit = details['max_branches'];
    final count = dashboard?['low_stock_count'];
    return SizedBox(
      width: 312,
      child: Material(
        color: AppColors.obsidian,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: onProfile,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/threedigit-logo.png',
                              width: 46,
                              height: 46,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label(session.organization, 'name'),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                    ),
                                  ),
                                  Text(
                                    label(session.owner, 'full_name'),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.borderStrong,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        tr(
                          context,
                          'التحليلات والأفرع',
                          'Analytics and branches',
                        ),
                        style: const TextStyle(
                          color: AppColors.borderStrong,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final (index, section) in sections.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: index == selected
                              ? AppColors.portalSelection
                              : Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: index == selected
                                  ? AppColors.portalSelectionBorder
                                  : Colors.transparent,
                            ),
                          ),
                          child: ListTile(
                            dense: true,
                            selected: index == selected,
                            selectedColor: AppColors.textInverse,
                            textColor: AppColors.textInverse,
                            iconColor: AppColors.borderStrong,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Icon(
                              icons[index],
                              size: 20,
                              color: index == selected
                                  ? AppColors.portalIcon
                                  : AppColors.borderStrong,
                            ),
                            title: Text(
                              section,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            trailing: switch (index) {
                              1 when used is num && limit is num =>
                                _PortalBadge(
                                  '${quantity(used)}/${quantity(limit)}',
                                  AppColors.sidebarCapacityTint,
                                  AppColors.sidebarCapacityText,
                                ),
                              2 when count is num && count > 0 => _PortalBadge(
                                quantity(count),
                                AppColors.sidebarStockTint,
                                AppColors.sidebarStockText,
                              ),
                              _ => null,
                            },
                            onTap: () => onSelect(index),
                          ),
                        ),
                      ),
                    const Spacer(),
                    const Divider(color: AppColors.obsidianSoft),
                    if (used is num && limit is num && limit > 0) ...[
                      const SizedBox(height: 24),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.portalSidebarPanel,
                          border: Border.all(color: AppColors.obsidianSoft),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr(context, 'سعة الأفرع', 'Branch capacity'),
                                  style: const TextStyle(
                                    color: AppColors.borderStrong,
                                  ),
                                ),
                                Figure(
                                  '${quantity(used)} / ${quantity(limit)}',
                                  color: AppColors.textInverse,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: (used / limit).clamp(0, 1).toDouble(),
                            ),
                            if (details['expiry_date'] != null) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    tr(context, 'الانتهاء', 'Expiry'),
                                    style: const TextStyle(
                                      color: AppColors.borderStrong,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Figure(
                                    label(details, 'expiry_date'),
                                    color: AppColors.borderStrong,
                                    size: 11,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onProfile,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textInverse,
                        backgroundColor: AppColors.portalSidebarPanel,
                        side: const BorderSide(
                          color: AppColors.portalSelectionBorder,
                        ),
                      ),
                      icon: const Icon(Icons.account_circle_outlined, size: 18),
                      label: Text(tr(context, 'حساب المالك', 'Owner account')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortalBadge extends StatelessWidget {
  const _PortalBadge(this.text, this.background, this.foreground);
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Figure(text, color: foreground, size: 11),
  );
}

Widget portalColumns(List<Widget> children, {double minimumWidth = 340}) =>
    LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <
            minimumWidth * children.length + 20 * (children.length - 1)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: 20),
                child,
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const SizedBox(width: 20),
              Expanded(child: child),
            ],
          ],
        );
      },
    );

List<Widget> portalOverview(BuildContext context, Json report) {
  final totals = jsonObject(report['totals']);
  final trend = rows(report, 'daily_trend');
  final branches = rows(report, 'branch_comparison');
  final profit = totals['net_profit_usd'];
  final profitColor = profit is num && profit < 0
      ? AppColors.rose
      : AppColors.emerald;
  final metrics = [
    (
      tr(context, 'صافي المبيعات', 'Net sales'),
      'net_sales_usd',
      Icons.attach_money,
      AppColors.blue,
      AppColors.blueSoft,
      tr(context, 'الفواتير', 'Invoices'),
      quantity(totals['invoice_count']),
      tr(context, 'المرتجعات', 'Returns'),
      amount(totals['returns_usd'], 'USD'),
    ),
    (
      tr(context, 'صافي الربح', 'Net profit'),
      'net_profit_usd',
      Icons.show_chart,
      profitColor,
      profitColor == AppColors.rose
          ? AppColors.roseSoft
          : AppColors.emeraldSoft,
      tr(context, 'إجمالي الربح', 'Gross profit'),
      amount(totals['gross_profit_usd'], 'USD'),
      tr(context, 'الهامش', 'Margin'),
      margin(profit, totals['net_sales_usd']),
    ),
    (
      tr(context, 'المصاريف التشغيلية', 'Operating expenses'),
      'expenses_usd',
      Icons.trending_down,
      AppColors.rose,
      AppColors.roseSoft,
      tr(context, 'التكلفة', 'COGS'),
      amount(totals['cogs_usd'], 'USD'),
      tr(context, 'الخصم', 'Discounts'),
      amount(totals['discounts_usd'], 'USD'),
    ),
    (
      tr(context, 'قيمة المخزون والذمم', 'Inventory & balances'),
      'inventory_value_usd',
      Icons.inventory_2_outlined,
      AppColors.amber,
      AppColors.amberSoft,
      tr(context, 'ذمم العملاء', 'Receivables'),
      amount(totals['receivables_total_usd'], 'USD'),
      tr(context, 'الموردون', 'Payables'),
      amount(totals['payables_total_usd'], 'USD'),
    ),
  ];
  final shares = branches
      .where(
        (row) =>
            row['net_sales_usd'] is num && (row['net_sales_usd'] as num) > 0,
      )
      .toList();
  const palette = [
    AppColors.blue,
    AppColors.emerald,
    AppColors.amber,
    AppColors.rose,
  ];
  return [
    LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth >= 1000 ? 4 : 2;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final (
                  title,
                  key,
                  icon,
                  color,
                  background,
                  first,
                  firstValue,
                  second,
                  secondValue,
                )
                in metrics)
              SizedBox(
                width: (constraints.maxWidth - 16 * (count - 1)) / count - .1,
                child: Panel(
                  radius: 16,
                  padding: const EdgeInsets.all(20),
                  color: key == 'net_profit_usd'
                      ? (profitColor == AppColors.rose
                            ? AppColors.roseSoft
                            : AppColors.emeraldSoft)
                      : key == 'inventory_value_usd'
                      ? AppColors.amberSoft
                      : AppColors.surface,
                  borderColor: key == 'net_profit_usd'
                      ? (profitColor == AppColors.rose
                            ? AppColors.roseBorder
                            : AppColors.emeraldBorder)
                      : key == 'inventory_value_usd'
                      ? AppColors.amberBorder
                      : AppColors.borderHairline,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          IconBadge(
                            icon: icon,
                            size: 19,
                            color: key == 'net_profit_usd' ||
                                    key == 'inventory_value_usd'
                                ? AppColors.surface
                                : color,
                            background: key == 'net_profit_usd' ||
                                    key == 'inventory_value_usd'
                                ? color
                                : background,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Figure(
                          amount(totals[key], 'USD'),
                          color: key == 'net_profit_usd' ||
                                  key == 'expenses_usd' ||
                                  key == 'inventory_value_usd'
                              ? color
                              : AppColors.blue,
                          size: count == 4 ? 28 : 23,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const Divider(
                        height: 22,
                        color: AppColors.borderHairline,
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _MetricDetail(first, firstValue),
                          _MetricDetail(second, secondValue),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
    LayoutBuilder(
      builder: (context, constraints) {
        final trendPanel = _PortalPanel(
          title: tr(
            context,
            'اتجاه المبيعات وصافي الربح اليومي',
            'Daily sales and net profit',
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chartLegend(context),
                const SizedBox(height: 12),
                SizedBox(
                  height: 270,
                  child: trend.isEmpty
                      ? Center(
                          child: Text(
                            tr(
                              context,
                              'لا توجد أيام متزامنة.',
                              'No synced days.',
                            ),
                          ),
                        )
                      : TrendChart(trend, showAxes: true),
                ),
              ],
            ),
          ),
        );
        final branchPanel = _PortalPanel(
          title: tr(context, 'توزيع المبيعات حسب الفرع', 'Sales by branch'),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                SizedBox(
                  height: 270,
                  child: shares.isEmpty
                      ? Center(
                          child: Text(
                            tr(
                              context,
                              'لا توجد مبيعات موجبة لعرضها.',
                              'No positive sales to display.',
                            ),
                          ),
                        )
                      : PieChart(
                          PieChartData(
                            centerSpaceRadius: 77,
                            sectionsSpace: 3,
                            sections: [
                              for (final (index, row) in shares.indexed)
                                PieChartSectionData(
                                  value: (row['net_sales_usd'] as num)
                                      .toDouble(),
                                  radius: 36,
                                  showTitle: false,
                                  color: palette[index % palette.length],
                                ),
                            ],
                          ),
                        ),
                ),
                if (shares.isNotEmpty)
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      for (final (index, row) in shares.indexed)
                        Text(
                          label(row, 'name'),
                          style: TextStyle(
                            color: palette[index % palette.length],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
        return constraints.maxWidth >= 900
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: trendPanel),
                  const SizedBox(width: 20),
                  Expanded(child: branchPanel),
                ],
              )
            : portalColumns([trendPanel, branchPanel], minimumWidth: 450);
      },
    ),
    ...overview(context, report).skip(2),
  ];
}

List<Widget> portalBranches(
  BuildContext context,
  Json data,
  ValueChanged<int> select,
) {
  final panels = branches(context, data, select);
  if (panels.length < 2) return panels;
  final cards = panels.skip(1).toList();
  return [
    _PortalPanel(
      title: tr(context, 'الأفرع المرتبطة', 'Connected branches'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = constraints.maxWidth >= 960 ? 3 : 2;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, inner) => Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final card in cards)
                    SizedBox(
                      width: (inner.maxWidth - 16 * (count - 1)) / count,
                      child: card,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
    panels.first,
  ];
}

List<Widget> portalInventory(BuildContext context, Json data, Json? dashboard) {
  final stock = rows(data, 'items');
  final short = stock.where((row) => row['is_low_stock'] == true).toList();
  final top = dashboard == null ? <Json>[] : rows(dashboard, 'top_products');
  Widget stockTable(List<Json> entries, String title) => _PortalTable(
    title: title,
    columns: [
      tr(context, 'الفرع', 'Branch'),
      tr(context, 'الصنف', 'Product'),
      tr(context, 'المتوفر', 'Available'),
      tr(context, 'الحد الأدنى', 'Minimum'),
    ],
    weights: const [2, 5, 2, 2],
    records: [
      for (final row in entries)
        [
          _PortalBadge(
            label(row, 'branch_code'),
            AppColors.blueSoft,
            AppColors.blue,
          ),
          Text(
            label(row, 'product_name'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Figure(
            quantity(row['stock_qty']),
            color: row['is_low_stock'] == true ? AppColors.rose : null,
          ),
          Figure(
            quantity(row['min_stock_alert']),
            color: AppColors.textSecondary,
          ),
        ],
    ],
  );
  return [
    portalColumns([
      _PortalTable(
        title: tr(context, 'الأصناف الأكثر مبيعًا', 'Top-selling products'),
        emptyMessage: dashboard == null
            ? tr(
                context,
                'بيانات المبيعات غير متاحة.',
                'Sales data is unavailable.',
              )
            : null,
        columns: [
          tr(context, 'الصنف', 'Product'),
          tr(context, 'الكمية', 'Quantity'),
          tr(context, 'الإيرادات', 'Revenue'),
          tr(context, 'الربح', 'Profit'),
        ],
        weights: const [5, 2, 2, 2],
        records: [
          for (final item in top.take(10))
            [
              Text(
                label(item, 'product_name'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Figure(quantity(item['qty_sold'])),
              Figure(amount(item['revenue_usd'], 'USD'), color: AppColors.blue),
              Figure(
                amount(item['profit_usd'], 'USD'),
                color: AppColors.emerald,
              ),
            ],
        ],
      ),
      stockTable(
        short,
        tr(
          context,
          'تنبيهات نقص المخزون (${short.length})',
          'Low stock alerts (${short.length})',
        ),
      ),
    ]),
    if (stock.isNotEmpty)
      _PortalTable(
        title: tr(context, 'المخزون الحالي', 'Current inventory'),
        columns: [
          tr(context, 'الفرع', 'Branch'),
          tr(context, 'الصنف', 'Product'),
          'SKU',
          tr(context, 'المتوفر', 'Available'),
          tr(context, 'التكلفة', 'Cost'),
          tr(context, 'سعر البيع', 'Sell price'),
          tr(context, 'قيمة المخزون', 'Stock value'),
        ],
        weights: const [2, 4, 2, 2, 2, 2, 2],
        records: [
          for (final row in stock)
            [
              _PortalBadge(
                label(row, 'branch_code'),
                AppColors.blueSoft,
                AppColors.blue,
              ),
              Text(
                label(row, 'product_name'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Figure(label(row, 'sku')),
              Figure(
                quantity(row['stock_qty']),
                color: row['is_low_stock'] == true ? AppColors.rose : null,
              ),
              Figure(amount(row['cost_price_usd'], 'USD')),
              Figure(amount(row['sell_price_usd'], 'USD')),
              Figure(amount(row['stock_value_usd'], 'USD')),
            ],
        ],
      ),
  ];
}

List<Widget> portalShifts(BuildContext context, Json data, Json? dashboard) {
  final items = rows(data, 'shifts');
  final alerts = dashboard == null
      ? <Json>[]
      : rows(
          dashboard,
          'alerts',
        ).where((row) => row['alert_type'] != 'LOW_STOCK').toList();
  Widget cash(Json row, String type) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Figure(
        amount(row['${type}_usd'], 'USD'),
        color:
            type == 'variance' &&
                row['variance_usd'] is num &&
                (row['variance_usd'] as num) < 0
            ? AppColors.rose
            : null,
      ),
      if (row['${type}_syp'] is num)
        Figure(
          amount(row['${type}_syp'], 'SYP'),
          size: 10,
          color: AppColors.textSecondary,
        ),
    ],
  );
  return [
    portalColumns([
      _PortalTable(
        title: tr(
          context,
          'الورديات وفروقات الصندوق',
          'Shifts and cash variances',
        ),
        columns: [
          tr(context, 'الفرع', 'Branch'),
          tr(context, 'التاريخ', 'Date'),
          tr(context, 'الكاشير', 'Cashier'),
          tr(context, 'المتوقع', 'Expected'),
          tr(context, 'الفعلي', 'Actual'),
          tr(context, 'الفرق', 'Variance'),
        ],
        records: [
          for (final row in items)
            [
              Text(shiftBranch(row)),
              Figure(label(row, 'business_date'), size: 11),
              Text(label(row, 'cashier_name')),
              cash(row, 'expected'),
              cash(row, 'counted'),
              cash(row, 'variance'),
            ],
        ],
      ),
      _PortalTable(
        title: tr(context, 'تنبيهات الرقابة والتدقيق', 'Audit alerts'),
        emptyMessage: dashboard == null
            ? tr(
                context,
                'بيانات التنبيهات غير متاحة.',
                'Alert data is unavailable.',
              )
            : tr(
                context,
                'لا توجد تنبيهات خلال هذه الفترة.',
                'No alerts in this period.',
              ),
        columns: [
          tr(context, 'الفرع', 'Branch'),
          tr(context, 'التاريخ', 'Date'),
          tr(context, 'التفاصيل', 'Details'),
        ],
        weights: const [2, 2, 5],
        records: [
          for (final row in alerts)
            [
              Text(label(row, 'branch_name')),
              Figure(label(row, 'business_date'), size: 11),
              Text('${label(row, 'title')}\n${label(row, 'message')}'),
            ],
        ],
      ),
    ], minimumWidth: 490),
  ];
}

class _MetricDetail extends StatelessWidget {
  const _MetricDetail(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 5,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        label,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
      Figure(value, size: 12, color: AppColors.textSecondary),
    ],
  );
}

class _PortalPanel extends StatelessWidget {
  const _PortalPanel({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Panel(
    radius: 16,
    padding: EdgeInsets.zero,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const Divider(height: 1, color: AppColors.borderHairline),
          child,
        ],
      ),
    ),
  );
}

class _PortalTable extends StatelessWidget {
  const _PortalTable({
    required this.title,
    required this.columns,
    required this.records,
    this.weights,
    this.emptyMessage,
  });
  final String title;
  final List<String> columns;
  final List<List<Widget>> records;
  final List<double>? weights;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) => _PortalPanel(
    title: title,
    child: Column(
      children: [
        Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: const TableBorder(
            horizontalInside: BorderSide(color: AppColors.borderHairline),
          ),
          columnWidths: {
            if (weights case final values?)
              for (final (index, weight) in values.indexed)
                index: FlexColumnWidth(weight),
          },
          children: [
            TableRow(
              decoration: const BoxDecoration(color: AppColors.canvas),
              children: [
                for (final column in columns)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    child: Text(
                      column,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            for (final row in records)
              TableRow(
                children: [
                  for (final cell in row)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: cell,
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (records.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              emptyMessage ??
                  tr(context, 'لا توجد بيانات مطابقة.', 'No matching data.'),
            ),
          ),
      ],
    ),
  );
}
