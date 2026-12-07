import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../core/design.dart';
import '../core/owner_api.dart';

List<Json> rows(Json data, String key) => jsonRows(data[key] ?? const []);
String label(Json data, String key) => data[key]?.toString() ?? '—';

String margin(Object? profit, Object? sales) =>
    profit is num && sales is num && sales != 0
    ? '${(profit / sales * 100).toStringAsFixed(1)}%'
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

Widget heading(String text, {IconData? icon, Color? iconColor, Color? iconBg}) {
  if (icon == null) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15.5,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        IconBadge(
          icon: icon,
          color: iconColor ?? AppColors.blue,
          background: iconBg ?? AppColors.blueSoft,
          size: 16,
          padding: 7,
          radius: 8,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget detail(String title, String value, {Color? color}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 2),
  child: Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      Figure(value, color: color ?? AppColors.textSecondary, size: 12),
    ],
  ),
);

Widget reportEmpty(BuildContext context) => Panel(
  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
  child: Column(
    children: [
      const IconBadge(
        icon: Icons.inbox_outlined,
        color: AppColors.textMuted,
        background: AppColors.subtle,
        size: 24,
        padding: 12,
        radius: 14,
      ),
      const SizedBox(height: 10),
      Text(
        tr(context, 'لا توجد بيانات مطابقة.', 'No matching data.'),
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  ),
);

Widget _miniStat(String caption, String value, {Color? valueColor}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(
      caption,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 10.5,
        color: AppColors.textMuted,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: 2),
    Figure(
      value,
      size: 12.5,
      color: valueColor ?? AppColors.textPrimary,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  ],
);

List<Widget> overview(BuildContext context, Json data) {
  final totals = jsonObject(data['totals']);
  final trend = rows(data, 'daily_trend');
  final products = rows(data, 'top_products').take(10).toList();
  final alerts = rows(data, 'alerts');
  final sales = totals['net_sales_usd'];
  final netProfit = totals['net_profit_usd'];
  final grossProfit = totals['gross_profit_usd'];
  final profitNegative = netProfit is num && netProfit < 0;
  final largest = products.fold<num>(0, (max, row) {
    final qty = row['qty_sold'];
    return qty is num && qty > max ? qty : max;
  });

  final cards = [
    _KpiCardData(
      title: tr(context, 'صافي المبيعات', 'Net sales'),
      value: amount(sales, 'USD'),
      valueColor: AppColors.blue,
      icon: Icons.payments_outlined,
      iconColor: AppColors.blue,
      iconBg: AppColors.blueSoft,
      cardColor: AppColors.surface,
      borderColor: AppColors.borderHairline,
      badgeLabel: tr(context, 'الفواتير', 'Invoices'),
      badgeValue: quantity(totals['invoice_count']),
      badgeBg: AppColors.blueSoft,
      badgeColor: AppColors.blue,
    ),
    _KpiCardData(
      title: tr(context, 'صافي الربح', 'Net profit'),
      value: amount(netProfit, 'USD'),
      valueColor: profitNegative ? AppColors.rose : AppColors.emerald,
      icon: profitNegative
          ? Icons.trending_down_rounded
          : Icons.trending_up_rounded,
      iconColor: AppColors.surface,
      iconBg: profitNegative ? AppColors.rose : AppColors.emerald,
      cardColor: profitNegative ? AppColors.roseSoft : AppColors.emeraldSoft,
      borderColor:
          profitNegative ? AppColors.roseBorder : AppColors.emeraldBorder,
      badgeLabel: tr(context, 'الهامش', 'Margin'),
      badgeValue: margin(netProfit, sales),
      badgeBg: AppColors.surface,
      badgeColor: profitNegative ? AppColors.rose : AppColors.emerald,
    ),
    _KpiCardData(
      title: tr(context, 'مجمل الربح', 'Gross profit'),
      value: amount(grossProfit, 'USD'),
      valueColor: AppColors.emerald,
      icon: Icons.show_chart_rounded,
      iconColor: AppColors.emerald,
      iconBg: AppColors.emeraldSoft,
      cardColor: AppColors.surface,
      borderColor: AppColors.borderHairline,
      badgeLabel: tr(context, 'الهامش', 'Margin'),
      badgeValue: margin(grossProfit, sales),
      badgeBg: AppColors.emeraldSoft,
      badgeColor: AppColors.emerald,
    ),
    _KpiCardData(
      title: tr(context, 'المصروفات', 'Expenses'),
      value: amount(totals['expenses_usd'], 'USD'),
      valueColor: AppColors.rose,
      icon: Icons.receipt_long_outlined,
      iconColor: AppColors.rose,
      iconBg: AppColors.roseSoft,
      cardColor: AppColors.surface,
      borderColor: AppColors.borderHairline,
      badgeLabel: tr(context, 'التكلفة', 'COGS'),
      badgeValue: amount(totals['cogs_usd'], 'USD'),
      badgeBg: AppColors.subtle,
      badgeColor: AppColors.textSecondary,
    ),
    _KpiCardData(
      title: tr(context, 'المخزون والذمم', 'Inventory & AR'),
      value: amount(totals['inventory_value_usd'], 'USD'),
      valueColor: AppColors.amber,
      icon: Icons.inventory_2_outlined,
      iconColor: AppColors.surface,
      iconBg: AppColors.amber,
      cardColor: AppColors.amberSoft,
      borderColor: AppColors.amberBorder,
      badgeLabel: tr(context, 'ذمم العملاء', 'Receivables'),
      badgeValue: amount(totals['receivables_total_usd'], 'USD'),
      badgeBg: AppColors.surface,
      badgeColor: AppColors.blue,
    ),
    _KpiCardData(
      title: tr(context, 'التدفق النقدي', 'Cash flow'),
      value: amount(totals['cash_in_usd'], 'USD'),
      valueColor: AppColors.emerald,
      icon: Icons.account_balance_wallet_outlined,
      iconColor: AppColors.blue,
      iconBg: AppColors.blueSoft,
      cardColor: AppColors.surface,
      borderColor: AppColors.borderHairline,
      prefixTag: tr(context, 'داخل', 'In'),
      badgeLabel: tr(context, 'خارج', 'Out'),
      badgeValue: amount(totals['cash_out_usd'], 'USD'),
      badgeBg: AppColors.roseSoft,
      badgeColor: AppColors.rose,
      extraLabel: tr(context, 'ذمم الموردين', 'Payables'),
      extraValue: amount(totals['payables_total_usd'], 'USD'),
    ),
  ];

  return [
    LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth >= 720 ? 3 : 2;
        final width = (constraints.maxWidth - (count - 1) * 10) / count - 0.1;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final card in cards)
              SizedBox(
                width: width,
                child: Panel(
                  radius: 14,
                  padding: const EdgeInsets.all(13),
                  color: card.cardColor,
                  borderColor: card.borderColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              card.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconBadge(
                            icon: card.icon,
                            color: card.iconColor,
                            background: card.iconBg,
                            size: 16,
                            padding: 7,
                            radius: 9,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (card.prefixTag != null)
                        Text(
                          card.prefixTag!,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Figure(
                          card.value,
                          color: card.valueColor,
                          size: 19,
                          weight: FontWeight.w800,
                        ),
                      ),
                      if (card.badgeLabel.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        StatusPill(
                          background: card.badgeBg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Wrap(
                            spacing: 5,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                card.badgeLabel,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Figure(
                                card.badgeValue,
                                size: 11,
                                color: card.badgeColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (card.extraLabel != null && card.extraValue != null) ...[
                        const SizedBox(height: 6),
                        detail(card.extraLabel!, card.extraValue!),
                      ],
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            tr(context, 'الاتجاه اليومي', 'Daily trend'),
            icon: Icons.stacked_line_chart_rounded,
            iconColor: AppColors.blue,
            iconBg: AppColors.blueSoft,
          ),
          chartLegend(context),
          const SizedBox(height: 14),
          if (trend.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  tr(context, 'لا توجد أيام متزامنة.', 'No synced days.'),
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else
            SizedBox(height: 210, child: TrendChart(trend)),
        ],
      ),
    ),
    Panel(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            tr(context, 'أفضل المنتجات', 'Top products'),
            icon: Icons.workspace_premium_outlined,
            iconColor: AppColors.amber,
            iconBg: AppColors.amberSoft,
          ),
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                tr(context, 'لا توجد بيانات.', 'No data.'),
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
          for (final (index, product) in products.indexed) ...[
            if (index > 0) const Divider(height: 20),
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index < 3 ? AppColors.blueSoft : AppColors.subtle,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Figure(
                    '${index + 1}',
                    size: 11,
                    color: index < 3 ? AppColors.blue : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label(product, 'product_name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
            if (largest > 0 && product['qty_sold'] is num) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  backgroundColor: AppColors.subtle,
                  valueColor: const AlwaysStoppedAnimation(AppColors.blue),
                  value: ((product['qty_sold'] as num) / largest)
                      .clamp(0, 1)
                      .toDouble(),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _miniStat(
                    tr(context, 'الكمية المباعة', 'Units sold'),
                    quantity(product['qty_sold']),
                  ),
                ),
                Expanded(
                  child: _miniStat(
                    tr(context, 'الإيراد', 'Revenue'),
                    amount(product['revenue_usd'], 'USD'),
                    valueColor: AppColors.blue,
                  ),
                ),
                Expanded(
                  child: _miniStat(
                    tr(context, 'الربح', 'Profit'),
                    amount(product['profit_usd'], 'USD'),
                    valueColor: AppColors.emerald,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
    Panel(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            tr(context, 'التنبيهات الأخيرة', 'Recent alerts'),
            icon: Icons.notifications_active_outlined,
            iconColor: AppColors.rose,
            iconBg: AppColors.roseSoft,
          ),
          if (alerts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.emerald,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tr(context, 'لا توجد تنبيهات حالياً.', 'No active alerts.'),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          for (final (index, alert) in alerts.indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            _AlertTile(alert: alert),
          ],
        ],
      ),
    ),
  ];
}

class _KpiCardData {
  const _KpiCardData({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.cardColor,
    required this.borderColor,
    required this.badgeLabel,
    required this.badgeValue,
    required this.badgeBg,
    required this.badgeColor,
    this.prefixTag,
    this.extraLabel,
    this.extraValue,
  });

  final String title;
  final String value;
  final Color valueColor;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color cardColor;
  final Color borderColor;
  final String badgeLabel;
  final String badgeValue;
  final Color badgeBg;
  final Color badgeColor;
  final String? prefixTag;
  final String? extraLabel;
  final String? extraValue;
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert});
  final Json alert;

  @override
  Widget build(BuildContext context) {
    final (icon, fg, bg, border) = switch (alert['severity']) {
      'CRITICAL' => (
        Icons.error_outline_rounded,
        AppColors.rose,
        AppColors.roseSoft,
        AppColors.roseBorder,
      ),
      'WARNING' => (
        Icons.warning_amber_rounded,
        AppColors.amber,
        AppColors.amberSoft,
        AppColors.amberBorder,
      ),
      _ => (
        Icons.info_outline_rounded,
        AppColors.blue,
        AppColors.blueSoft,
        AppColors.blueBorder,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: icon,
            color: fg,
            background: AppColors.surface,
            size: 17,
            padding: 7,
            radius: 9,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label(alert, 'title'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Figure(
                      label(alert, 'business_date'),
                      size: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  label(alert, 'message'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                StatusPill(
                  background: AppColors.surface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  child: Text(
                    label(alert, 'branch_name'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget chartLegend(BuildContext context) => Wrap(
  spacing: 10,
  runSpacing: 6,
  children: [
    StatusPill(
      background: AppColors.blueSoft,
      borderColor: AppColors.blueBorder,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.circle, size: 8, color: AppColors.blue),
          const SizedBox(width: 6),
          Text(
            tr(context, 'صافي المبيعات', 'Net sales'),
            style: const TextStyle(
              color: AppColors.blue,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
    StatusPill(
      background: AppColors.emeraldSoft,
      borderColor: AppColors.emeraldBorder,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.circle, size: 8, color: AppColors.emerald),
          const SizedBox(width: 6),
          Text(
            tr(context, 'صافي الربح', 'Net profit'),
            style: const TextStyle(
              color: AppColors.emerald,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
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
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.borderHairline,
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: showAxes,
              reservedSize: 64,
              getTitlesWidget: (value, _) => Figure(
                amount(value, 'USD'),
                size: 10,
                color: AppColors.textMuted,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: (trend.length / (showAxes ? 5 : 4))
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
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Figure(
                    date == null ? '—' : DateFormat('MM-dd', 'en').format(date),
                    size: 10,
                    color: AppColors.textMuted,
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.obsidian,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${label(trend[spot.x.toInt()], 'business_date')}\n${amount(spot.y, 'USD')}',
                  const TextStyle(
                    color: AppColors.textInverse,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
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
              barWidth: 2.6,
              isCurved: true,
              preventCurveOverShooting: true,
              dotData: FlDotData(show: trend.length <= 10),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: .18),
                    color.withValues(alpha: .01),
                  ],
                ),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            tr(context, 'مقارنة الأفرع', 'Branch comparison'),
            icon: Icons.bar_chart_rounded,
            iconColor: AppColors.blue,
            iconBg: AppColors.blueSoft,
          ),
          chartLegend(context),
          const SizedBox(height: 14),
          SizedBox(
            height: 190,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: BarChart(
                BarChartData(
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AppColors.borderHairline,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    topTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (value, _) =>
                            value.toInt() >= 0 && value.toInt() < items.length
                            ? Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Figure(
                                  label(items[value.toInt()], 'branch_code'),
                                  size: 10,
                                  color: AppColors.textMuted,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (final (index, row) in items.indexed)
                      BarChartGroupData(
                        x: index,
                        barsSpace: 4,
                        barRods: [
                          for (final (key, color) in [
                            ('net_sales_usd', AppColors.blue),
                            ('net_profit_usd', AppColors.emerald),
                          ])
                            if (row[key] is num)
                              BarChartRodData(
                                toY: (row[key] as num).toDouble(),
                                color: color,
                                width: 14,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(5),
                                ),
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
        borderRadius: BorderRadius.circular(14),
        onTap: row['id'] is int ? () => select(row['id'] as int) : null,
        child: Panel(
          radius: 14,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconBadge(
                    icon: Icons.storefront_rounded,
                    color: AppColors.blue,
                    background: AppColors.blueSoft,
                    size: 18,
                    padding: 8,
                    radius: 10,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label(row, 'name'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _branchPill(
                              Figure(
                                label(row, 'branch_code'),
                                color: AppColors.blue,
                                size: 11,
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
                                    fontSize: 11,
                                  ),
                                ),
                                AppColors.amberSoft,
                              ),
                            _branchStatus(context, row['status']),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (row['id'] is int)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  border: Border.all(color: AppColors.borderHairline),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _miniStat(
                            tr(context, 'صافي المبيعات', 'Net sales'),
                            amount(row['net_sales_usd'], 'USD'),
                            valueColor: AppColors.blue,
                          ),
                        ),
                        Expanded(
                          child: _miniStat(
                            tr(context, 'صافي الربح', 'Net profit'),
                            amount(row['net_profit_usd'], 'USD'),
                            valueColor: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _miniStat(
                            tr(context, 'الهامش', 'Margin'),
                            margin(row['net_profit_usd'], row['net_sales_usd']),
                          ),
                        ),
                        Expanded(
                          child: _miniStat(
                            tr(context, 'الفواتير', 'Invoices'),
                            quantity(row['invoice_count']),
                          ),
                        ),
                        Expanded(
                          child: _miniStat(
                            tr(context, 'النواقص', 'Low stock'),
                            quantity(row['low_stock_count']),
                            valueColor: (row['low_stock_count'] is num &&
                                    (row['low_stock_count'] as num) > 0)
                                ? AppColors.rose
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.sync_rounded,
                    size: 14,
                    color: AppColors.emerald,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${tr(context, 'آخر مزامنة', 'Last sync')} · ${relativeSync(context, row['last_synced_at'])}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
  ];
}

Widget _branchPill(Widget child, Color background) => StatusPill(
  background: background,
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            fontSize: 11,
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
    Row(
      children: [
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                const IconBadge(
                  icon: Icons.inventory_2_outlined,
                  color: AppColors.blue,
                  background: AppColors.blueSoft,
                  size: 18,
                  padding: 8,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _miniStat(
                    tr(context, 'الأصناف المطابقة', 'Matching items'),
                    quantity(data['count']),
                    valueColor: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(13),
            color: AppColors.emeraldSoft,
            borderColor: AppColors.emeraldBorder,
            child: Row(
              children: [
                const IconBadge(
                  icon: Icons.attach_money_rounded,
                  color: AppColors.surface,
                  background: AppColors.emerald,
                  size: 18,
                  padding: 8,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _miniStat(
                    tr(context, 'القيمة بالتكلفة', 'Cost value'),
                    amount(value, 'USD'),
                    valueColor: AppColors.emerald,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
    if (items.isEmpty) reportEmpty(context),
    for (final row in items)
      Panel(
        radius: 14,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label(row, 'product_name'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StatusPill(
                            background: AppColors.blueSoft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            child: Text(
                              label(row, 'branch_name'),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blue,
                              ),
                            ),
                          ),
                          StatusPill(
                            background: AppColors.subtle,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            child: Text(
                              label(row, 'category_name'),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                StatusPill(
                  background: row['is_low_stock'] == true
                      ? AppColors.roseSoft
                      : AppColors.subtle,
                  borderColor: row['is_low_stock'] == true
                      ? AppColors.roseBorder
                      : AppColors.borderHairline,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  radius: 10,
                  child: Column(
                    children: [
                      Figure(
                        quantity(row['stock_qty']),
                        size: 14,
                        color: row['is_low_stock'] == true
                            ? AppColors.rose
                            : AppColors.textPrimary,
                      ),
                      Figure(
                        '/${quantity(row['min_stock_alert'])}',
                        size: 10,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (label(row, 'sku') != '—' || label(row, 'barcode') != '—') ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  if (label(row, 'sku') != '—')
                    detail('SKU', label(row, 'sku')),
                  if (label(row, 'barcode') != '—')
                    detail(
                      tr(context, 'الباركود', 'Barcode'),
                      label(row, 'barcode'),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                border: Border.all(color: AppColors.borderHairline),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _miniStat(
                      tr(context, 'التكلفة', 'Cost'),
                      amount(row['cost_price_usd'], 'USD'),
                      valueColor: AppColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      tr(context, 'سعر البيع', 'Sell price'),
                      amount(row['sell_price_usd'], 'USD'),
                      valueColor: AppColors.blue,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      tr(context, 'قيمة المخزون', 'Stock value'),
                      amount(row['stock_value_usd'], 'USD'),
                      valueColor: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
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
        radius: 14,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBadge(
                  icon: Icons.person_outline_rounded,
                  color: AppColors.blue,
                  background: AppColors.blueSoft,
                  size: 18,
                  padding: 8,
                  radius: 10,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label(row, 'cashier_name'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        shiftBranch(row),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  background: AppColors.subtle,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Figure(
                    label(row, 'business_date'),
                    size: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final (idx, unit) in ['USD', 'SYP'].indexed) ...[
              if (idx > 0) const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: unit == 'USD'
                      ? AppColors.emeraldSoft.withValues(alpha: 0.45)
                      : AppColors.amberSoft.withValues(alpha: 0.55),
                  border: Border.all(
                    color: unit == 'USD'
                        ? AppColors.emeraldBorder
                        : AppColors.amberBorder,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusPill(
                          background: unit == 'USD'
                              ? AppColors.emerald
                              : AppColors.amber,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Figure(
                            unit,
                            size: 11,
                            color: AppColors.surface,
                          ),
                        ),
                        const Spacer(),
                        Variance(row['variance_${unit.toLowerCase()}'], unit),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _miniStat(
                            tr(context, 'المتوقع', 'Expected'),
                            amount(row['expected_${unit.toLowerCase()}'], unit),
                          ),
                        ),
                        Expanded(
                          child: _miniStat(
                            tr(context, 'المعدود', 'Counted'),
                            amount(row['counted_${unit.toLowerCase()}'], unit),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
    final (text, color, surface, border) = switch (value) {
      num n when n < 0 => (
        tr(context, 'عجز', 'Shortage'),
        AppColors.rose,
        AppColors.roseSoft,
        AppColors.roseBorder,
      ),
      num n when n > 0 => (
        tr(context, 'زيادة', 'Overage'),
        AppColors.amber,
        AppColors.amberSoft,
        AppColors.amberBorder,
      ),
      0 => (
        tr(context, 'متطابق', 'Balanced'),
        AppColors.emerald,
        AppColors.emeraldSoft,
        AppColors.emeraldBorder,
      ),
      _ => (
        tr(context, 'غير متاح', 'Unavailable'),
        AppColors.textMuted,
        AppColors.subtle,
        AppColors.borderHairline,
      ),
    };
    return StatusPill(
      background: surface,
      borderColor: border,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          Figure(amount(value, unit), color: color, size: 11.5),
        ],
      ),
    );
  }
}
