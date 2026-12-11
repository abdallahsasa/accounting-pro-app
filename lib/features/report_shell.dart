import 'dart:async';

import 'package:flutter/foundation.dart' show compute, mapEquals;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../core/design.dart';
import '../core/owner_api.dart';
import '../core/owner_state.dart';
import 'pdf_preview.dart';
import 'portal_reports.dart';
import 'report_content.dart';
import 'report_pdf.dart';
import 'security.dart';

class ReportShell extends StatefulWidget {
  const ReportShell({super.key, required this.owner});
  final OwnerState owner;

  @override
  State<ReportShell> createState() => _ReportShellState();
}

class _ReportShellState extends State<ReportShell> {
  late final OwnerSession session = widget.owner.session!;
  late ReportFilter filter;
  int tab = 0;
  int preset = 2;
  int request = 0;
  bool lowStock = false;
  bool loading = true;
  String search = '';
  String? savedAt;
  bool failed = false;
  bool exporting = false;
  bool desktop = false;
  Json? data;
  Json? portalDashboard;
  String? portalDashboardLanguage;
  DateTime? draftFrom;
  DateTime? draftTo;
  Json? loadedQuery;
  List<Json> branchOptions = [];
  Timer? debounce;
  late String language;

  @override
  void initState() {
    super.initState();
    language = widget.owner.language;
    widget.owner.addListener(onOwnerChanged);
    final today = DateUtils.dateOnly(DateTime.now());
    filter = ReportFilter(
      from: DateTime(today.year, today.month, today.day - 29),
      to: today,
    );
    unawaited(load());
    unawaited(loadBranches());
  }

  void onOwnerChanged() {
    if (language == widget.owner.language || widget.owner.session != session) {
      return;
    }
    language = widget.owner.language;
    unawaited(load());
    unawaited(loadBranches());
  }

  @override
  void dispose() {
    widget.owner.removeListener(onOwnerChanged);
    debounce?.cancel();
    super.dispose();
  }

  Future<void> loadBranches() async {
    final locale = language;
    try {
      final result = await widget.owner.read('branches');
      final options = rows(result, 'branches');
      if (mounted && locale == language) {
        setState(() => branchOptions = options);
      }
    } catch (_) {
      // The dashboard branch comparison remains available as a fallback.
    }
  }

  Future<void> load() async {
    final id = ++request;
    final period = filter.period;
    final endpoint = switch (tab) {
      2 => 'inventory',
      3 => 'shifts',
      _ => 'dashboard',
    };
    final query = tab == 2 ? filter.inventory(search, lowStock) : filter.period;
    if (!matchesPeriod(portalDashboard?['filters'], period) ||
        portalDashboardLanguage != language) {
      portalDashboard = null;
    }
    setState(() {
      loading = true;
      failed = false;
      data = null;
      loadedQuery = null;
      savedAt = null;
    });
    try {
      final result = await widget.owner.read(endpoint, query);
      if (!mounted || id != request || widget.owner.session != session) return;
      if (endpoint == 'dashboard') {
        final filters = jsonObject(result['filters']);
        if (result['totals'] is! Json ||
            filters['from'] != query['from'] ||
            filters['to'] != query['to'] ||
            filters['branch_id'] != query['branch_id']) {
          throw const FormatException('Dashboard filters did not match');
        }
      } else {
        jsonRows(result[endpoint == 'inventory' ? 'items' : 'shifts']);
      }
      setState(() {
        data = result;
        loadedQuery = query;
        loading = false;
        if (endpoint == 'dashboard') {
          portalDashboard = result;
          portalDashboardLanguage = language;
        }
      });
      if (endpoint == 'dashboard') {
        try {
          await widget.owner.vault.saveSnapshot(session, query, result);
        } catch (_) {
          // A storage failure does not invalidate a live report.
        }
      } else if (desktop && portalDashboard == null) {
        unawaited(loadPortalDashboard(id, period));
      }
    } catch (error) {
      Json? snapshot;
      if (endpoint == 'dashboard' &&
          isOfflineError(error) &&
          widget.owner.session == session) {
        try {
          snapshot = await widget.owner.vault.readSnapshot(session, query);
        } catch (_) {
          // Unavailable storage leaves the report in the retry state.
        }
      }
      if (!mounted || id != request || widget.owner.session != session) return;
      setState(() {
        data = snapshot?['data'] as Json?;
        loadedQuery = snapshot == null ? null : query;
        savedAt = snapshot?['savedAt'] as String?;
        loading = false;
        failed = snapshot == null;
      });
    }
  }

