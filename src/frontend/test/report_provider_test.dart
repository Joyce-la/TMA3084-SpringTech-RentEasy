import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:src/models/report_data.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/invoice_provider.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/providers/report_provider.dart';

ReportProvider _createProvider({DateTime? date}) => ReportProvider(
  fleetProvider: FleetProvider(),
  invoiceProvider: InvoiceProvider(),
  maintenanceProvider: MaintenanceProvider(),
  initialDate: date ?? DateTime(2026, 11, 1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReportProvider', () {
    test('builds all four charts with mode-specific period labels', () {
      final provider = _createProvider();
      addTearDown(provider.dispose);

      expect(provider.period, ReportPeriod.monthly);
      expect(provider.periodLabel, 'November 2026');
      expect(provider.dashboard.revenueByPeriod.labels, [
        'W1',
        'W2',
        'W3',
        'W4',
        'W5',
      ]);
      expect(provider.dashboard.revenueVsMaintenance.labels, hasLength(5));
      expect(provider.dashboard.outstandingByAge.labels, [
        '0-7 days',
        '8-30 days',
        '30+ days',
      ]);
      expect(provider.dashboard.revenueByCategory.labels, contains('Compact'));

      provider.setPeriod(ReportPeriod.daily);
      expect(provider.dashboard.revenueByPeriod.labels, [
        '06:00',
        '09:00',
        '12:00',
        '15:00',
        '18:00',
        '21:00',
      ]);
      expect(provider.dashboard.revenueVsMaintenance.labels, [
        'Total revenue',
        'Total maintenance',
      ]);

      provider.setPeriod(ReportPeriod.yearly);
      expect(provider.dashboard.revenueByPeriod.labels, hasLength(12));
      expect(provider.dashboard.revenueByPeriod.labels.first, 'Jan');
      expect(provider.dashboard.revenueByPeriod.labels.last, 'Dec');
    });

    test('normalizes period dates and navigates forward and backward', () {
      final provider = _createProvider(date: DateTime(2026, 11, 19, 15));
      addTearDown(provider.dispose);

      expect(provider.selectedDate, DateTime(2026, 11, 19));
      provider.setPeriod(ReportPeriod.daily);
      expect(provider.selectedDate, DateTime(2026, 11, 19));
      provider.setSelectedDate(DateTime(2026, 11, 19, 22));
      expect(provider.selectedDate, DateTime(2026, 11, 19));
      provider.movePeriod(-1);
      expect(provider.selectedDate, DateTime(2026, 11, 18));

      provider.setPeriod(ReportPeriod.monthly);
      provider.movePeriod(-1);
      expect(provider.selectedDate, DateTime(2026, 10, 1));
      provider.setPeriod(ReportPeriod.yearly);
      provider.movePeriod(1);
      expect(provider.selectedDate, DateTime(2027));
    });

    test('filters categories and resets active chart tooltips', () {
      final provider = _createProvider();
      addTearDown(provider.dispose);

      expect(provider.allCategoriesSelected, isTrue);
      expect(
        provider.categories,
        containsAll(['Compact', 'Hatchback', 'SUV', 'Sedan']),
      );
      provider.toggleTooltip('revenue', 1);
      expect(provider.activeChartId, 'revenue');
      expect(provider.activePointIndex, 1);

      provider.setSelectedCategories(['Compact']);
      expect(provider.allCategoriesSelected, isFalse);
      expect(provider.selectedCategories, ['Compact']);
      expect(provider.activeChartId, isNull);
      expect(provider.dashboard.selectedCategories, ['Compact']);

      provider.setSelectedCategories(['not a vehicle category']);
      expect(provider.selectedCategories, isEmpty);
      expect(provider.dashboard.categoryLabel, 'No categories selected');
      provider.selectAllCategories();
      expect(provider.allCategoriesSelected, isTrue);
    });

    test('clears chart selection on outside tap and source updates', () {
      final provider = _createProvider();
      addTearDown(provider.dispose);

      provider.toggleTooltip('revenue', 2);
      provider.clearTooltip();
      expect(provider.activeChartId, isNull);
      expect(provider.activePointIndex, isNull);

      provider.toggleTooltip('revenue', 2);
      provider.fleetProvider.setSearchQuery('Toyota');
      expect(provider.activeChartId, isNull);
      expect(provider.activePointIndex, isNull);
    });

    test('resolves detail records by internal relationship keys', () {
      final provider = _createProvider();
      addTearDown(provider.dispose);
      provider.setPeriod(ReportPeriod.yearly);

      final details = provider.dashboard.details;
      expect(details, isNotEmpty);
      for (final detail in details) {
        expect(provider.findUnderlyingRecord(detail), isNotNull);
      }
      expect(
        provider.findUnderlyingRecord(
          ReportRecordDetail(
            date: DateTime(2026),
            reference: 'unknown',
            vehiclePlate: '',
            vehicleModel: '',
            vehicleCategory: '',
            recordType: 'unknown',
            description: '',
            amount: 0,
            databaseId: 1,
          ),
        ),
        isNull,
      );
    });

    test(
      'builds Excel bytes and rejects PDF exports without chart images',
      () async {
        final provider = _createProvider();
        addTearDown(provider.dispose);

        expect(provider.buildExcelBytes(), isNotEmpty);
        await expectLater(
          provider.buildPdfBytes(chartImages: const {}),
          throwsA(isA<ArgumentError>()),
        );
      },
    );

    test('builds a PDF using an image for each existing chart', () async {
      final provider = _createProvider();
      addTearDown(provider.dispose);
      final data = provider.dashboard;
      // A valid 1x1 PNG keeps this a fast export-service test; production
      // exports pass high-resolution captures of these same chart widgets.
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        const ui.Rect.fromLTWH(0, 0, 1, 1),
        ui.Paint()..color = const ui.Color(0xFF0000FF),
      );
      final image = await recorder.endRecording().toImage(1, 1);
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      image.dispose();
      final images = {
        data.revenueByPeriod.id: png,
        data.revenueVsMaintenance.id: png,
        data.outstandingByAge.id: png,
        data.revenueByCategory.id: png,
      };

      final bytes = await provider.buildPdfBytes(chartImages: images);

      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });
}
