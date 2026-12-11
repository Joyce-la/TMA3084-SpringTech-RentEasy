import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/report_data.dart';
import 'report_export_data.dart';

class ReportPdfExportService {
  static const _navy = PdfColor.fromInt(0xFF071957);
  static const _blue = PdfColor.fromInt(0xFF2D7DD2);
  static const _orange = PdfColor.fromInt(0xFFF2673A);
  static const _green = PdfColor.fromInt(0xFF2E8B57);
  static const _red = PdfColor.fromInt(0xFFC62828);

  Future<Uint8List> build(
    ReportDashboardData dashboard, {
    required Map<String, Uint8List> chartImages,
  }) async {
    final exportedAt = DateTime.now();
    final data = ReportExportData(dashboard: dashboard);
    final missingImages = data.charts
        .map((chart) => chart.id)
        .where((id) => !chartImages.containsKey(id))
        .toList(growable: false);
    if (missingImages.isNotEmpty) {
      throw ArgumentError(
        'Missing Flutter chart images: ${missingImages.join(', ')}',
      );
    }
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/roboto-regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/roboto-bold.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(30),
        header: (_) => _runningHeader(dashboard),
        footer: _footer,
        build: (_) => [
          _reportHeader(dashboard, exportedAt),
          pw.SizedBox(height: 24),
          _sectionTitle('Executive summary'),
          pw.SizedBox(height: 12),
          _kpiCards(dashboard.summary),
          pw.SizedBox(height: 20),
          _sectionTitle('Reporting filters'),
          pw.SizedBox(height: 8),
          pw.Text(
            'Period: ${dashboard.period.label} - ${dashboard.periodLabel}',
            style: const pw.TextStyle(fontSize: 13),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Vehicle categories: ${dashboard.categoryLabel}',
            style: const pw.TextStyle(fontSize: 13),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Revenue includes qualifying rent and fee payments; refundable deposits are excluded. '
            'Maintenance cost includes completed records only.',
            style: const pw.TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
    for (final chart in data.charts) {
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 22),
          build: (_) => _chartPanel(chart, chartImages[chart.id]!),
        ),
      );
    }
    for (final section in _detailSections(data)) {
      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(28),
          header: (_) => _runningHeader(dashboard),
          footer: _footer,
          build: (_) => [
            _sectionTitle(section.title),
            pw.SizedBox(height: 5),
            pw.Text(
              section.description,
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.SizedBox(height: 10),
            if (section.rows.isEmpty)
              _empty('No records for the selected period and categories.')
            else
              _table(section.headers, section.rows),
            if (section.totalLabel != null) ...[
              pw.SizedBox(height: 10),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  '${section.totalLabel}: ${section.totalValue}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      );
    }
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(34),
        header: (_) => _runningHeader(dashboard),
        footer: _footer,
        build: (_) => [
          _sectionTitle('Calculation notes'),
          pw.SizedBox(height: 12),
          ..._calculationNotes.map(
            (note) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Text(note, style: const pw.TextStyle(fontSize: 11)),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Report period: ${dashboard.period.label} | ${dashboard.periodLabel}',
          ),
          pw.Text('Vehicle categories: ${dashboard.categoryLabel}'),
          pw.Text('Generated: ${_dateTime(exportedAt)} (Malaysia time, UTC+8)'),
        ],
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  pw.Widget _reportHeader(
    ReportDashboardData data,
    DateTime exportedAt,
  ) => pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(18),
    decoration: const pw.BoxDecoration(color: _navy),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'RentEasy',
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 22,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'BUSINESS PERFORMANCE REPORT',
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 7),
        pw.Text(
          '${data.period.label} | ${data.periodLabel}    |    Categories: ${data.categoryLabel}',
          style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Generated ${_dateTime(exportedAt)} (Malaysia time, UTC+8)    |    INTERNAL MANAGEMENT REPORT',
          style: const pw.TextStyle(color: PdfColors.blueGrey100, fontSize: 8),
        ),
      ],
    ),
  );

  pw.Widget _runningHeader(ReportDashboardData data) => pw.Container(
    alignment: pw.Alignment.centerRight,
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Text(
      'RentEasy  |  ${data.period.label} report | ${data.periodLabel}',
      style: const pw.TextStyle(color: PdfColors.blueGrey700, fontSize: 8),
    ),
  );

  pw.Widget _footer(pw.Context context) => pw.Container(
    alignment: pw.Alignment.centerRight,
    margin: const pw.EdgeInsets.only(top: 8),
    child: pw.Text(
      'Page ${context.pageNumber} of ${context.pagesCount}',
      style: const pw.TextStyle(color: PdfColors.blueGrey700, fontSize: 8),
    ),
  );

  pw.Widget _sectionTitle(String text) => pw.Text(
    text,
    style: pw.TextStyle(
      color: _navy,
      fontSize: 16,
      fontWeight: pw.FontWeight.bold,
    ),
  );

  pw.Widget _kpiCards(ReportSummary summary) {
    final labels = [
      'Total Rentals',
      'Total Revenue',
      'Outstanding Payments',
      'Maintenance Cost',
    ];
    final values = [
      '${summary.totalRentals}',
      _money(summary.totalRevenue),
      _money(summary.outstandingPayments),
      _money(summary.maintenanceCost),
    ];
    const accents = [_blue, _green, _red, _orange];
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          if (index > 0) pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColors.blueGrey50,
                border: pw.Border.all(color: PdfColors.blueGrey200),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(9)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    labels[index],
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.blueGrey800,
                    ),
                  ),
                  pw.SizedBox(height: 9),
                  pw.Text(
                    values[index],
                    style: pw.TextStyle(
                      fontSize: 19,
                      fontWeight: pw.FontWeight.bold,
                      color: accents[index],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _chartPanel(ReportExportChart chart, Uint8List chartBytes) {
    final chartImage = pw.MemoryImage(chartBytes);
    return pw.Container(
      height: 540,
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.blueGrey200),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Expanded(
            child: pw.Center(
              child: pw.Image(chartImage, fit: pw.BoxFit.contain),
            ),
          ),
          if (chart.note != null) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              chart.note!,
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.blueGrey700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<_PdfSection> _detailSections(ReportExportData data) {
    final rentals = data.records('Rental');
    final revenues = data.records('Recognized revenue');
    final outstanding = data.records('Outstanding balance');
    final maintenance = data.records('Maintenance cost');
    return [
      _PdfSection(
        title: 'Rental details',
        description:
            'Matching rentals: ${rentals.length}. Rentals are grouped by pickup date.',
        headers: const [
          'Customer',
          'Vehicle model',
          'Plate',
          'Vehicle category',
          'Pickup date/time',
          'Return date/time',
          'Rental amount',
          'Status',
        ],
        rows: [
          for (final record in rentals)
            [
              _field(record, 'Customer'),
              record.vehicleModel,
              record.vehiclePlate,
              record.vehicleCategory,
              _field(record, 'Pickup date and time'),
              _field(record, 'Return date and time'),
              _field(record, 'Rental amount'),
              _field(record, 'Rental status'),
            ],
        ],
      ),
      _PdfSection(
        title: 'Revenue details',
        description:
            'Matching received payments: ${revenues.length}. Refundable deposits are excluded from report revenue.',
        headers: const [
          'Receipt number',
          'Customer',
          'Vehicle model',
          'Plate',
          'Vehicle category',
          'Payment date',
          'Payment method',
          'Payment type',
          'Payment amount',
          'Refundable deposit excluded',
          'Revenue included',
        ],
        rows: [
          for (final record in revenues)
            [
              _field(record, 'Receipt number'),
              _field(record, 'Customer'),
              record.vehicleModel,
              record.vehiclePlate,
              record.vehicleCategory,
              _field(record, 'Payment date'),
              _field(record, 'Payment method'),
              _field(record, 'Payment type'),
              _field(record, 'Payment amount'),
              _field(record, 'Refundable deposit excluded from revenue'),
              _field(record, 'Revenue included in this report'),
            ],
        ],
        totalLabel: 'Revenue included',
        totalValue: _money(data.dashboard.summary.totalRevenue),
      ),
      _PdfSection(
        title: 'Outstanding payment details',
        description:
            'Matching unpaid invoices: ${outstanding.length}. Refundable deposits are excluded from outstanding balances.',
        headers: const [
          'Invoice number',
          'Customer',
          'Vehicle model',
          'Plate',
          'Vehicle category',
          'Invoice date',
          'Rental amount',
          'Paid amount',
          'Outstanding balance',
          'Payment status',
        ],
        rows: [
          for (final record in outstanding)
            [
              _field(record, 'Invoice number'),
              _field(record, 'Customer'),
              record.vehicleModel,
              record.vehiclePlate,
              record.vehicleCategory,
              _field(record, 'Invoice date'),
              _field(record, 'Rental amount'),
              _field(record, 'Paid amount'),
              _field(record, 'Outstanding balance'),
              _field(record, 'Payment status'),
            ],
        ],
        totalLabel: 'Outstanding balance',
        totalValue: _money(data.dashboard.summary.outstandingPayments),
      ),
      _PdfSection(
        title: 'Maintenance details',
        description:
            'Completed maintenance records: ${maintenance.length}. Costs use completion date.',
        headers: const [
          'Vehicle model',
          'Plate',
          'Vehicle category',
          'Service category',
          'Service type',
          'Workshop',
          'Start date',
          'Completion date',
          'Cost',
          'Status',
        ],
        rows: [
          for (final record in maintenance)
            [
              record.vehicleModel,
              record.vehiclePlate,
              record.vehicleCategory,
              _field(record, 'Service category'),
              _field(record, 'Service type'),
              _field(record, 'Workshop'),
              _field(record, 'Service start date'),
              _field(record, 'Service completion date'),
              _field(record, 'Maintenance cost'),
              _field(record, 'Service status'),
            ],
        ],
        totalLabel: 'Maintenance cost',
        totalValue: _money(data.dashboard.summary.maintenanceCost),
      ),
    ];
  }

  pw.Widget _table(List<String> headers, List<List<String>> rows) {
    final widths = List<double>.filled(headers.length, 1);
    if (headers.length > 7) {
      widths[0] = 1.35;
      for (var index = 1; index < headers.length; index++) {
        widths[index] = index == 1 ? 1.4 : 1;
      }
    }
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.blueGrey200, width: .4),
      columnWidths: {
        for (var index = 0; index < widths.length; index++)
          index: pw.FlexColumnWidth(widths[index]),
      },
      children: [
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: _navy),
          children: [
            for (final header in headers)
              _cell(header, white: true, bold: true),
          ],
        ),
        for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
          pw.TableRow(
            decoration: rowIndex.isOdd
                ? const pw.BoxDecoration(color: PdfColors.blueGrey50)
                : null,
            children: [for (final value in rows[rowIndex]) _cell(value)],
          ),
      ],
    );
  }

  pw.Widget _cell(
    String value, {
    bool bold = false,
    bool white = false,
    double size = 9,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    child: pw.Text(
      value,
      style: pw.TextStyle(
        color: white ? PdfColors.white : PdfColors.blueGrey900,
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );

  pw.Widget _empty(String text) => pw.Container(
    height: 80,
    alignment: pw.Alignment.center,
    child: pw.Text(
      text,
      style: const pw.TextStyle(color: PdfColors.blueGrey700, fontSize: 13),
    ),
  );

  static String _field(ReportRecordDetail record, String label) =>
      record.fields
          .where((field) => field.label == label)
          .map((field) => field.value)
          .firstOrNull ??
      '';

  static String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';

  static DateTime _malaysiaTime(DateTime date) =>
      date.toUtc().add(const Duration(hours: 8));

  static String _dateTime(DateTime date) {
    final local = _malaysiaTime(date);
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '${_date(local)} $hour:$minute ${local.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String _date(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  static const _calculationNotes = [
    'Total Rentals: count of eligible rental bookings based on pickup date.',
    'Total Revenue: qualifying rent and fee payments by payment date; refundable deposits are excluded, including the deposit portion of mixed payments.',
    'Outstanding Payments: unpaid rental invoice balances by invoice issue date; refundable deposits are excluded and paid invoices are not included.',
    'Maintenance Cost: recorded cost of completed maintenance services by completion date. Scheduled and in-progress records are excluded.',
    'Revenue Trend: the dashboard revenue buckets are used directly: days for Daily, weeks for Monthly, and months for Yearly.',
    'Revenue vs Maintenance: Daily compares totals for the selected date; Monthly and Yearly compare matching period buckets. Maintenance includes completed records by completion date.',
    'Outstanding by Age: outstanding invoice balances are grouped using the dashboard age bands and invoice-date aging reference.',
    'Revenue by Category: qualifying revenue is grouped by vehicle category and shown with its share of filtered revenue.',
  ];
}

class _PdfSection {
  const _PdfSection({
    required this.title,
    required this.description,
    required this.headers,
    required this.rows,
    this.totalLabel,
    this.totalValue,
  });

  final String title;
  final String description;
  final List<String> headers;
  final List<List<String>> rows;
  final String? totalLabel;
  final String? totalValue;
}
