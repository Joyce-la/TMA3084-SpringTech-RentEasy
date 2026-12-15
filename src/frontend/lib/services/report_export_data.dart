import '../models/report_data.dart';

class ReportExportSeries {
  const ReportExportSeries({required this.name, required this.values});

  final String name;
  final List<double> values;
}

class ReportExportChart {
  const ReportExportChart({
    required this.id,
    required this.title,
    required this.type,
    required this.labels,
    required this.series,
    this.subtitle,
    this.note,
    this.valueAxisLabel,
    this.xAxisLabel,
    this.yAxisLabel,
  });

  final String id;
  final String title;
  final ReportChartType type;
  final List<String> labels;
  final List<ReportExportSeries> series;
  final String? subtitle;
  final String? note;
  final String? valueAxisLabel;
  final String? xAxisLabel;
  final String? yAxisLabel;

  bool get hasData => series.any(
    (item) => item.values.any((value) => value.isFinite && value > 0),
  );
}

/// A single export view of the dashboard's already filtered data.
/// KPI totals always come directly from [ReportDashboardData.summary]; chart
/// chart series and categories are copied from the dashboard's filtered chart
/// calculations so exported charts cannot drift from the on-screen charts.
class ReportExportData {
  const ReportExportData({required this.dashboard});

  final ReportDashboardData dashboard;

  List<ReportRecordDetail> records(String type) => dashboard.details
      .where((detail) => detail.recordType == type)
      .toList(growable: false);

  List<ReportExportChart> get charts => [
    _fromDashboard(dashboard.revenueByPeriod),
    _fromDashboard(dashboard.revenueVsMaintenance),
    _fromDashboard(dashboard.outstandingByAge),
    _fromDashboard(dashboard.revenueByCategory, includeCategoryShares: true),
  ];

  ReportExportChart _fromDashboard(
    ReportChartData chart, {
    bool includeCategoryShares = false,
  }) {
    var labels = chart.labels;
    var subtitle = chart.subtitle;
    var series = [
      for (final item in chart.series)
        ReportExportSeries(name: item.name, values: item.values),
    ];
    var note = chart.note;

    // Daily comparison is an aggregate of the selected date, independent of
    // the six time buckets used by the revenue trend chart.
    if (dashboard.period == ReportPeriod.daily &&
        chart.id == 'revenue-maintenance') {
      labels = const ['Total revenue', 'Total maintenance'];
      subtitle = 'Totals for the selected date.';
      series = [
        ReportExportSeries(
          name: chart.series[0].name,
          values: [dashboard.summary.totalRevenue, 0],
        ),
        ReportExportSeries(
          name: chart.series[1].name,
          values: [0, dashboard.summary.maintenanceCost],
        ),
      ];
      final revenue = dashboard.summary.totalRevenue;
      final maintenance = dashboard.summary.maintenanceCost;
      note = revenue == 0 && maintenance == 0
          ? 'No revenue or maintenance cost for this date (RM 0.00 each).'
          : maintenance == 0
          ? 'No completed maintenance cost for this date (RM 0.00).'
          : revenue == 0
          ? 'No revenue for this date (RM 0.00).'
          : null;
    } else if (dashboard.period == ReportPeriod.daily &&
        chart.id == 'revenue') {
      // The dashboard stores the start of each three-hour bucket; exports use
      // the full interval to make the time range unambiguous.
      labels = [
        for (var index = 0; index < chart.labels.length; index++)
          _dailyIntervalLabel(index),
      ];
    }

    if (includeCategoryShares && chart.series.isNotEmpty) {
      final values = series.first.values;
      final total = values.fold<double>(0, (sum, value) => sum + value);
      labels = [
        for (var index = 0; index < chart.labels.length; index++)
          '${chart.labels[index]} (${total > 0 ? (values[index] / total * 100).round() : 0}%)',
      ];
    }
    return ReportExportChart(
      id: chart.id,
      title: chart.title,
      type: chart.type,
      labels: labels,
      subtitle: subtitle,
      valueAxisLabel: chart.valueAxisLabel,
      xAxisLabel: switch (chart.type) {
        ReportChartType.horizontalBar when chart.id == 'revenue-category' =>
          'Vehicle category',
        ReportChartType.horizontalBar => 'Invoice age',
        _
            when chart.id == 'revenue' &&
                dashboard.period == ReportPeriod.daily =>
          'Time of day',
        _
            when chart.id == 'revenue-maintenance' &&
                dashboard.period == ReportPeriod.daily =>
          'Daily totals',
        _ when dashboard.period == ReportPeriod.daily => 'Day',
        _ when dashboard.period == ReportPeriod.monthly => 'Week',
        _ when dashboard.period == ReportPeriod.yearly => 'Month',
        _ => 'Reporting period',
      },
      yAxisLabel: chart.type == ReportChartType.horizontalBar
          ? 'Amount (RM)'
          : 'Amount (RM)',
      series: series,
      note: note,
    );
  }

  String _dailyIntervalLabel(int index) {
    final startHour = 6 + index * 3;
    final endHour = startHour + 3;
    return '${_hour(startHour)}–${_hour(endHour)}';
  }

  String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}
