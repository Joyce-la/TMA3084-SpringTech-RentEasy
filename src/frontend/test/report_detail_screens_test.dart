import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/models/report_data.dart';
import 'package:src/providers/report_provider.dart';
import 'package:src/screens/reports/report_kpi_detail_screen.dart';
import 'package:src/screens/reports/revenue_payment_detail_screen.dart';
import 'package:src/widgets/report_record_card.dart';

import 'report_data_fixtures.dart';

ReportProvider _provider() {
  final provider = ReportProvider(
    initialRecords: reportFixture(),
    initialDate: DateTime(2026, 11, 1),
  );
  provider.setPeriod(ReportPeriod.yearly);
  return provider;
}

ReportRecordDetail _recordOf(ReportDashboardData data, String type) =>
    data.details.firstWhere((record) => record.recordType == type);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('report record cards render business fields and status badges', (
    tester,
  ) async {
    final provider = _provider();
    addTearDown(provider.dispose);
    final records = provider.dashboard.details
        .where(
          (record) => const {
            'Rental',
            'Recognized revenue',
            'Outstanding balance',
            'Maintenance cost',
          }.contains(record.recordType),
        )
        .toList();
    expect(records.map((record) => record.recordType).toSet(), {
      'Rental',
      'Recognized revenue',
      'Outstanding balance',
      'Maintenance cost',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (final record in records)
                  ReportRecordCard(
                    record: record,
                    recordType: record.recordType,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ReportRecordCard), findsNWidgets(records.length));
    expect(find.text('Aisha Rahman'), findsWidgets);
    expect(find.text('Completed'), findsWidgets);
  });

  testWidgets('tapping a revenue card opens payment details with receipt', (
    tester,
  ) async {
    final provider = _provider();
    addTearDown(provider.dispose);
    final revenue = _recordOf(provider.dashboard, 'Recognized revenue');

    await tester.pumpWidget(
      ChangeNotifierProvider<ReportProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: ReportRecordCard(
              record: revenue,
              recordType: 'Recognized revenue',
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(ReportRecordCard));
    await tester.pumpAndSettle();

    expect(find.byType(PaymentDetailScreen), findsOneWidget);
    expect(find.text('Payment Details'), findsOneWidget);
    expect(find.text(revenue.reference), findsOneWidget);
    expect(find.text('Transaction information'), findsOneWidget);
  });

  testWidgets('payment details show a safe missing-record state', (
    tester,
  ) async {
    final provider = _provider();
    addTearDown(provider.dispose);
    final missingPayment = ReportRecordDetail(
      date: DateTime(2026, 11, 1),
      reference: 'RCT-MISSING',
      vehiclePlate: 'ABC 123',
      vehicleModel: 'City',
      vehicleCategory: 'Compact',
      recordType: 'Recognized revenue',
      description: 'Received rent and fees',
      amount: 100,
      databaseId: 999999,
      fields: [ReportRecordField(label: 'Customer', value: 'Test customer')],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ReportProvider>.value(
        value: provider,
        child: MaterialApp(home: PaymentDetailScreen(record: missingPayment)),
      ),
    );

    expect(find.text('The payment record could not be found.'), findsOneWidget);
    expect(find.text('Payment Details'), findsOneWidget);
  });

  testWidgets('KPI details search and filter all report record types', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = _provider();
    addTearDown(provider.dispose);
    final data = provider.dashboard;
    const types = [
      ('Rental', 'Rental details', '5 rentals'),
      ('Recognized revenue', 'Received revenue', 'RM 1,400'),
      ('Outstanding balance', 'Outstanding invoices', 'RM 990'),
      ('Maintenance cost', 'Maintenance costs', 'RM 450'),
    ];

    for (final (type, title, total) in types) {
      await tester.pumpWidget(
        MaterialApp(
          home: ReportKpiDetailScreen(
            data: data,
            title: title,
            recordType: type,
            summaryValue: total,
            emptyMessage: 'No records for this period.',
          ),
        ),
      );
      expect(find.text(title), findsOneWidget);
      expect(find.text(total), findsOneWidget);
      expect(find.byKey(const Key('report-detail-search')), findsOneWidget);
      expect(find.byKey(const Key('report-detail-filters')), findsOneWidget);
      expect(find.byType(ReportRecordCard), findsWidgets);

      final record = _recordOf(data, type);
      await tester.enterText(
        find.byKey(const Key('report-detail-search')),
        record.reference,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Showing '), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Showing '), findsNothing);
    }
  });

  testWidgets(
    'KPI details show an empty state for an unsupported record type',
    (tester) async {
      final provider = _provider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: ReportKpiDetailScreen(
            data: provider.dashboard,
            title: 'Other details',
            recordType: 'Other',
            summaryValue: '0',
            emptyMessage: 'No other records.',
          ),
        ),
      );

      expect(find.text('No other records.'), findsOneWidget);
      expect(find.text('Search records'), findsOneWidget);
    },
  );
}
