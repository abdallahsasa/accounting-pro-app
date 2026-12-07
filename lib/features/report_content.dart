import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../core/design.dart';
import '../core/owner_api.dart';

List<Json> rows(Json data, String key) => jsonRows(data[key] ?? const []);
String label(Json data, String key) => data[key]?.toString() ?? '—';

String margin(Object? profit, Object? sales) =>
    profit is num && sales is num && sales != 0
    ? '${(profit / sales * 100).toStringAsFixed(2)}%'
    : '—';

String relativeSync(BuildContext context, Object? value) {
  final date = DateTime.tryParse('$value');
  if (date == null) return '—';
  final elapsed = DateTime.now().difference(date);
  if (elapsed.isNegative || elapsed.inDays >= 7) {
    return DateFormat.yMd(Localizations.localeOf(context).languageCode)
        .format(date.toLocal());
  }
  if (elapsed.inDays > 0) {
    return tr(context, 'منذ ${elapsed.inDays} يوم', '${elapsed.inDays}d ago');
  }
  if (elapsed.inHours > 0) {
    return tr(
      context,
      'منذ ${elapsed.inHours} ساعة',
      '${elapsed.inHours}h ago',
    );
  }
  return tr(
    context,
    'منذ ${elapsed.inMinutes} دقيقة',
    '${elapsed.inMinutes}m ago',
  );
}

Widget heading(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
  ),
);

Widget detail(String title, String value, {Color? color}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 3),
  child: Wrap(
    spacing: 8,
    children: [
      Text(title, style: const TextStyle(color: AppColors.textSecondary)),
      Figure(value, color: color),
    ],
  ),
);

Widget reportEmpty(BuildContext context) => Panel(
  child: Text(tr(context, 'لا توجد بيانات مطابقة.', 'No matching data.')),
);

