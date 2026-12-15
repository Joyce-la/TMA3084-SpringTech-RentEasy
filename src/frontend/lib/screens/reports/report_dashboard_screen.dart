import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/report_data.dart';
import '../../providers/report_provider.dart';
import '../../theme/rent_easy_theme.dart';
import '../../widgets/report_chart.dart';
import '../../widgets/report_summary_card.dart';
import 'report_kpi_detail_screen.dart';

class ReportDashboardScreen extends StatefulWidget {
  const ReportDashboardScreen({super.key});

  @override
  State<ReportDashboardScreen> createState() => _ReportDashboardScreenState();
}

class _ReportDashboardScreenState extends State<ReportDashboardScreen>
    with WidgetsBindingObserver {
  static const _navy = RentEasyTheme.primary;
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _chartBoundaryKeys = {
    'revenue': GlobalKey(debugLabel: 'report-chart-revenue'),
    'revenue-maintenance': GlobalKey(
      debugLabel: 'report-chart-revenue-maintenance',
    ),
    'outstanding-age': GlobalKey(debugLabel: 'report-chart-outstanding-age'),
    'revenue-category': GlobalKey(debugLabel: 'report-chart-revenue-category'),
  };
  bool _showCompactFilters = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_handleScroll);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<ReportProvider>().refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    final showCompact =
        _scrollController.hasClients && _scrollController.offset >= 112;
    if (showCompact != _showCompactFilters) {
      setState(() => _showCompactFilters = showCompact);
    }
  }

  Widget _compactFilterBar(
    BuildContext context,
    ReportProvider report,
  ) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    ),
    child: Container(
      key: const Key('report-compact-filter-bar'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      height: 48,
      decoration: BoxDecoration(
        color: RentEasyTheme.surface,
        border: Border.all(color: RentEasyTheme.outline),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.calendar_month_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${report.period.label} | ${report.periodLabel} | ${_categoryLabel(report)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            key: const Key('report-compact-export'),
            tooltip: 'Export report',
            onPressed: report.isExporting
                ? null
                : () => _showExportOptions(context, report),
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            key: const Key('report-expand-filters'),
            tooltip: 'Show report filters',
            onPressed: () => _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            ),
            icon: const Icon(Icons.expand_more),
          ),
        ],
      ),
    ),
  );

  String _categoryLabel(ReportProvider report) {
    if (report.allCategoriesSelected) return 'All';
    if (report.selectedCategories.isEmpty) return 'None';
    if (report.selectedCategories.length == 1) {
      return report.selectedCategories.single;
    }
    return '${report.selectedCategories.length} categories';
  }

  Widget _exportIcon(BuildContext context, ReportProvider report) =>
      IconButton.filled(
        key: const Key('report-export-control'),
        tooltip: 'Export report',
        onPressed: report.isExporting
            ? null
            : () => _showExportOptions(context, report),
        style: IconButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: RentEasyTheme.onPrimary,
          minimumSize: const Size(42, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: report.isExporting
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: RentEasyTheme.onPrimary,
                ),
              )
            : const Icon(Icons.file_download_outlined),
      );

  @override
  Widget build(BuildContext context) {
    final report = context.watch<ReportProvider>();
    final data = report.dashboard;
    return Listener(
      onPointerDown: (_) => report.clearTooltip(),
      child: Column(
        children: [
          if (_showCompactFilters) _compactFilterBar(context, report),
          Expanded(
            child: RefreshIndicator(
              onRefresh: report.refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _periodSelector(report),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: _dateSelector(context, report),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: _categorySelector(context, report),
                        ),
                        const SizedBox(width: 4),
                        _exportIcon(context, report),
                      ],
                    ),
                    if (report.errorMessage != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Unable to load live report data. ${report.errorMessage}',
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Retry report data',
                                onPressed: report.isLoading
                                    ? null
                                    : report.refresh,
                                icon: const Icon(Icons.refresh),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (report.isLoading && !report.hasLoaded)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(),
                      ),
                    if (!report.allCategoriesSelected)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(
                          spacing: 6,
                          children: [
                            for (final category in report.selectedCategories)
                              Chip(label: Text(category)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Period summary',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('report-calculation-info'),
                          style: TextButton.styleFrom(
                            foregroundColor: RentEasyTheme.neutralInk,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: () => _showCalculationInfo(context),
                          icon: const Icon(Icons.info_outline, size: 18),
                          label: const Text('How calculated'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) => GridView.count(
                        key: const Key('report-kpi-grid'),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: constraints.maxWidth < 340 ? 1 : 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: constraints.maxWidth < 340
                            ? 3.2
                            : 1.9,
                        children: [
                          ReportSummaryCard(
                            title: 'Total rentals',
                            value: '${data.summary.totalRentals}',
                            comparison: _comparisonText(
                              data.summary.totalRentals.toDouble(),
                              data.summary.previousTotalRentals.toDouble(),
                              data.summary.comparisonLabel,
                            ),
                            comparisonColor: _comparisonColor(
                              data.summary.totalRentals.toDouble(),
                              data.summary.previousTotalRentals.toDouble(),
                            ),
                            onTap: () => _openKpiDetails(
                              context,
                              data,
                              title: 'Rental details',
                              recordType: 'Rental',
                              summaryValue:
                                  '${data.summary.totalRentals} rentals',
                              emptyMessage: 'No rentals in this period.',
                            ),
                          ),
                          ReportSummaryCard(
                            title: 'Total revenue',
                            value: _kpiMoney(data.summary.totalRevenue),
                            comparison: _comparisonText(
                              data.summary.totalRevenue,
                              data.summary.previousTotalRevenue,
                              data.summary.comparisonLabel,
                            ),
                            comparisonColor: _comparisonColor(
                              data.summary.totalRevenue,
                              data.summary.previousTotalRevenue,
                            ),
                            onTap: () => _openKpiDetails(
                              context,
                              data,
                              title: 'Revenue details',
                              recordType: 'Recognized revenue',
                              summaryValue: _kpiMoney(
                                data.summary.totalRevenue,
                              ),
                              emptyMessage:
                                  'No received rent or fees in this period.',
                            ),
                          ),
                          ReportSummaryCard(
                            title: 'Outstanding payments',
                            value: _kpiMoney(data.summary.outstandingPayments),
                            comparison: report.period == ReportPeriod.daily
                                ? 'Invoices issued on this date'
                                : data.summary.outstandingPayments > 0
                                ? 'Awaiting payment'
                                : 'No unpaid balance',
                            comparisonColor: report.period == ReportPeriod.daily
                                ? RentEasyTheme.neutralInk
                                : data.summary.outstandingPayments > 0
                                ? RentEasyTheme.error
                                : RentEasyTheme.onSuccessContainer,
                            comparisonMaxLines:
                                report.period == ReportPeriod.daily ? 2 : 1,
                            onTap: () => _openKpiDetails(
                              context,
                              data,
                              title: 'Unpaid invoice details',
                              recordType: 'Outstanding balance',
                              summaryValue: _kpiMoney(
                                data.summary.outstandingPayments,
                              ),
                              emptyMessage:
                                  'No outstanding invoices for this period.',
                            ),
                          ),
                          ReportSummaryCard(
                            title: 'Maintenance cost',
                            value: _kpiMoney(data.summary.maintenanceCost),
                            comparison: data.summary.maintenanceCost == 0
                                ? 'No maintenance'
                                : _comparisonText(
                                    data.summary.maintenanceCost,
                                    data.summary.previousMaintenanceCost,
                                    data.summary.comparisonLabel,
                                  ),
                            comparisonColor: data.summary.maintenanceCost == 0
                                ? RentEasyTheme.muted
                                : _comparisonColor(
                                    data.summary.maintenanceCost,
                                    data.summary.previousMaintenanceCost,
                                    increasedColor:
                                        RentEasyTheme.onWarningContainer,
                                    decreasedColor:
                                        RentEasyTheme.onSuccessContainer,
                                  ),
                            onTap: () => _openKpiDetails(
                              context,
                              data,
                              title: 'Maintenance details',
                              recordType: 'Maintenance cost',
                              summaryValue: _kpiMoney(
                                data.summary.maintenanceCost,
                              ),
                              emptyMessage: 'No completed maintenance costs in this period.',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _sectionHeading('Report breakdown'),
                    const SizedBox(height: 10),
                    _chart(report, data.revenueByPeriod),
                    const SizedBox(height: 14),
                    _chart(report, data.revenueVsMaintenance),
                    if (data.revenueVsMaintenance.note != null) ...[
                      const SizedBox(height: 8),
                      _noMaintenanceCostNote(data.revenueVsMaintenance.note!),
                    ],
                    const SizedBox(height: 14),
                    _chart(report, data.outstandingByAge),
                    const SizedBox(height: 14),
                    _chart(report, data.revenueByCategory),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, [String? subtitle]) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: RentEasyTheme.ink, fontWeight: FontWeight.w700),
        ),
      ),
      if (subtitle != null)
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: RentEasyTheme.muted),
        ),
    ],
  );

  void _showCalculationInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How this is calculated'),
        content: const Text(
          'Revenue includes received rent and fees by payment date; deposits are excluded. Outstanding uses unpaid invoices by invoice date; refundable deposits are excluded. Maintenance cost includes completed records by completion date.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _noMaintenanceCostNote(String note) => Card(
    margin: EdgeInsets.zero,
    color: RentEasyTheme.neutralContainer,
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: RentEasyTheme.neutralInk,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              note,
              softWrap: true,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: RentEasyTheme.neutralInk),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _periodSelector(ReportProvider report) => Container(
    key: const Key('report-period-selector'),
    height: 44,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: RentEasyTheme.neutralContainer,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      children: [
        for (final period in ReportPeriod.values)
          Expanded(
            child: InkWell(
              key: Key('report-mode-${period.name}'),
              borderRadius: BorderRadius.circular(999),
              onTap: () => report.setPeriod(period),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: report.period == period ? _navy : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  period.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: report.period == period
                        ? RentEasyTheme.onPrimary
                        : RentEasyTheme.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _dateSelector(BuildContext context, ReportProvider report) =>
      Container(
        height: 48,
        decoration: BoxDecoration(
          color: RentEasyTheme.surface,
          border: Border.all(color: RentEasyTheme.outline),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            IconButton(
              key: const Key('report-previous-period'),
              tooltip: 'Previous period',
              visualDensity: VisualDensity.compact,
              onPressed: () => report.movePeriod(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: InkWell(
                key: const Key('report-date-picker'),
                onTap: () => _pickPeriod(context, report),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        report.periodLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              key: const Key('report-next-period'),
              tooltip: 'Next period',
              visualDensity: VisualDensity.compact,
              onPressed: () => report.movePeriod(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      );

  Widget _categorySelector(BuildContext context, ReportProvider report) =>
      SizedBox(
        height: 48,
        child: OutlinedButton(
          key: const Key('report-category-filter'),
          onPressed: () => _showCategoryOptions(context, report),
          style: OutlinedButton.styleFrom(
            foregroundColor: _navy,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            side: const BorderSide(color: RentEasyTheme.outline),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _categoryLabel(report),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              const Icon(Icons.tune, size: 19),
            ],
          ),
        ),
      );

  Widget _chart(ReportProvider report, ReportChartData chart) =>
      RepaintBoundary(
        key: _chartBoundaryKeys[chart.id],
        child: ReportChart(
          data: chart,
          activePointIndex: report.activeChartId == chart.id
              ? report.activePointIndex
              : null,
          onPointTap: (index) => report.toggleTooltip(chart.id, index),
        ),
      );

  Future<Map<String, Uint8List>> _captureChartImages() async {
    final originalOffset = _scrollController.hasClients
        ? _scrollController.offset
        : 0.0;
    final images = <String, Uint8List>{};
    try {
      for (final entry in _chartBoundaryKeys.entries) {
        await _scrollChartIntoView(entry.value, entry.key);
        if (!mounted) throw StateError('Report screen closed during export.');
        await Future<void>.delayed(const Duration(milliseconds: 220));
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) throw StateError('Report screen closed during export.');
        final captureContext = entry.value.currentContext;
        if (captureContext == null || !captureContext.mounted) {
          throw StateError(
            'The ${entry.key} chart was removed before capture.',
          );
        }
        final renderObject = captureContext.findRenderObject();
        if (renderObject is! RenderRepaintBoundary) {
          throw StateError('The ${entry.key} chart cannot be captured.');
        }
        final image = await renderObject.toImage(pixelRatio: 3.0);
        try {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          if (png == null) {
            throw StateError('Could not encode the ${entry.key} chart image.');
          }
          images[entry.key] = png.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }
      return images;
    } finally {
      if (_scrollController.hasClients) {
        final offset = originalOffset
            .clamp(0.0, _scrollController.position.maxScrollExtent)
            .toDouble();
        _scrollController.jumpTo(offset);
        await WidgetsBinding.instance.endOfFrame;
      }
    }
  }

  Future<void> _scrollChartIntoView(GlobalKey key, String chartId) {
    final chartContext = key.currentContext;
    if (chartContext == null || !chartContext.mounted) {
      throw StateError('The $chartId chart is not mounted.');
    }
    return Scrollable.ensureVisible(
      chartContext,
      alignment: 0.08,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  Future<void> _pickPeriod(BuildContext context, ReportProvider report) async {
    if (report.period == ReportPeriod.yearly) {
      final year = await _pickYear(context, report.selectedDate.year);
      if (year != null) report.setSelectedDate(DateTime(year));
      return;
    }
    if (report.period == ReportPeriod.monthly) {
      final month = await _pickMonthAndYear(context, report.selectedDate);
      if (month != null) report.setSelectedDate(month);
      return;
    }
    final date = await showDatePicker(
      context: context,
      initialDate: report.selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select report date',
    );
    if (date != null) report.setSelectedDate(date);
  }

  Future<DateTime?> _pickMonthAndYear(
    BuildContext context,
    DateTime initialDate,
  ) async {
    var year = initialDate.year;
    var month = initialDate.month;
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          key: const Key('report-month-year-dialog'),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PickerHeader(
                  eyebrow: 'MONTHLY REPORT',
                  value: '${monthNames[month - 1]}, $year',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        key: const Key('report-previous-year'),
                        tooltip: 'Previous year',
                        onPressed: year <= 2000
                            ? null
                            : () => setDialogState(() => year--),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        '$year',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      IconButton(
                        key: const Key('report-next-year'),
                        tooltip: 'Next year',
                        onPressed: year >= 2100
                            ? null
                            : () => setDialogState(() => year++),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: GridView.count(
                    key: const Key('report-month-grid'),
                    shrinkWrap: true,
                    crossAxisCount: 4,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 1.55,
                    children: [
                      for (var index = 0; index < monthNames.length; index++)
                        _PickerChoice(
                          key: Key('report-month-${index + 1}'),
                          label: monthNames[index],
                          selected: month == index + 1,
                          onTap: () => setDialogState(() => month = index + 1),
                        ),
                    ],
                  ),
                ),
                _pickerActions(
                  onCancel: () => Navigator.pop(dialogContext),
                  onConfirm: () =>
                      Navigator.pop(dialogContext, DateTime(year, month, 1)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<int?> _pickYear(BuildContext context, int initialYear) {
    var selectedYear = initialYear;
    var firstYear = ((initialYear - 2000) ~/ 12) * 12 + 2000;
    return showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          key: const Key('report-year-dialog'),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PickerHeader(eyebrow: 'YEARLY REPORT', value: '$selectedYear'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Previous years',
                        onPressed: firstYear <= 2000
                            ? null
                            : () => setDialogState(() => firstYear -= 12),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text('$firstYear - ${math.min(2100, firstYear + 11)}'),
                      IconButton(
                        tooltip: 'Next years',
                        onPressed: firstYear + 12 > 2100
                            ? null
                            : () => setDialogState(() => firstYear += 12),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: GridView.count(
                    key: const Key('report-year-grid'),
                    shrinkWrap: true,
                    crossAxisCount: 3,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1.8,
                    children: [
                      for (var year = firstYear; year < firstYear + 12; year++)
                        if (year <= 2100)
                          _PickerChoice(
                            key: Key('report-year-$year'),
                            label: '$year',
                            selected: year == selectedYear,
                            onTap: () =>
                                setDialogState(() => selectedYear = year),
                          ),
                    ],
                  ),
                ),
                _pickerActions(
                  onCancel: () => Navigator.pop(dialogContext),
                  onConfirm: () => Navigator.pop(dialogContext, selectedYear),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pickerActions({
    required VoidCallback onCancel,
    required VoidCallback onConfirm,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(onPressed: onCancel, child: const Text('CANCEL')),
        const SizedBox(width: 8),
        TextButton(
          key: const Key('report-period-picker-confirm'),
          onPressed: onConfirm,
          child: const Text('OK'),
        ),
      ],
    ),
  );

  Future<void> _showCategoryOptions(
    BuildContext context,
    ReportProvider report,
  ) async {
    final categories = report.categories;
    final selected = report.selectedCategories.toSet();
    var allSelected = report.allCategoriesSelected;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(
                    'Vehicle categories',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                CheckboxListTile(
                  value: allSelected,
                  title: const Text('All categories'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) => setSheetState(() {
                    allSelected = value ?? false;
                    selected
                      ..clear()
                      ..addAll(allSelected ? categories : const <String>[]);
                  }),
                ),
                const Divider(height: 1),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.42,
                  ),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final category in categories)
                        CheckboxListTile(
                          value: allSelected || selected.contains(category),
                          title: Text(category),
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (value) => setSheetState(() {
                            allSelected = false;
                            if (value == true) {
                              selected.add(category);
                            } else {
                              selected.remove(category);
                            }
                            if (selected.length == categories.length) {
                              allSelected = true;
                            }
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          report.setSelectedCategories(
                            allSelected ? categories : selected,
                          );
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showExportOptions(
    BuildContext context,
    ReportProvider report,
  ) async {
    var selectedFormat = ReportExportFormat.pdf;
    final format = await showDialog<ReportExportFormat>(
      context: context,
      barrierDismissible: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Export report'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${report.period.label} · ${report.periodLabel}\n'
                'Vehicle categories: ${_categoryLabel(report)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              RadioGroup<ReportExportFormat>(
                groupValue: selectedFormat,
                onChanged: (value) => setDialogState(() {
                  if (value != null) selectedFormat = value;
                }),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    RadioListTile<ReportExportFormat>(
                      value: ReportExportFormat.pdf,
                      title: Text('PDF report'),
                      subtitle: Text('Formatted report for viewing or sharing'),
                      secondary: Icon(
                        Icons.picture_as_pdf_outlined,
                        color: RentEasyTheme.error,
                      ),
                    ),
                    RadioListTile<ReportExportFormat>(
                      value: ReportExportFormat.excel,
                      title: Text('Excel workbook'),
                      subtitle: Text('Editable sheets with tables and charts'),
                      secondary: Icon(
                        Icons.table_chart_outlined,
                        color: RentEasyTheme.onSuccessContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, selectedFormat),
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
    if (format == null || !context.mounted) return;
    final navigator = Navigator.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Preparing your report…')),
          ],
        ),
      ),
    );
    try {
      final chartImages = format == ReportExportFormat.pdf
          ? await _captureChartImages()
          : null;
      await report.exportReport(format, chartImages: chartImages);
      if (!context.mounted) return;
      navigator.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report is ready to save or share.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      navigator.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export the report: $error')),
      );
    }
  }

  static String _kpiMoney(double value) {
    final fixed = value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);
    final parts = fixed.split('.');
    final grouped = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return 'RM $grouped${parts.length == 1 ? '' : '.${parts[1]}'}';
  }

  static String _comparisonText(double current, double previous, String label) {
    if (previous == 0) {
      return current == 0 ? 'No change $label' : 'No prior data $label';
    }
    final percent = ((current - previous) / previous * 100).round();
    final arrow = percent > 0
        ? '▲ '
        : percent < 0
        ? '▼ '
        : '';
    final prefix = percent > 0 ? '+' : '';
    return '$arrow$prefix$percent% $label';
  }

  void _openKpiDetails(
    BuildContext context,
    ReportDashboardData data, {
    required String title,
    required String recordType,
    required String summaryValue,
    required String emptyMessage,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportKpiDetailScreen(
          data: data,
          title: title,
          recordType: recordType,
          summaryValue: summaryValue,
          emptyMessage: emptyMessage,
        ),
      ),
    );
  }

  static Color _comparisonColor(
    double current,
    double previous, {
    Color increasedColor = RentEasyTheme.onSuccessContainer,
    Color decreasedColor = RentEasyTheme.error,
  }) {
    if (current == 0 && previous > 0) return RentEasyTheme.muted;
    if (current == previous) return RentEasyTheme.muted;
    return current > previous ? increasedColor : decreasedColor;
  }
}

class _PickerHeader extends StatelessWidget {
  const _PickerHeader({required this.eyebrow, required this.value});

  final String eyebrow;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
      color: colors.surfaceContainerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerChoice extends StatelessWidget {
  const _PickerChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? colors.onPrimary : colors.onSurface,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
