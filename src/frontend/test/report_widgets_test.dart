import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:src/models/report_data.dart';
import 'package:src/widgets/report_chart.dart';
import 'package:src/widgets/report_summary_card.dart';

void main() {
  testWidgets('ReportSummaryCard displays its label and value', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: ReportSummaryCard(
              title: 'Total revenue',
              value: 'RM 1,400.00',
              comparison: '+2% vs Oct',
              comparisonColor: Color(0xFF2D7C58),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Total revenue'), findsOneWidget);
    expect(find.text('RM 1,400.00'), findsOneWidget);
    expect(find.text('+2% vs Oct'), findsOneWidget);
  });

  testWidgets('ReportChart draws bars and selects a group on touch', (
    tester,
  ) async {
    const chart = ReportChartData(
      id: 'revenue-test',
      title: 'Revenue trend',
      type: ReportChartType.bar,
      labels: ['W1', 'W2'],
      series: [
        ReportSeries(name: 'Revenue', values: [600, 1200]),
      ],
    );
    int? activeIndex;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ReportChart(
              data: chart,
              activePointIndex: activeIndex,
              onPointTap: (index) => setState(() => activeIndex = index),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(BarChart), findsOneWidget);
    final rect = tester.getRect(
      find.byKey(const Key('report-fl-chart-revenue-test')),
    );
    await tester.tapAt(
      Offset(rect.left + rect.width * .75, rect.top + rect.height * .6),
    );
    await tester.pumpAndSettle();

    expect(activeIndex, 1);
  });

  testWidgets('Outstanding by age keeps all zero-value age bands visible', (
    tester,
  ) async {
    const chart = ReportChartData(
      id: 'outstanding-age',
      title: 'Outstanding by age',
      type: ReportChartType.horizontalBar,
      labels: ['0-7 days', '8-30 days', '30+ days'],
      series: [
        ReportSeries(name: 'Outstanding', values: [0, 0, 0]),
      ],
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReportChart(
            data: chart,
            activePointIndex: null,
            onPointTap: _noop,
          ),
        ),
      ),
    );
    expect(
      find.byKey(const Key('report-horizontal-row-outstanding-age-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('report-horizontal-row-outstanding-age-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('report-horizontal-row-outstanding-age-2')),
      findsOneWidget,
    );
    expect(find.text('RM 0.00'), findsNWidgets(3));
  });

  testWidgets('Revenue by category keeps amount and percentage readable', (
    tester,
  ) async {
    const chart = ReportChartData(
      id: 'revenue-category',
      title: 'Revenue by category',
      type: ReportChartType.horizontalBar,
      labels: ['Sedan', 'Hatchback'],
      series: [
        ReportSeries(name: 'Revenue', values: [390, 0]),
      ],
      useSelectedHighlight: true,
      highlightedLabels: {'Sedan', 'Hatchback'},
    );
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportChart(
            data: chart,
            activePointIndex: null,
            onPointTap: _noop,
          ),
        ),
      ),
    );

    final valueFinder = find.text('RM 390.00 - 100%');
    expect(valueFinder, findsOneWidget);
    expect(tester.widget<Text>(valueFinder).maxLines, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Grouped report chart shows the no-data state when both series are zero',
    (tester) async {
      const chart = ReportChartData(
        id: 'daily-revenue-maintenance',
        title: 'Revenue vs maintenance',
        type: ReportChartType.groupedBar,
        labels: ['Total revenue', 'Total maintenance'],
        series: [
          ReportSeries(name: 'Revenue', values: [0, 0]),
          ReportSeries(name: 'Maintenance cost', values: [0, 0]),
        ],
        valueAxisLabel: 'RM',
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReportChart(
              data: chart,
              activePointIndex: null,
              onPointTap: _noop,
            ),
          ),
        ),
      );

      expect(find.byType(BarChart), findsNothing);
      expect(find.text('Revenue'), findsNothing);
      expect(find.text('Maintenance cost'), findsNothing);
      expect(find.text('No data for this report period.'), findsOneWidget);
    },
  );
}

void _noop(int? _) {}