List<Widget> overview(BuildContext context, Json data) {
  final totals = jsonObject(data['totals']);
  final trend = rows(data, 'daily_trend');
  final products = rows(data, 'top_products').take(10).toList();
  final alerts = rows(data, 'alerts');
  final sales = totals['net_sales_usd'];
  final netProfit = totals['net_profit_usd'];
  final grossProfit = totals['gross_profit_usd'];
  final largest = products.fold<num>(0, (max, row) {
    final qty = row['qty_sold'];
    return qty is num && qty > max ? qty : max;
  });
  final metrics = [
    (
      tr(context, 'صافي المبيعات', 'Net sales'),
      'net_sales_usd',
      tr(context, 'الفواتير', 'Invoices'),
      quantity(totals['invoice_count']),
      AppColors.blue,
    ),
    (
      tr(context, 'صافي الربح', 'Net profit'),
      'net_profit_usd',
      tr(context, 'الهامش', 'Margin'),
      margin(netProfit, sales),
      netProfit is num && netProfit < 0 ? AppColors.rose : AppColors.emerald,
    ),
    (
      tr(context, 'مجمل الربح', 'Gross profit'),
      'gross_profit_usd',
      tr(context, 'الهامش', 'Margin'),
      margin(grossProfit, sales),
      AppColors.emerald,
    ),
    (
      tr(context, 'المصروفات', 'Expenses'),
      'expenses_usd',
      '',
      '',
      AppColors.amber,
    ),
    (
      tr(context, 'المخزون والذمم', 'Inventory & AR'),
      'inventory_value_usd',
      tr(context, 'ذمم العملاء', 'Receivables'),
      amount(totals['receivables_total_usd'], 'USD'),
      AppColors.blue,
    ),
    (
      tr(context, 'التدفق النقدي', 'Cash flow'),
      'cash_in_usd',
      tr(context, 'خارج', 'Out'),
      amount(totals['cash_out_usd'], 'USD'),
      AppColors.blue,
    ),
  ];
  return [
    LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth >= 720 ? 3 : 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (title, key, caption, secondary, color) in metrics)
              SizedBox(
                width: (constraints.maxWidth - (count - 1) * 10) / count - 0.1,
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (key == 'cash_in_usd') Text(tr(context, 'داخل', 'In')),
                      Figure(
                        amount(totals[key], 'USD'),
                        color: color,
                        size: 17,
                      ),
                      if (caption.isNotEmpty) detail(caption, secondary),
                      if (key == 'cash_in_usd')
                        detail(
                          tr(context, 'ذمم الموردين', 'Payables'),
                          amount(totals['payables_total_usd'], 'USD'),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
    Panel(
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(tr(context, 'الاتجاه اليومي', 'Daily trend')),
          chartLegend(context),
          if (trend.isEmpty)
            Text(tr(context, 'لا توجد أيام متزامنة.', 'No synced days.'))
          else
            SizedBox(height: 200, child: TrendChart(trend)),
        ],
      ),
    ),
    Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(tr(context, 'أفضل المنتجات', 'Top products')),
          if (products.isEmpty)
            Text(tr(context, 'لا توجد بيانات.', 'No data.')),
          for (final product in products) ...[
            Text(
              label(product, 'product_name'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (largest > 0 && product['qty_sold'] is num)
              LinearProgressIndicator(
                value: ((product['qty_sold'] as num) / largest)
                    .clamp(0, 1)
                    .toDouble(),
              ),
            detail(
              tr(context, 'الكمية المباعة', 'Units sold'),
              quantity(product['qty_sold']),
            ),
            detail(
              tr(context, 'الإيراد', 'Revenue'),
              amount(product['revenue_usd'], 'USD'),
            ),
            detail(
              tr(context, 'الربح', 'Profit'),
              amount(product['profit_usd'], 'USD'),
            ),
            const Divider(),
          ],
        ],
      ),
    ),
    Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(tr(context, 'التنبيهات الأخيرة', 'Recent alerts')),
          if (alerts.isEmpty)
            Text(tr(context, 'لا توجد تنبيهات.', 'No alerts.')),
          for (final alert in alerts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.info_outline,
                color: switch (alert['severity']) {
                  'CRITICAL' => AppColors.rose,
                  'WARNING' => AppColors.amber,
                  _ => AppColors.blue,
                },
              ),
              title: Text(label(alert, 'title')),
              subtitle: Text(
                '${label(alert, 'message')}\n${label(alert, 'branch_name')}',
              ),
              trailing: Figure(label(alert, 'business_date'), size: 11),
            ),
        ],
      ),
    ),
  ];
}

Widget chartLegend(BuildContext context) => Wrap(
  spacing: 12,
  children: [
    Text(
      tr(context, 'صافي المبيعات', 'Net sales'),
      style: const TextStyle(color: AppColors.blue),
    ),
    Text(
      tr(context, 'صافي الربح', 'Net profit'),
      style: const TextStyle(color: AppColors.emerald),
    ),
  ],
);

class TrendChart extends StatelessWidget {
  const TrendChart(this.trend, {super.key, this.showAxes = false});
  final List<Json> trend;
  final bool showAxes;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: LineChart(
      LineChartData(
        minX: 0,
        maxX: trend.length == 1 ? 1 : (trend.length - 1).toDouble(),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: showAxes, drawVerticalLine: false),
        titlesData: FlTitlesData(
          show: showAxes,
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: showAxes,
              reservedSize: 64,
              getTitlesWidget: (value, _) =>
                  Figure(amount(value, 'USD'), size: 10),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: showAxes,
              reservedSize: 24,
              interval: (trend.length / 5)
                  .ceil()
                  .clamp(1, double.infinity)
                  .toDouble(),
              getTitlesWidget: (value, _) {
                final index = value.toInt();
                if (index != value || index < 0 || index >= trend.length) {
                  return const SizedBox.shrink();
                }
                final date = DateTime.tryParse(
                  label(trend[index], 'business_date'),
                );
                return Figure(
                  date == null ? '—' : DateFormat('MM-dd', 'en').format(date),
                  size: 10,
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${label(trend[spot.x.toInt()], 'business_date')}\n${amount(spot.y, 'USD')}',
                  const TextStyle(color: AppColors.textInverse),
                ),
            ],
          ),
        ),
        lineBarsData: [
          for (final (field, color) in [
            ('net_sales_usd', AppColors.blue),
            ('net_profit_usd', AppColors.emerald),
          ])
            LineChartBarData(
              spots: [
                for (final (index, row) in trend.indexed)
                  if (row[field] is num)
                    FlSpot(index.toDouble(), (row[field] as num).toDouble()),
              ],
              color: color,
              barWidth: showAxes ? 2 : 3,
              isCurved: showAxes,
              preventCurveOverShooting: true,
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: .10),
              ),
            ),
        ],
      ),
    ),
  );
}

