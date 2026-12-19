import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/report_data.dart';
import '../theme/rent_easy_theme.dart';

class ReportChart extends StatelessWidget {
  const ReportChart({
    super.key,
    required this.data,
    required this.activePointIndex,
    required this.onPointTap,
  });

  final ReportChartData data;
  final int? activePointIndex;
  final ValueChanged<int?> onPointTap;

  static const _blue = RentEasyTheme.primary;
  static const _orange = Color(0xFFEA580C);

  @override
  Widget build(BuildContext context) {
    final noData =
        data.labels.isEmpty ||
        (!data.hasValues && data.id != 'outstanding-age');
    final visibleSeriesIndices = _visibleSeriesIndices;
    return Card(
      key: Key('report-chart-${data.id}'),
      margin: EdgeInsets.zero,
      color: RentEasyTheme.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: RentEasyTheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (data.subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  data.subtitle!,
                  style: TextStyle(fontSize: 12, color: RentEasyTheme.muted),
                ),
              ),
            if (data.type == ReportChartType.bar ||
                data.type == ReportChartType.groupedBar)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  data.valueAxisLabel ?? 'RM, thousands',
                  style: TextStyle(fontSize: 12, color: RentEasyTheme.muted),
                ),
              ),
            if (data.type == ReportChartType.groupedBar &&
                !noData &&
                visibleSeriesIndices.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final index in visibleSeriesIndices)
                    _LegendItem(
                      label: data.series[index].name,
                      color: _seriesColor(index),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (noData)
              const SizedBox(
                key: Key('report-chart-empty'),
                height: 100,
                child: Center(child: Text('No data for this report period.')),
              )
            else if (data.type == ReportChartType.horizontalBar)
              _HorizontalBarList(
                data: data,
                activePointIndex: activePointIndex,
                onPointTap: onPointTap,
              )
            else
              SizedBox(
                height: 235,
                child: BarChart(
                  _barData(),
                  key: Key('report-fl-chart-${data.id}'),
                ),
              ),
            if (!noData &&
                activePointIndex != null &&
                (data.type == ReportChartType.horizontalBar ||
                    data.type == ReportChartType.bar ||
                    data.type == ReportChartType.groupedBar) &&
                activePointIndex! >= 0 &&
                activePointIndex! < data.labels.length) ...[
              const SizedBox(height: 8),
              if (data.type == ReportChartType.bar ||
                  data.type == ReportChartType.groupedBar)
                for (final seriesIndex in _tooltipSeriesIndices(
                  activePointIndex!,
                  visibleSeriesIndices,
                ))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: _TooltipValue(
                      label:
                          '${data.labels[activePointIndex!]} (${data.series[seriesIndex].name})',
                      value: _valueAt(activePointIndex!, seriesIndex),
                    ),
                  )
              else
                _TooltipValue(
                  label: data.labels[activePointIndex!],
                  value: _valueAt(activePointIndex!),
                ),
            ],
          ],
        ),
      ),
    );
  }

  BarChartData _barData() {
    final maxValue = data.series
        .expand((series) => series.values)
        .fold<double>(0, math.max);
    final interval = maxValue <= 0 ? 1.0 : _niceInterval(maxValue / 4);
    final chartMax = maxValue <= 0
        ? 1.0
        : (maxValue * 1.1 / interval).ceil() * interval;
    final seriesIndices = _visibleSeriesIndices;
    final seriesCount = seriesIndices.length;
    final xAxisFontSize = data.labels.length >= 7 ? 9.0 : 12.0;
    return BarChartData(
      maxY: chartMax,
      minY: 0,
      alignment: BarChartAlignment.spaceAround,
      groupsSpace: 8,
      barTouchData: BarTouchData(
        enabled: true,
        handleBuiltInTouches: false,
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => Colors.transparent,
          tooltipPadding: EdgeInsets.zero,
          tooltipMargin: 5,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipItem: (_, _, rod, _) => rod.toY <= 0
              ? null
              : BarTooltipItem(
                  _dataLabel(rod.toY),
                  TextStyle(
                    color: RentEasyTheme.neutralInk,
                    fontSize: data.labels.length >= 10 ? 7 : 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        touchCallback: (event, response) {
          if (event is! FlTapUpEvent) return;
          onPointTap(response?.spot?.touchedBarGroupIndex);
        },
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) =>
            const FlLine(color: RentEasyTheme.outline, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          axisNameWidget: const SizedBox.shrink(),
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            interval: interval,
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              child: Text(
                _compactAxis(value),
                style: const TextStyle(fontSize: 9, color: RentEasyTheme.muted),
              ),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            interval: math.max(1, (data.labels.length / 12).ceil()).toDouble(),
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= data.labels.length) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                child: Text(
                  data.labels[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: xAxisFontSize,
                    color: RentEasyTheme.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      barGroups: [
        for (var index = 0; index < data.labels.length; index++)
          BarChartGroupData(
            x: index,
            barsSpace: 4,
            showingTooltipIndicators: [
              for (var rodIndex = 0; rodIndex < seriesCount; rodIndex++)
                if (_barValue(index, seriesIndices[rodIndex]) > 0) rodIndex,
            ],
            barRods: [
              for (
                var visibleIndex = 0;
                visibleIndex < seriesCount;
                visibleIndex++
              )
                BarChartRodData(
                  toY: _barValue(index, seriesIndices[visibleIndex]),
                  width: _barWidth(data.labels.length, seriesCount),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                  color: _rodColor(index, seriesIndices[visibleIndex]),
                ),
            ],
          ),
      ],
    );
  }

  double _barValue(int labelIndex, int seriesIndex) {
    if (data.type == ReportChartType.bar) {
      return labelIndex < data.series.first.values.length
          ? data.series.first.values[labelIndex]
          : 0;
    }
    final series = data.series[seriesIndex];
    return labelIndex < series.values.length ? series.values[labelIndex] : 0;
  }

  Color _rodColor(int labelIndex, int seriesIndex) {
    if (data.mutedIndices.contains(labelIndex)) {
      return RentEasyTheme.neutralContainer;
    }
    if (data.type == ReportChartType.groupedBar) {
      return _seriesColor(seriesIndex);
    }
    return data.selectedIndex != null && labelIndex != data.selectedIndex
        ? _blue.withValues(alpha: 0.3)
        : _blue;
  }

  List<int> get _visibleSeriesIndices {
    if (data.type != ReportChartType.groupedBar) {
      return List.generate(data.series.length, (index) => index);
    }
    return List.generate(data.series.length, (index) => index);
  }

  Color _seriesColor(int index) =>
      data.series[index].name.toLowerCase().contains('maintenance')
      ? _orange
      : _blue;

  double _barWidth(int count, int seriesCount) {
    final width = count <= 7 ? 22.0 : 14.0;
    return width / seriesCount;
  }

  double _valueAt(int index, [int seriesIndex = 0]) =>
      data.series.isEmpty ||
          seriesIndex >= data.series.length ||
          index >= data.series[seriesIndex].values.length
      ? 0
      : data.series[seriesIndex].values[index];

  List<int> _tooltipSeriesIndices(int pointIndex, List<int> seriesIndices) {
    final isDailyTotalComparison =
        data.id == 'revenue-maintenance' &&
        data.labels.length == 2 &&
        data.labels[0] == 'Total revenue' &&
        data.labels[1] == 'Total maintenance';
    if (!isDailyTotalComparison) return seriesIndices;

    final positiveSeries = seriesIndices
        .where((index) => _valueAt(pointIndex, index) > 0)
        .toList(growable: false);
    return positiveSeries.isEmpty ? seriesIndices : positiveSeries;
  }

  static double _niceInterval(double value) {
    if (value <= 0) return 1;
    final magnitude = math
        .pow(10, (math.log(value) / math.ln10).floor())
        .toDouble();
    final normalized = value / magnitude;
    final factor = normalized <= 1
        ? 1
        : normalized <= 2
        ? 2
        : normalized <= 5
        ? 5
        : 10;
    return factor * magnitude;
  }

  static String _compactAxis(double amount) => amount >= 1000
      ? '${(amount / 1000).toStringAsFixed(amount % 1000 == 0 ? 0 : 1)}k'
      : amount.toStringAsFixed(0);

  static String _dataLabel(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}m';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(amount % 1000 == 0 ? 0 : 1)}k';
    }
    return amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
  }
}

class _HorizontalBarList extends StatelessWidget {
  const _HorizontalBarList({
    required this.data,
    required this.activePointIndex,
    required this.onPointTap,
  });

  final ReportChartData data;
  final int? activePointIndex;
  final ValueChanged<int?> onPointTap;

  @override
  Widget build(BuildContext context) {
    final values = data.series.first.values;
    final maxValue = values.fold<double>(0, math.max);
    final totalValue = values.fold<double>(0, (sum, value) => sum + value);
    final isCategoryChart = data.id == 'revenue-category';
    return Column(
      children: [
        for (var index = 0; index < data.labels.length; index++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: InkWell(
              key: Key('report-horizontal-row-${data.id}-$index'),
              borderRadius: BorderRadius.circular(6),
              onTap: () => onPointTap(activePointIndex == index ? null : index),
              child: Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(
                      data.labels[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        minHeight: 10,
                        value: maxValue <= 0
                            ? 0
                            : (values[index] / maxValue).clamp(0, 1),
                        backgroundColor: RentEasyTheme.fieldFill,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          data.useSelectedHighlight &&
                                  !data.highlightedLabels.contains(
                                    data.labels[index],
                                  )
                              ? RentEasyTheme.outline
                              : data.id == 'outstanding-age'
                              ? (index == 2
                                    ? RentEasyTheme.error
                                    : index == 1
                                    ? RentEasyTheme.onWarningContainer
                                    : RentEasyTheme.primary)
                              : RentEasyTheme.primary,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    // Category rows include both the full RM amount and its
                    // share. Reserve enough room so common values such as
                    // "RM 390.00 - 100%" do not get ellipsized on phones.
                    width: isCategoryChart ? 132 : 92,
                    child: Text(
                      isCategoryChart && totalValue > 0
                          ? 'RM ${_TooltipValue._formatMoney(values[index])} - ${(values[index] / totalValue * 100).round()}%'
                          : 'RM ${_TooltipValue._formatMoney(values[index])}',
                      maxLines: isCategoryChart ? 2 : 1,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

class _TooltipValue extends StatelessWidget {
  const _TooltipValue({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: RentEasyTheme.neutralContainer,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      '$label: RM ${_formatMoney(value)}',
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );

  static String _formatMoney(double value) {
    final fixed = value.toStringAsFixed(2).split('.');
    final groupedInteger = fixed.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '$groupedInteger.${fixed.last}';
  }
}
