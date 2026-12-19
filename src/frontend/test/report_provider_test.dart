import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:src/models/report_data.dart';
import 'package:src/models/vehicle.dart' show vehicleCategoryOptions;
import 'package:src/providers/report_provider.dart';

import 'report_data_fixtures.dart';

ReportProvider _createProvider({DateTime? date}) => ReportProvider(
  initialRecords: reportFixture(),
  initialDate: date ?? DateTime(2026, 11, 1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReportProvider', () {
    test('uses Fleet vehicle categories even when some have no records', () {
      final provider = ReportProvider(initialRecords: const {});
      addTearDown(provider.dispose);

      expect(provider.categories, vehicleCategoryOptions);
    });

    test('calculates dashboard totals from backend-shaped records', () {
      final provider = ReportProvider(
        initialDate: DateTime(2026, 11, 1),
        initialRecords: {
          'Vehicle': [
            {
              'vehicleId': 1,
              'plateNo': 'ABC 123',
              'model': 'City',
              'category': 'Compact',
            },
          ],
          'Rental': [
            {
              'rentalId': 1,
              'vehicleId': 1,
              'customerName': 'Test customer',
              'pickupDateTime': '2026-11-01T09:00:00',
              'returnDateTime': '2026-11-02T09:00:00',
              'rentalTotal': '500.00',
              'status': 'completed',
            },
          ],
          'Invoice': [
            {
              'invoiceId': 1,
              'rentalId': 1,
              'invoiceNo': 'INV-1',
              'rentalTotal': '500.00',
              'depositAmount': '100.00',
              'totalAmount': '600.00',
              'paidAmount': '400.00',
              'paymentStatus': 'partially_paid',
              'issueDate': '2026-11-01T09:00:00',
            },
          ],
          'Payment': [
            {
              'paymentId': 1,
              'invoiceId': 1,
              'depositId': null,
              'paymentType': 'rental',
              'paymentAmount': '400.00',
              'paymentMethod': 'cash',
              'paymentDateTime': '2026-11-01T12:00:00',
              'receiptNumber': 'RCT-1',
            },
          ],
          'Maintenance': [
            {
              'maintenanceId': 1,
              'vehicleId': 1,
              'serviceCategory': 'Repair',
              'serviceType': 'Brake inspection',
              'startDate': '2026-11-01T00:00:00',
              'endDate': '2026-11-01T00:00:00',
              'completedDate': '2026-11-01T00:00:00',
              'serviceStatus': 'done',
              'cost': '200.00',
              'workshop': 'Test workshop',
              'description': '',
            },
          ],
        },
      );
      addTearDown(provider.dispose);

      expect(provider.dashboard.summary.totalRentals, 1);
      expect(provider.dashboard.summary.totalRevenue, 400);
      expect(provider.dashboard.summary.outstandingPayments, 100);
      expect(provider.dashboard.summary.maintenanceCost, 200);
      final categoryChart = provider.dashboard.revenueByCategory;
      final categoryValues = categoryChart.series.single.values;
      expect(categoryChart.labels.length, provider.categories.length);
      expect(categoryValues.first, 400);
      expect(categoryValues.skip(1), everyElement(0));
    });

    test('resolves report relationships when MySQL IDs arrive as strings', () {
      final records = reportFixture();
      const idFields = {
        'Vehicle': ['vehicleId'],
        'Rental': ['rentalId', 'vehicleId'],
        'Invoice': ['invoiceId', 'rentalId'],
        'Payment': ['paymentId', 'invoiceId'],
        'Maintenance': ['maintenanceId', 'vehicleId'],
      };
      for (final entry in idFields.entries) {
        for (final record in records[entry.key] ?? const []) {
          for (final field in entry.value) {
            final id = record[field];
            if (id != null) record[field] = id.toString();
          }
        }
      }

      final provider = ReportProvider(
        initialDate: DateTime(2026, 12),
        initialRecords: records,
      )..setPeriod(ReportPeriod.yearly);
      addTearDown(provider.dispose);

      expect(provider.dashboard.summary.totalRentals, greaterThan(0));
      expect(provider.dashboard.summary.totalRevenue, greaterThan(0));
      expect(provider.dashboard.summary.maintenanceCost, greaterThan(0));
      expect(
        provider.dashboard.details,
        isNotEmpty,
        reason:
            'String IDs must still resolve vehicle, rental and invoice joins.',
      );
    });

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

    test('clears chart selection on outside tap and period changes', () {
      final provider = _createProvider();
      addTearDown(provider.dispose);

      provider.toggleTooltip('revenue', 2);
      provider.clearTooltip();
      expect(provider.activeChartId, isNull);
      expect(provider.activePointIndex, isNull);

      provider.toggleTooltip('revenue', 2);
      provider.setPeriod(ReportPeriod.daily);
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