  bool matchesPeriod(Object? filters, Json period) =>
      filters is Json &&
      filters['from'] == period['from'] &&
      filters['to'] == period['to'] &&
      filters['branch_id'] == period['branch_id'];

  Future<void> loadPortalDashboard(int id, Json period) async {
    try {
      final result = await widget.owner.read('dashboard', period);
      if (!mounted || id != request || widget.owner.session != session) return;
      if (!matchesPeriod(result['filters'], period)) return;
      setState(() {
        portalDashboard = result;
        portalDashboardLanguage = language;
      });
    } catch (_) {
      // The primary report is available independently of dashboard data.
    }
  }

  bool get sessionActive => mounted && widget.owner.session == session;

  bool get canExport =>
      !exporting &&
      data != null &&
      loadedQuery != null &&
      mapEquals(
        loadedQuery,
        tab == 2 ? filter.inventory(search, lowStock) : filter.period,
      );

  Future<void> exportPdf(String branchName) async {
    if (!sessionActive || !canExport) return;
    final report = PdfReport(
      kind: ReportKind.values[tab],
      data: data!,
      query: loadedQuery!,
      organization: label(session.organization, 'name'),
      branch: branchName,
      rtl: language == 'ar',
      generatedAt: DateTime.now(),
      cachedAt: savedAt,
    );
    setState(() => exporting = true);
    try {
      final arabic = await rootBundle.load('assets/fonts/Cairo-400.ttf');
      final latin = await rootBundle.load(
        'assets/fonts/PlusJakartaSans-400.ttf',
      );
      final mono = await rootBundle.load('assets/fonts/JetBrainsMono-400.ttf');
      if (!sessionActive) return;
      final pdf = await compute(
        generateReportPdf,
        PdfJob(report, arabic, latin, mono),
      );
      if (!mounted || !sessionActive) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReportPdfPreview(
            report: report,
            output: pdf,
            sessionActive: () => sessionActive,
          ),
        ),
      );
    } catch (_) {
      if (mounted && sessionActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'تعذّر إنشاء تقرير PDF.',
                'Could not generate the PDF report.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> choosePeriod(int index) async {
    final today = DateUtils.dateOnly(DateTime.now());
    DateTimeRange? custom;
    if (index == 4) {
      custom = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: today,
        initialDateRange: DateTimeRange(start: filter.from, end: filter.to),
      );
      if (!mounted || custom == null) return;
    }
    final start = switch (index) {
      0 => today,
      1 => DateTime(today.year, today.month, today.day - 6),
      2 => DateTime(today.year, today.month, today.day - 29),
      3 => DateTime(today.year, today.month),
      _ => custom!.start,
    };
    setState(() {
      draftFrom = draftTo = null;
      preset = index;
      filter = ReportFilter(
        from: start,
        to: custom?.end ?? today,
        branch: filter.branch,
      );
    });
    await load();
  }

  void selectTab(int index) {
    if (tab == index) return;
    debounce?.cancel();
    setState(() => tab = index);
    unawaited(load());
  }

  void refreshPortal() {
    portalDashboard = null;
    unawaited(load());
    unawaited(loadBranches());
  }

  Future<void> choosePortalDate({required bool start}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final chosen = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDate: start ? draftFrom ?? filter.from : draftTo ?? filter.to,
    );
    if (!mounted || chosen == null) return;
    setState(() {
      if (start) {
        draftFrom = chosen;
        if (chosen.isAfter(draftTo ?? filter.to)) draftTo = chosen;
      } else {
        draftTo = chosen;
        if (chosen.isBefore(draftFrom ?? filter.from)) draftFrom = chosen;
      }
    });
  }

  void applyPortalFilters() {
    setState(() {
      if (draftFrom != null || draftTo != null) preset = 4;
      filter = ReportFilter(
        from: draftFrom ?? filter.from,
        to: draftTo ?? filter.to,
        branch: filter.branch,
      );
      draftFrom = draftTo = null;
    });
    unawaited(load());
  }

  Future<void> chooseBranch(int? id, {bool overview = false}) async {
    setState(() {
      filter = ReportFilter(from: filter.from, to: filter.to, branch: id);
      if (overview) tab = 0;
    });
    await load();
  }

  void profile() {
    final navigator = Navigator.of(context);
    final ownerName = label(session.owner, 'full_name');
    final orgName = label(session.organization, 'name');
    final initials = ownerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.obsidian,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.portalSelection,
                        border: Border.all(
                          color: AppColors.portalSelectionBorder,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        initials.isEmpty ? 'O' : initials,
                        style: const TextStyle(
                          color: AppColors.portalIcon,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ownerName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textInverse,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            orgName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.borderStrong,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      background: AppColors.portalSelection,
                      borderColor: AppColors.portalSelectionBorder,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            tr(context, 'الترخيص', 'License'),
                            style: const TextStyle(
                              color: AppColors.borderStrong,
                              fontSize: 10,
                            ),
                          ),
                          Figure(
                            session.organization['expiry_date'] == 'LIFETIME'
                                ? tr(context, 'مدى الحياة', 'Lifetime')
                                : label(session.organization, 'expiry_date'),
                            color: AppColors.portalIcon,
                            size: 11,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const IconBadge(
                  icon: Icons.language,
                  color: AppColors.blue,
                  background: AppColors.blueSoft,
                  size: 18,
                  padding: 8,
                ),
                title: Text(
                  tr(context, 'تبديل اللغة', 'Switch language'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const StatusPill(
                  background: AppColors.subtle,
                  child: Text(
                    'AR / EN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  widget.owner.toggleLanguage();
                },
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const IconBadge(
                  icon: Icons.security_outlined,
                  color: AppColors.emerald,
                  background: AppColors.emeraldSoft,
                  size: 18,
                  padding: 8,
                ),
                title: Text(
                  tr(context, 'إعدادات الأمان', 'Security settings'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
                onTap: () {
                  Navigator.pop(context);
                  navigator.push(
                    MaterialPageRoute<void>(
                      builder: (_) => SecurityScreen(owner: widget.owner),
                    ),
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Divider(),
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const IconBadge(
                  icon: Icons.logout_rounded,
                  color: AppColors.rose,
                  background: AppColors.roseSoft,
                  size: 18,
                  padding: 8,
                ),
                title: Text(
                  tr(context, 'تسجيل الخروج', 'Sign out'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.rose,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(widget.owner.logout());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> reportWidgets(
    BuildContext context,
    Json report, {
    bool wide = false,
  }) {
    try {
      if (wide) {
        return switch (tab) {
          0 => portalOverview(context, report),
          1 => portalBranches(
            context,
            report,
            (id) => chooseBranch(id, overview: true),
          ),
          2 => portalInventory(context, report, portalDashboard),
          _ => portalShifts(context, report, portalDashboard),
        };
      }
      return switch (tab) {
        0 => overview(context, report),
        1 => branches(
          context,
          report,
          (id) => chooseBranch(id, overview: true),
        ),
        2 => inventory(context, report),
        _ => shifts(context, report),
      };
    } on FormatException {
      return [retry(context)];
    }
  }

  Widget retry(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: Column(
      children: [
        const IconBadge(
          icon: Icons.cloud_off_rounded,
          color: AppColors.rose,
          background: AppColors.roseSoft,
          size: 26,
          padding: 12,
          radius: 14,
        ),
        const SizedBox(height: 12),
        Text(
          tr(context, 'تعذّر تحميل التقرير.', 'Could not load the report.'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: load,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(tr(context, 'إعادة المحاولة', 'Retry')),
        ),
      ],
    ),
  );

  Widget inventoryFilters(BuildContext context, {required bool wide}) {
    final searchField = TextFormField(
      initialValue: search,
      decoration: InputDecoration(
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppColors.textMuted,
        ),
        hintText: tr(
          context,
          'ابحث بالاسم أو SKU أو الباركود...',
          'Search by name, SKU or barcode...',
        ),
        labelText: tr(context, 'بحث في المخزون', 'Search inventory'),
      ),
      onChanged: (value) {
        setState(() => search = value);
        debounce?.cancel();
        debounce = Timer(const Duration(milliseconds: 350), load);
      },
    );
    final lowStockFilter = FilterChip(
      avatar: Icon(
        Icons.warning_amber_rounded,
        size: 16,
        color: lowStock ? AppColors.surface : AppColors.amber,
      ),
      label: Text(
        tr(context, 'نواقص فقط', 'Low stock only'),
        style: TextStyle(
          color: lowStock ? AppColors.surface : AppColors.textPrimary,
        ),
      ),
      selected: lowStock,
      selectedColor: AppColors.rose,
      onSelected: (value) {
        debounce?.cancel();
        setState(() => lowStock = value);
        unawaited(load());
      },
    );
    return wide
        ? Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(width: 300, child: searchField),
              lowStockFilter,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [searchField, const SizedBox(height: 10), lowStockFilter],
          );
  }

  Widget desktopPortal(
    BuildContext context,
    List<String> sections,
    List<String> presets,
    Map<int, String> options,
    String all,
  ) {
    final title = [
      tr(context, 'نظرة عامة على الأداء', 'Performance overview'),
      tr(context, 'الأفرع والمزامنة', 'Branches and synchronization'),
      tr(context, 'المخزون ونواقص الأصناف', 'Inventory and low stock'),
      tr(
        context,
        'الورديات والرقابة المالية',
        'Shifts and financial oversight',
      ),
    ][tab];
    final description = [
      tr(
        context,
        'ملخص المبيعات والأرباح ومقارنة الأفرع',
        'Sales, profit and branch comparisons',
      ),
      tr(
        context,
        'حالة الأفرع وآخر مزامنة لكل فرع',
        'Branch status and latest synchronization',
      ),
      tr(
        context,
        'الأصناف الأكثر مبيعًا والمخزون الحالي حسب الفرع',
        'Top sellers and current stock by branch',
      ),
      tr(
        context,
        'فروقات الصندوق والتنبيهات عبر الأفرع',
        'Cash variance and alerts across branches',
      ),
    ][tab];
    final active = filter.branch;
    final dateFormat = DateFormat.yMd(language);
    final report = data;
    Widget dateField(DateTime date, {required bool start}) =>
        OutlinedButton.icon(
          onPressed: () => choosePortalDate(start: start),
          icon: const Icon(Icons.calendar_today_outlined, size: 15),
          label: Figure(dateFormat.format(date), size: 12),
          style: OutlinedButton.styleFrom(minimumSize: const Size(115, 42)),
        );
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            PortalSidebar(
              session: session,
              sections: sections,
              icons: const [
                Icons.dashboard_outlined,
                Icons.apartment_outlined,
                Icons.inventory_2_outlined,
                Icons.verified_user_outlined,
              ],
              selected: tab,
              onSelect: selectTab,
              onProfile: profile,
              dashboard: portalDashboard,
            ),
            Expanded(
              child: Scaffold(
                appBar: PreferredSize(
                  preferredSize: const Size.fromHeight(76),
                  child: Container(
                    height: 76,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.portalHeader,
                      border: Border(
                        bottom: BorderSide(color: AppColors.borderHairline),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.subtle,
                            border: Border.all(color: AppColors.borderHairline),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 250),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final (index, label)
                                        in presets.take(4).indexed)
                                      TextButton(
                                        onPressed: () => choosePeriod(index),
                                        style: TextButton.styleFrom(
                                          minimumSize: const Size(0, 34),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                          ),
                                          backgroundColor: index == preset
                                              ? AppColors.surface
                                              : null,
                                          foregroundColor: index == preset
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                        child: Text(label),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: refreshPortal,
                          icon: const Icon(Icons.refresh),
                          tooltip: tr(context, 'تحديث', 'Refresh'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: canExport
                              ? () => exportPdf(
                                  active == null ? all : options[active]!,
                                )
                              : null,
                          icon: exporting
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  size: 17,
                                ),
                          label: Text(tr(context, 'تصدير PDF', 'Export PDF')),
                        ),
                      ],
                    ),
                  ),
                ),
                body: RefreshIndicator(
                  onRefresh: load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
                    children: [
                      Panel(
                        radius: 16,
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(tr(context, 'من', 'From')),
                            dateField(draftFrom ?? filter.from, start: true),
                            Text(tr(context, 'إلى', 'To')),
                            dateField(draftTo ?? filter.to, start: false),
                            Text(tr(context, 'الفرع', 'Branch')),
                            PopupMenuButton<int>(
                              initialValue: active ?? -1,
                              onSelected: (value) =>
                                  chooseBranch(value == -1 ? null : value),
                              itemBuilder: (_) => [
                                PopupMenuItem(value: -1, child: Text(all)),
                                for (final entry in options.entries)
                                  PopupMenuItem(
                                    value: entry.key,
                                    child: Text(entry.value),
                                  ),
                              ],
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 150,
                                  maxWidth: 225,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.borderStrong,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        active == null ? all : options[active]!,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 17,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            OutlinedButton(
                              onPressed: applyPortalFilters,
                              child: Text(tr(context, 'تطبيق', 'Apply')),
                            ),
                            Text(
                              tr(
                                context,
                                'الفترة المعروضة',
                                'Displayed period',
                              ),
                            ),
                            Figure(
                              '${dateFormat.format(filter.from)} – ${dateFormat.format(filter.to)}',
                              size: 11,
                            ),
                          ],
                        ),
                      ),
                      if (tab == 2) ...[
                        const SizedBox(height: 16),
                        Panel(child: inventoryFilters(context, wide: true)),
                      ],
                      if (savedAt case final time?) ...[
                        const SizedBox(height: 16),
                        MaterialBanner(
                          backgroundColor: AppColors.amberSoft,
                          content: Text(
                            '${tr(context, 'عرض آخر نسخة محفوظة (بدون إنترنت)', 'Showing cached snapshot (offline)')} · '
                            '${dateFormat.add_jm().format(DateTime.parse(time).toLocal())}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: load,
                              child: Text(tr(context, 'تحديث', 'Refresh')),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (loading)
                        const Center(child: CircularProgressIndicator())
                      else if (failed || report == null)
                        retry(context)
                      else
                        for (final widget in reportWidgets(
                          context,
                          report,
                          wide: true,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: widget,
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      desktop = constraints.maxWidth >= portalBreakpoint;
      return buildReport(context);
    },
  );

  Widget buildReport(BuildContext context) {
    final sections = [
      tr(context, 'النظرة العامة', 'Overview'),
      tr(context, 'الأفرع', 'Branches'),
      tr(context, 'المخزون', 'Inventory'),
      tr(context, 'الورديات', 'Shifts'),
    ];
    final presets = [
      tr(context, 'اليوم', 'Today'),
      tr(context, '7 أيام', '7D'),
      tr(context, '30 يومًا', '30D'),
      tr(context, 'هذا الشهر', 'This month'),
      tr(context, 'تاريخ مخصص', 'Custom range'),
    ];
    final options = <int, String>{
      for (final row in branchOptions)
        if (row['id'] is int) row['id'] as int: label(row, 'name'),
    };
    final comparison = data?['branch_comparison'];
    if (comparison is List) {
      for (final row in comparison.whereType<Json>()) {
        final id = row['id'];
        if (id is int) options.putIfAbsent(id, () => label(row, 'name'));
      }
    }
    final active = filter.branch;
    if (active != null) options.putIfAbsent(active, () => '$active');
    final all = tr(context, 'جميع الأفرع', 'All branches');
    if (desktop) {
      return desktopPortal(context, sections, presets, options, all);
    }
    final report = data;
    final dateFormat = DateFormat.yMd(language);
    final sectionIcons = [
      Icons.dashboard_rounded,
      Icons.storefront_rounded,
      Icons.inventory_2_rounded,
      Icons.schedule_rounded,
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.portalHeader,
        foregroundColor: AppColors.textPrimary,
        toolbarHeight: 62,
        shape: const Border(
          bottom: BorderSide(color: AppColors.borderHairline),
        ),
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Image.asset(
                'assets/threedigit-logo.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label(session.organization, 'name'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    active == null ? all : options[active]!,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              unawaited(load());
              unawaited(loadBranches());
            },
            tooltip: tr(context, 'تحديث', 'Refresh'),
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: IconButton(
              onPressed: profile,
              tooltip: tr(context, 'الملف الشخصي', 'Profile'),
              icon: const Icon(Icons.account_circle_outlined, size: 24),
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.borderHairline)),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A0F172A),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: selectTab,
          destinations: [
            for (final (index, pair) in [
              (Icons.dashboard_outlined, Icons.dashboard_rounded),
              (Icons.storefront_outlined, Icons.storefront_rounded),
              (Icons.inventory_2_outlined, Icons.inventory_2_rounded),
              (Icons.schedule_outlined, Icons.schedule_rounded),
            ].indexed)
              NavigationDestination(
                icon: Icon(pair.$1),
                selectedIcon: Icon(pair.$2),
                label: sections[index],
              ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.portalHeader,
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderHairline),
                  ),
                ),
                child: Column(
                  children: [
                    if (tab != 2)
                      SizedBox(
                        height: 50,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          itemCount: presets.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, index) => ChoiceChip(
                            selected: preset == index,
                            showCheckmark: false,
                            label: Text(
                              presets[index],
                              style: TextStyle(
                                color: preset == index
                                    ? AppColors.surface
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            onSelected: (_) => choosePeriod(index),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final branchMenu = PopupMenuButton<int>(
                            tooltip: all,
                            initialValue: active ?? -1,
                            onSelected: (value) =>
                                chooseBranch(value == -1 ? null : value),
                            itemBuilder: (_) => [
                              PopupMenuItem(value: -1, child: Text(all)),
                              for (final entry in options.entries)
                                PopupMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                border: Border.all(
                                  color: AppColors.borderHairline,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.storefront_outlined,
                                    size: 16,
                                    color: AppColors.blue,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      active == null ? all : options[active]!,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          );
                          final datePill = StatusPill(
                            background: AppColors.blueSoft,
                            borderColor: AppColors.blueBorder,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 7,
                            ),
                            radius: 10,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 12,
                                  color: AppColors.blue,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Figure(
                                    '${dateFormat.format(filter.from)} – ${dateFormat.format(filter.to)}',
                                    size: 10.5,
                                    color: AppColors.blue,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (tab != 2 && constraints.maxWidth < 400) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                branchMenu,
                                const SizedBox(height: 8),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: datePill,
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: branchMenu),
                              if (tab != 2) ...[
                                const SizedBox(width: 8),
                                Flexible(child: datePill),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (tab == 2)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                  child: Panel(child: inventoryFilters(context, wide: false)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Row(
                  children: [
                    IconBadge(
                      icon: sectionIcons[tab],
                      color: AppColors.blue,
                      background: AppColors.blueSoft,
                      size: 18,
                      padding: 7,
                      radius: 9,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sections[tab],
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: canExport
                          ? () => exportPdf(
                              active == null ? all : options[active]!,
                            )
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: AppColors.blue,
                        side: const BorderSide(color: AppColors.blueBorder),
                        backgroundColor: AppColors.blueSoft,
                      ),
                      icon: exporting
                          ? const SizedBox.square(
                              dimension: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                      label: Text(
                        exporting
                            ? tr(
                                context,
                                'جارٍ الإعداد...',
                                'Preparing...',
                              )
                            : tr(context, 'تصدير PDF', 'Export PDF'),
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              if (savedAt case final time?)
                MaterialBanner(
                  backgroundColor: AppColors.amberSoft,
                  content: Text(
                    '${tr(context, 'عرض آخر نسخة محفوظة (بدون إنترنت)', 'Showing cached snapshot (offline)')}\n${DateFormat.yMd(language).add_jm().format(DateTime.parse(time).toLocal())}',
                  ),
                  actions: [
                    TextButton(
                      onPressed: load,
                      child: Text(tr(context, 'تحديث', 'Refresh')),
                    ),
                  ],
                ),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          children: [
                            if (failed || report == null)
                              retry(context)
                            else
                              for (final widget in reportWidgets(
                                context,
                                report,
                              ))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: widget,
                                ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
