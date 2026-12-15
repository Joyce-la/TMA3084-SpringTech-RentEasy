import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/providers/assistant_provider.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/invoice_provider.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/providers/report_provider.dart';
import 'package:src/screens/ai_assistant/ai_assistant_screen.dart';
import 'package:src/screens/reports/report_dashboard_screen.dart';
import 'package:src/screens/reports/reports_module_screen.dart';

import 'report_data_fixtures.dart';

Widget _wrapReports(Widget child) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AssistantProvider()),
    ChangeNotifierProvider(create: (_) => FleetProvider()),
    ChangeNotifierProvider(create: (_) => InvoiceProvider()),
    ChangeNotifierProvider(create: (_) => MaintenanceProvider()),
    ChangeNotifierProvider(
      create: (_) => ReportProvider(initialRecords: reportFixture()),
    ),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets('Reports screen switches tabs and opens its AI assistant', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapReports(const ReportsModuleScreen()));

    expect(find.text('Maintenance'), findsWidgets);
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Reports'), findsWidgets);
    expect(find.byType(ReportDashboardScreen), findsOneWidget);

    await tester.tap(find.byTooltip('AI assistant'));
    await tester.pumpAndSettle();
    expect(find.byType(AiAssistantScreen), findsOneWidget);
    expect(find.text('AI Assistant'), findsOneWidget);
  });

  testWidgets(
    'report modes, year picker, category filter and calculation help work',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapReports(const ReportDashboardScreen()));

      await tester.tap(find.byKey(const Key('report-mode-yearly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('report-year-dialog')), findsNothing);
      await tester.tap(find.byKey(const Key('report-date-picker')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('report-year-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('report-year-2025')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-period-picker-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('2025'), findsWidgets);

      await tester.tap(find.byKey(const Key('report-category-filter')));
      await tester.pumpAndSettle();
      expect(find.text('Vehicle categories'), findsOneWidget);
      await tester.tap(find.widgetWithText(CheckboxListTile, 'All categories'));
      await tester.pump();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Compact'));
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Compact'), findsWidgets);

      await tester.tap(find.byKey(const Key('report-calculation-info')));
      await tester.pumpAndSettle();
      expect(find.text('How this is calculated'), findsOneWidget);
      expect(
        find.textContaining('refundable deposits are excluded.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('KPI card opens the matching full-screen record list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrapReports(const ReportDashboardScreen()));
    await tester.tap(find.text('Total rentals'));
    await tester.pumpAndSettle();

    expect(find.text('Rental details'), findsOneWidget);
    expect(
      find.textContaining('Counts rental bookings by pickup date'),
      findsOneWidget,
    );
    expect(find.text('Records'), findsOneWidget);
    expect(find.textContaining('rentals'), findsWidgets);
  });

  testWidgets(
    'monthly picker and export options can be cancelled or selected',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapReports(const ReportDashboardScreen()));

      await tester.tap(find.byKey(const Key('report-date-picker')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('report-month-year-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('report-previous-year')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-month-4')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-period-picker-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('April 2025'), findsOneWidget);

      await tester.tap(find.byKey(const Key('report-export-control')));
      await tester.pumpAndSettle();
      expect(find.text('Export report'), findsOneWidget);
      await tester.tap(find.text('Excel workbook'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Export report'), findsNothing);
    },
  );
}