List<Widget> branches(
  BuildContext context,
  Json data,
  ValueChanged<int> select,
) {
  final items = rows(data, 'branch_comparison');
  if (items.isEmpty) return [reportEmpty(context)];
  return [
    Panel(
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(tr(context, 'مقارنة الأفرع', 'Branch comparison')),
          chartLegend(context),
          SizedBox(
            height: 180,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: BarChart(
                BarChartData(
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    topTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, _) =>
                            value.toInt() >= 0 && value.toInt() < items.length
                            ? Figure(
                                label(items[value.toInt()], 'branch_code'),
                                size: 9,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (final (index, row) in items.indexed)
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          for (final (key, color) in [
                            ('net_sales_usd', AppColors.blue),
                            ('net_profit_usd', AppColors.emerald),
                          ])
                            if (row[key] is num)
                              BarChartRodData(
                                toY: (row[key] as num).toDouble(),
                                color: color,
                                width: 10,
                              ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    for (final row in items)
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: row['id'] is int ? () => select(row['id'] as int) : null,
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(label(row, 'name')),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _branchPill(
                    Figure(
                      label(row, 'branch_code'),
                      color: AppColors.blue,
                      size: 12,
                    ),
                    AppColors.blueSoft,
                  ),
                  if (row['is_main'] == true)
                    _branchPill(
                      Text(
                        tr(context, 'فرع رئيسي', 'HQ'),
                        style: const TextStyle(
                          color: AppColors.amber,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      AppColors.amberSoft,
                    ),
                  _branchStatus(context, row['status']),
                ],
              ),
              const SizedBox(height: 10),
              detail(
                tr(context, 'صافي المبيعات', 'Net sales'),
                amount(row['net_sales_usd'], 'USD'),
              ),
              detail(
                tr(context, 'صافي الربح', 'Net profit'),
                amount(row['net_profit_usd'], 'USD'),
              ),
              detail(
                tr(context, 'الهامش', 'Margin'),
                margin(row['net_profit_usd'], row['net_sales_usd']),
              ),
              detail(
                tr(context, 'الفواتير', 'Invoices'),
                quantity(row['invoice_count']),
              ),
              detail(
                tr(context, 'النواقص', 'Low stock'),
                quantity(row['low_stock_count']),
                color: AppColors.amber,
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  border: Border.all(color: AppColors.borderHairline),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${tr(context, 'آخر مزامنة', 'Last sync')} · ${relativeSync(context, row['last_synced_at'])}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
  ];
}

Widget _branchPill(Widget child, Color background) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(
    color: background,
    borderRadius: BorderRadius.circular(8),
  ),
  child: child,
);

Widget _branchStatus(BuildContext context, Object? status) {
  final (title, foreground, background) = switch (status) {
    'ACTIVE' => (
      tr(context, 'نشط', 'Active'),
      AppColors.emerald,
      AppColors.emeraldSoft,
    ),
    'PENDING_PAIR' => (
      tr(context, 'بانتظار الاقتران', 'Pending pairing'),
      AppColors.amber,
      AppColors.amberSoft,
    ),
    'REVOKED' => (
      tr(context, 'ملغى', 'Revoked'),
      AppColors.rose,
      AppColors.roseSoft,
    ),
    _ => ('—', AppColors.textSecondary, AppColors.subtle),
  };
  return _branchPill(
    Wrap(
      spacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.circle, size: 6, color: foreground),
        Text(
          title,
          style: TextStyle(
            color: foreground,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
    background,
  );
}

List<Widget> inventory(BuildContext context, Json data) {
  final items = rows(data, 'items');
  final complete =
      data['count'] == items.length &&
      items.every((row) => row['stock_value_usd'] is num);
  final value = complete
      ? items.fold<num>(0, (sum, row) => sum + (row['stock_value_usd'] as num))
      : null;
  return [
    Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          detail(
            tr(context, 'الأصناف المطابقة', 'Matching items'),
            quantity(data['count']),
          ),
          detail(
            tr(context, 'القيمة بالتكلفة', 'Cost value'),
            amount(value, 'USD'),
          ),
        ],
      ),
    ),
    if (items.isEmpty) reportEmpty(context),
    for (final row in items)
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading(label(row, 'product_name')),
            Text(
              '${label(row, 'branch_name')} · ${label(row, 'category_name')}',
            ),
            detail('SKU', label(row, 'sku')),
            detail(tr(context, 'الباركود', 'Barcode'), label(row, 'barcode')),
            detail(
              tr(context, 'الكمية / حد التنبيه', 'Qty / alert minimum'),
              '${quantity(row['stock_qty'])} / ${quantity(row['min_stock_alert'])}',
              color: row['is_low_stock'] == true ? AppColors.rose : null,
            ),
            detail(
              tr(context, 'التكلفة / سعر البيع', 'Cost / price'),
              '${amount(row['cost_price_usd'], 'USD')} / ${amount(row['sell_price_usd'], 'USD')}',
            ),
            detail(
              tr(context, 'قيمة المخزون', 'Stock value'),
              amount(row['stock_value_usd'], 'USD'),
            ),
          ],
        ),
      ),
  ];
}

String shiftBranch(Json row) {
  final branch = row['branch'];
  return branch is Json ? label(branch, 'name') : branch?.toString() ?? '—';
}

List<Widget> shifts(BuildContext context, Json data) {
  final items = rows(data, 'shifts');
  if (items.isEmpty) return [reportEmpty(context)];
  return [
    for (final row in items)
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading(label(row, 'cashier_name')),
            Text(shiftBranch(row)),
            Figure(label(row, 'business_date')),
            for (final unit in ['USD', 'SYP']) ...[
              const Divider(),
              Figure(unit),
              detail(
                tr(context, 'المتوقع', 'Expected'),
                amount(row['expected_${unit.toLowerCase()}'], unit),
              ),
              detail(
                tr(context, 'المعدود', 'Counted'),
                amount(row['counted_${unit.toLowerCase()}'], unit),
              ),
              Variance(row['variance_${unit.toLowerCase()}'], unit),
            ],
          ],
        ),
      ),
  ];
}

class Variance extends StatelessWidget {
  const Variance(this.value, this.unit, {super.key});
  final Object? value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final (label, color, surface) = switch (value) {
      num n when n < 0 => (
        tr(context, 'عجز', 'Shortage'),
        AppColors.rose,
        AppColors.roseSoft,
      ),
      num n when n > 0 => (
        tr(context, 'زيادة', 'Overage'),
        AppColors.amber,
        AppColors.amberSoft,
      ),
      0 => (
        tr(context, 'متطابق', 'Balanced'),
        AppColors.emerald,
        AppColors.emeraldSoft,
      ),
      _ => (
        tr(context, 'غير متاح', 'Unavailable'),
        AppColors.textMuted,
        AppColors.subtle,
      ),
    };
    return Chip(
      backgroundColor: surface,
      label: Wrap(
        spacing: 8,
        children: [
          Text(label, style: TextStyle(color: color)),
          Figure(amount(value, unit), color: color),
        ],
      ),
    );
  }
}
