import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel_community/excel_community.dart';

import '../models/report_data.dart';
import 'report_export_data.dart';

class ReportExcelExportService {
  static const _navy = 'FF071957';
  static const _white = 'FFFFFFFF';
  static const _lightBlue = 'FFF1F3F8';
  static const _border = 'FFD5DCE5';

  Uint8List build(ReportDashboardData dashboard) {
    final exportedAt = DateTime.now();
    final export = ReportExportData(dashboard: dashboard);
    final workbook = Excel.createExcel();
    workbook.rename('Sheet1', 'Summary Dashboard');
    final summary = workbook['Summary Dashboard'];
    final rentals = workbook['Rental Details'];
    final revenue = workbook['Revenue Details'];
    final outstanding = workbook['Outstanding Payments'];
    final maintenance = workbook['Maintenance Details'];
    final notes = workbook['Calculation Notes'];

    _buildSummary(summary, dashboard, export, exportedAt);
    _buildRentals(rentals, export.records('Rental'));
    _buildRevenue(revenue, export.records('Recognized revenue'));
    _buildOutstanding(outstanding, export.records('Outstanding balance'));
    _buildMaintenance(maintenance, export.records('Maintenance cost'));
    _buildNotes(notes, dashboard, exportedAt);

    final bytes = workbook.encode();
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Could not generate the Excel workbook.');
    }
    return _suppressZeroChartLabels(Uint8List.fromList(bytes), export.charts);
  }

  void _buildSummary(
    Sheet sheet,
    ReportDashboardData dashboard,
    ReportExportData export,
    DateTime exportedAt,
  ) {
    sheet.setDefaultColumnWidth(14);
    sheet.setDefaultRowHeight(22);
    sheet.setColumnWidth(0, 32);
    for (var column = 1; column < 12; column++) {
      sheet.setColumnWidth(column, 14);
    }
    sheet.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('L1'));
    for (final row in [2, 3, 4]) {
      sheet.merge(
        CellIndex.indexByString('B$row'),
        CellIndex.indexByString('L$row'),
      );
      sheet.setRowHeight(row - 1, 25);
    }
    sheet.setRowHeight(0, 32);
    sheet.setRowHeight(5, 24);
    sheet.setRowHeight(6, 32);
    _write(sheet, 'A1', 'RentEasy | BUSINESS PERFORMANCE REPORT');
    _styleRange(sheet, 'A1:L1', _titleStyle());
    _write(sheet, 'A2', 'Reporting period');
    _write(sheet, 'B2', '${dashboard.period.label} | ${dashboard.periodLabel}');
    _write(sheet, 'A3', 'Vehicle categories');
    _write(sheet, 'B3', dashboard.categoryLabel);
    _write(sheet, 'A4', 'Generated (Malaysia time, UTC+8)');
    _write(sheet, 'B4', exportedAt);
    _styleRange(sheet, 'A2:A4', _labelStyle());
    _styleRange(sheet, 'B2:B4', _valueStyle());
    _formatDate(sheet, 'B4', dateTime: true);

    final metrics = [
      ('Total Rentals', dashboard.summary.totalRentals, false),
      ('Total Revenue', dashboard.summary.totalRevenue, true),
      ('Outstanding Payments', dashboard.summary.outstandingPayments, true),
      ('Maintenance Cost', dashboard.summary.maintenanceCost, true),
    ];
    for (var index = 0; index < metrics.length; index++) {
      final startColumn = index * 3;
      final endColumn = startColumn + 2;
      final start = _cellName(startColumn, 6);
      final end = _cellName(endColumn, 6);
      sheet.merge(CellIndex.indexByString(start), CellIndex.indexByString(end));
      _write(sheet, start, metrics[index].$1);
      _styleRange(sheet, '$start:$end', _labelStyle());
      final valueStart = _cellName(startColumn, 7);
      final valueEnd = _cellName(endColumn, 7);
      sheet.merge(
        CellIndex.indexByString(valueStart),
        CellIndex.indexByString(valueEnd),
      );
      _write(sheet, valueStart, metrics[index].$2);
      _styleRange(sheet, '$valueStart:$valueEnd', _kpiValueStyle());
      if (metrics[index].$3) _formatCurrency(sheet, valueStart);
    }

    final charts = export.charts;
    final sourceLocations = <_ChartSource>[];
    var sourceRow = 110;
    var sourceColumn = 0;
    for (final chart in charts) {
      final source = _writeChartSource(
        sheet,
        chart,
        startColumn: sourceColumn,
        startRow: sourceRow,
      );
      sourceLocations.add(source);
      sourceColumn += chart.series.length + 2;
    }
    final anchors = [
      ChartAnchor.at(column: 0, row: 10, width: 14, height: 18),
      ChartAnchor.at(column: 0, row: 30, width: 14, height: 18),
      ChartAnchor.at(column: 0, row: 50, width: 14, height: 18),
      ChartAnchor.at(column: 0, row: 70, width: 14, height: 18),
    ];
    for (var index = 0; index < charts.length; index++) {
      final chart = charts[index];
      final source = sourceLocations[index];
      final captionRow = 9 + index * 20;
      sheet.merge(
        CellIndex.indexByString('A$captionRow'),
        CellIndex.indexByString('N$captionRow'),
      );
      _write(sheet, 'A$captionRow', _axisCaption(chart));
      sheet.cell(CellIndex.indexByString('A$captionRow')).cellStyle = CellStyle(
        verticalAlign: VerticalAlign.Center,
        textWrapping: TextWrapping.WrapText,
        fontColorHex: ExcelColor.fromHexString('FF526174'),
        fontSize: 10,
      );
      sheet.setRowHeight(captionRow - 1, 24);
      if (source.rowCount == 0) {
        final start = _cellName(0, 11 + index * 20);
        _write(sheet, start, 'No data for the selected period and categories.');
        continue;
      }
      final chartTitle = _chartTitle(chart);
      final series = [
        for (
          var seriesIndex = 0;
          seriesIndex < chart.series.length;
          seriesIndex++
        )
          ChartSeries(
            name: _seriesName(chart.series[seriesIndex]),
            categoriesRange: source.categoryRange,
            valuesRange: source.valueRanges[seriesIndex],
            style: ChartSeriesStyle(
              fillColor: ExcelColor.fromHexString(
                _chartColor(chart, chart.series[seriesIndex]),
              ),
            ),
          ),
      ];
      sheet.addChart(
        ColumnChart(
          title: chartTitle,
          series: series,
          anchor: anchors[index],
          isVertical: chart.type != ReportChartType.horizontalBar,
          showLegend: chart.type == ReportChartType.groupedBar,
          dataLabels: const ChartDataLabels(
            value: true,
            labelPosition: 'outEnd',
          ),
        ),
      );
    }
    _write(sheet, 'A109', 'Chart data used on this dashboard');
    _styleRange(sheet, 'A109:N109', _sectionStyle());
    sheet.setPageOrientation(PageOrientation.landscape);
    sheet.setPaperSize(PaperSize.a4);
    sheet.fitToPages(width: 1, height: 0);
    sheet.pageMargins = PageMargins.narrow;
  }

  void _buildRentals(Sheet sheet, List<ReportRecordDetail> records) {
    _buildDetails(
      sheet,
      tableName: 'ReportRentals',
      headers: const [
        'Customer Name',
        'Vehicle Model',
        'Vehicle Plate Number',
        'Vehicle Category',
        'Pickup Date and Time',
        'Return Date and Time',
        'Rental Amount',
        'Rental Status',
      ],
      rows: [
        for (final record in records)
          [
            _fieldCell(record, 'Customer'),
            TextCellValue(record.vehicleModel),
            TextCellValue(record.vehiclePlate),
            TextCellValue(record.vehicleCategory),
            _dateFieldCell(record, 'Pickup date and time'),
            _dateFieldCell(record, 'Return date and time'),
            _numberFieldCell(record, 'Rental amount'),
            _textFieldCell(record, 'Rental status'),
          ],
      ],
      currencyColumns: const {6},
      dateColumns: const {4, 5},
      dateTimeColumns: const {4, 5},
      statusColumn: 7,
    );
  }

  void _buildRevenue(Sheet sheet, List<ReportRecordDetail> records) {
    _buildDetails(
      sheet,
      tableName: 'ReportRevenue',
      headers: const [
        'Receipt Number',
        'Customer Name',
        'Vehicle Model',
        'Vehicle Plate Number',
        'Vehicle Category',
        'Payment Date',
        'Payment Method',
        'Payment Type',
        'Payment Amount',
        'Refundable Deposit Excluded from Revenue',
        'Revenue Included in Report',
      ],
      rows: [
        for (final record in records)
          [
            _textFieldCell(record, 'Receipt number'),
            _textFieldCell(record, 'Customer'),
            TextCellValue(record.vehicleModel),
            TextCellValue(record.vehiclePlate),
            TextCellValue(record.vehicleCategory),
            _dateFieldCell(record, 'Payment date'),
            _textFieldCell(record, 'Payment method'),
            _textFieldCell(record, 'Payment type'),
            _numberFieldCell(record, 'Payment amount'),
            _numberFieldCell(
              record,
              'Refundable deposit excluded from revenue',
            ),
            _numberFieldCell(record, 'Revenue included in this report'),
          ],
      ],
      currencyColumns: const {8, 9, 10},
      dateColumns: const {5},
      dateTimeColumns: const {5},
    );
  }

  void _buildOutstanding(Sheet sheet, List<ReportRecordDetail> records) {
    _buildDetails(
      sheet,
      tableName: 'ReportOutstanding',
      headers: const [
        'Invoice Number',
        'Customer Name',
        'Vehicle Model',
        'Vehicle Plate Number',
        'Vehicle Category',
        'Invoice Date',
        'Rental Amount',
        'Paid Amount',
        'Outstanding Balance',
        'Payment Status',
      ],
      rows: [
        for (final record in records)
          [
            _textFieldCell(record, 'Invoice number'),
            _textFieldCell(record, 'Customer'),
            TextCellValue(record.vehicleModel),
            TextCellValue(record.vehiclePlate),
            TextCellValue(record.vehicleCategory),
            _dateFieldCell(record, 'Invoice date'),
            _numberFieldCell(record, 'Rental amount'),
            _numberFieldCell(record, 'Paid amount'),
            _numberFieldCell(record, 'Outstanding balance'),
            _textFieldCell(record, 'Payment status'),
          ],
      ],
      currencyColumns: const {6, 7, 8},
      dateColumns: const {5},
      dateTimeColumns: const {5},
      statusColumn: 9,
    );
  }

  void _buildMaintenance(Sheet sheet, List<ReportRecordDetail> records) {
    _buildDetails(
      sheet,
      tableName: 'ReportMaintenance',
      headers: const [
        'Vehicle Model',
        'Vehicle Plate Number',
        'Vehicle Category',
        'Service Category',
        'Service Type',
        'Workshop',
        'Service Start Date',
        'Service Completion Date',
        'Maintenance Cost',
        'Service Status',
      ],
      rows: [
        for (final record in records)
          [
            TextCellValue(record.vehicleModel),
            TextCellValue(record.vehiclePlate),
            TextCellValue(record.vehicleCategory),
            _textFieldCell(record, 'Service category'),
            _textFieldCell(record, 'Service type'),
            _textFieldCell(record, 'Workshop'),
            _dateFieldCell(record, 'Service start date'),
            _dateFieldCell(record, 'Service completion date'),
            _numberFieldCell(record, 'Maintenance cost'),
            _textFieldCell(record, 'Service status'),
          ],
      ],
      currencyColumns: const {8},
      dateColumns: const {6, 7},
      statusColumn: 9,
    );
  }

  void _buildDetails(
    Sheet sheet, {
    required String tableName,
    required List<String> headers,
    required List<List<CellValue>> rows,
    Set<int> currencyColumns = const {},
    Set<int> dateColumns = const {},
    Set<int> dateTimeColumns = const {},
    int? statusColumn,
  }) {
    sheet.setDefaultColumnWidth(19);
    sheet.setDefaultRowHeight(30);
    sheet.appendRow(headers.map(TextCellValue.new).toList());
    sheet.setRowHeight(0, 42);
    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      sheet.appendRow(rows[rowIndex]);
      for (var column = 0; column < headers.length; column++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(
            columnIndex: column,
            rowIndex: rowIndex + 1,
          ),
        );
        final background = rowIndex.isEven ? _white : _lightBlue;
        cell.cellStyle = CellStyle(
          backgroundColorHex: ExcelColor.fromHexString(background),
          verticalAlign: VerticalAlign.Center,
          textWrapping: TextWrapping.WrapText,
          bottomBorder: Border(
            borderStyle: BorderStyle.Thin,
            borderColorHex: ExcelColor.fromHexString(_border),
          ),
        );
      }
    }
    for (var column = 0; column < headers.length; column++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0),
      );
      cell.cellStyle = _headerStyle();
      sheet.setColumnWidth(column, _columnWidth(headers[column]));
    }
    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      for (final column in currencyColumns) {
        _formatCurrency(
          sheet,
          _cellName(column, rowIndex + 1),
          preserveExistingStyle: true,
        );
      }
      for (final column in dateColumns) {
        _formatDate(
          sheet,
          _cellName(column, rowIndex + 1),
          dateTime: dateTimeColumns.contains(column),
          preserveExistingStyle: true,
        );
      }
    }
    sheet.frozenRows = 1;
    final lastColumn = _columnName(headers.length - 1);
    final lastRow = math.max(1, rows.length + 1);
    if (rows.isNotEmpty) {
      sheet.addTable(
        'A1:$lastColumn$lastRow',
        name: tableName,
        style: TableStyle.medium(2),
      );
    } else {
      sheet.setAutoFilterByString('A1:$lastColumn$lastRow');
    }
    if (statusColumn != null && rows.isNotEmpty) {
      final range =
          '${_columnName(statusColumn)}2:${_columnName(statusColumn)}${rows.length + 1}';
      sheet.addConditionalFormattingRule(
        range,
        ConditionalFormattingRule.containsText(
          text: 'Completed',
          backgroundColor: ExcelColor.fromHexString('FFE8F5E9'),
          fontColor: ExcelColor.fromHexString('FF2E7D32'),
          bold: true,
        ),
      );
      sheet.addConditionalFormattingRule(
        range,
        ConditionalFormattingRule.containsText(
          text: 'Unpaid',
          backgroundColor: ExcelColor.fromHexString('FFFDECEA'),
          fontColor: ExcelColor.fromHexString('FFC62828'),
          bold: true,
        ),
      );
      sheet.addConditionalFormattingRule(
        range,
        ConditionalFormattingRule.containsText(
          text: 'Confirmed',
          backgroundColor: ExcelColor.fromHexString('FFE8F0FA'),
          fontColor: ExcelColor.fromHexString('FF3978B9'),
          bold: true,
        ),
      );
      sheet.addConditionalFormattingRule(
        range,
        ConditionalFormattingRule.containsText(
          text: 'Partially paid',
          backgroundColor: ExcelColor.fromHexString('FFFFF3E0'),
          fontColor: ExcelColor.fromHexString('FFB26A00'),
          bold: true,
        ),
      );
    }
    sheet.setPageOrientation(PageOrientation.landscape);
    sheet.setPaperSize(PaperSize.a4);
    sheet.fitToPages(width: 1, height: 0);
    sheet.pageMargins = PageMargins.narrow;
  }

  void _buildNotes(
    Sheet sheet,
    ReportDashboardData dashboard,
    DateTime exportedAt,
  ) {
    sheet.setDefaultColumnWidth(36);
    _write(sheet, 'A1', 'RentEasy | Calculation Notes');
    _styleRange(sheet, 'A1:B1', _titleStyle());
    final rows = [
      ['Generated at (Malaysia time, UTC+8)', exportedAt],
      [
        'Reporting period',
        '${dashboard.period.label} | ${dashboard.periodLabel}',
      ],
      ['Selected vehicle categories', dashboard.categoryLabel],
      ['Total Rentals', 'Count eligible rental bookings by pickupDateTime.'],
      [
        'Total Revenue',
        'Sum qualifying rent and fee payments by paymentDateTime. Exclude refundable deposits, including the deposit portion of mixed payments.',
      ],
      [
        'Outstanding Payments',
        'Sum unpaid rental invoice balances by issueDate. Exclude refundable deposit amounts and fully paid invoices.',
      ],
      [
        'Maintenance Cost',
        'Sum completed maintenance costs by completedDate. Scheduled and in-progress services are excluded.',
      ],
      [
        'Revenue Trend chart',
        'Uses the dashboard buckets: days for Daily, weeks for Monthly, and months for Yearly.',
      ],
      [
        'Revenue vs Maintenance chart',
        'Shows grouped Revenue and Maintenance Cost series on the same dashboard period buckets.',
      ],
      [
        'Outstanding by Age chart',
        'Uses dashboard outstanding invoice balances grouped by the existing invoice-age bands.',
      ],
      [
        'Revenue by Category chart',
        'Shows qualifying revenue and percentage share by vehicle category using selected filters.',
      ],
      ['Rental filter date field', 'Rental pickupDateTime'],
      ['Revenue filter date field', 'Payment paymentDateTime'],
      ['Outstanding filter date field', 'Invoice issueDate'],
      ['Maintenance filter date field', 'Maintenance completedDate'],
      [
        'Time zone',
        'All displayed report timestamps use Malaysia time (UTC+8).',
      ],
      [
        'Privacy',
        'Internal database primary keys and unnecessary customer information are not included.',
      ],
    ];
    for (var index = 0; index < rows.length; index++) {
      final row = index + 1;
      _write(sheet, 'A$row', rows[index][0]);
      _write(sheet, 'B$row', rows[index][1]);
      sheet.cell(CellIndex.indexByString('A$row')).cellStyle = _labelStyle();
      sheet.cell(CellIndex.indexByString('B$row')).cellStyle = _valueStyle(
        wrap: true,
      );
      if (index == 0) _formatDate(sheet, 'B$row', dateTime: true);
    }
    sheet.setColumnWidth(0, 34);
    sheet.setColumnWidth(1, 105);
    sheet.fitToPages(width: 1, height: 0);
  }

  _ChartSource _writeChartSource(
    Sheet sheet,
    ReportExportChart chart, {
    required int startColumn,
    required int startRow,
  }) {
    final headers = [
      '${chart.title} | Label',
      ...chart.series.map((series) => series.name),
    ];
    for (var column = 0; column < headers.length; column++) {
      final index = CellIndex.indexByColumnRow(
        columnIndex: startColumn + column,
        rowIndex: startRow,
      );
      sheet.updateCell(index, TextCellValue(headers[column]));
      sheet.cell(index).cellStyle = _headerStyle();
    }
    for (var row = 0; row < chart.labels.length; row++) {
      sheet.updateCell(
        CellIndex.indexByColumnRow(
          columnIndex: startColumn,
          rowIndex: startRow + row + 1,
        ),
        TextCellValue(chart.labels[row]),
      );
      for (
        var seriesIndex = 0;
        seriesIndex < chart.series.length;
        seriesIndex++
      ) {
        final cell = CellIndex.indexByColumnRow(
          columnIndex: startColumn + seriesIndex + 1,
          rowIndex: startRow + row + 1,
        );
        sheet.updateCell(
          cell,
          DoubleCellValue(chart.series[seriesIndex].values[row]),
        );
        sheet.cell(cell).cellStyle = CellStyle(
          numberFormat: const CustomNumericNumFormat(
            formatCode: '"RM" #,##0.00',
          ),
        );
      }
    }
    if (chart.labels.isEmpty) return const _ChartSource('', [], 0);
    final categoryRange =
        "'Summary Dashboard'!${_absoluteRange(startColumn, startRow + 1, startColumn, startRow + chart.labels.length)}";
    final valueRanges = [
      for (var series = 0; series < chart.series.length; series++)
        "'Summary Dashboard'!${_absoluteRange(startColumn + series + 1, startRow + 1, startColumn + series + 1, startRow + chart.labels.length)}",
    ];
    return _ChartSource(categoryRange, valueRanges, chart.labels.length);
  }

  Uint8List _suppressZeroChartLabels(
    Uint8List bytes,
    List<ReportExportChart> charts,
  ) {
    final archive = ZipDecoder().decodeBytes(bytes);
    for (var chartIndex = 0; chartIndex < charts.length; chartIndex++) {
      final name = 'xl/charts/chart${chartIndex + 1}.xml';
      final file = archive.findFile(name);
      if (file == null) continue;
      final chart = charts[chartIndex];
      final xml = utf8.decode(file.content);
      var seriesIndex = 0;
      final patched = xml.replaceAllMapped(
        RegExp(r'<c:ser>(.*?)</c:ser>', dotAll: true),
        (match) {
          if (seriesIndex >= chart.series.length) return match[0]!;
          final values = chart.series[seriesIndex++].values;
          final seriesXml = match[0]!;
          final labelsStart = seriesXml.indexOf('<c:dLbls>');
          if (labelsStart < 0) return seriesXml;
          final labelsContentStart = labelsStart + '<c:dLbls>'.length;
          final hiddenZeroLabels = [
            for (var index = 0; index < values.length; index++)
              if (!values[index].isFinite || values[index] <= 0)
                '<c:dLbl><c:idx val="$index"/><c:delete val="1"/></c:dLbl>',
          ].join();
          return seriesXml.replaceRange(
            labelsContentStart,
            labelsContentStart,
            hiddenZeroLabels,
          );
        },
      );
      archive.add(ArchiveFile.string(name, patched));
    }
    final encoded = ZipEncoder().encodeBytes(archive);
    if (encoded.isEmpty) {
      throw StateError('Could not finalize the Excel chart labels.');
    }
    return encoded;
  }

  String _axisCaption(ReportExportChart chart) {
    final axes = chart.type == ReportChartType.horizontalBar
        ? 'X-axis: Amount (RM)  |  Y-axis: ${chart.xAxisLabel}'
        : 'X-axis: ${chart.xAxisLabel}  |  Y-axis: Amount (RM)';
    final subtitle = chart.subtitle == null ? '' : '${chart.subtitle}  |  ';
    if (chart.note != null) return '$subtitle$axes  |  ${chart.note}';
    if (!chart.hasData) {
      return '$subtitle$axes  |  No data for this report period.';
    }
    return '$subtitle$axes';
  }

  String _chartTitle(ReportExportChart chart) {
    final unit = chart.title.toLowerCase().contains('category')
        ? ' (RM and share)'
        : ' (RM)';
    return '${chart.title}$unit';
  }

  String _seriesName(ReportExportSeries series) => series.name;

  String _chartColor(ReportExportChart chart, ReportExportSeries series) {
    if (chart.title.toLowerCase().contains('outstanding')) return 'FFFF9F1C';
    if (series.name.toLowerCase().contains('maintenance')) return 'FFF2673A';
    return 'FF2D7DD2';
  }

  CellValue _fieldCell(ReportRecordDetail record, String label) {
    final field = record.fields
        .where((item) => item.label == label)
        .firstOrNull;
    if (field?.rawValue is DateTime) {
      return DateTimeCellValue.fromDateTime(
        _malaysiaTime(field!.rawValue! as DateTime),
      );
    }
    if (field?.rawValue is num) {
      return DoubleCellValue((field!.rawValue! as num).toDouble());
    }
    return TextCellValue(field?.value ?? '');
  }

  CellValue _dateFieldCell(ReportRecordDetail record, String label) =>
      _fieldCell(record, label);
  CellValue _numberFieldCell(ReportRecordDetail record, String label) =>
      _fieldCell(record, label);
  CellValue _textFieldCell(ReportRecordDetail record, String label) {
    final field = record.fields
        .where((item) => item.label == label)
        .firstOrNull;
    return TextCellValue(field?.value ?? '');
  }

  void _write(Sheet sheet, String cell, Object? value) {
    final index = CellIndex.indexByString(cell);
    sheet.updateCell(index, switch (value) {
      final String text => TextCellValue(text),
      final int number => IntCellValue(number),
      final double number => DoubleCellValue(number),
      final DateTime date => DateTimeCellValue.fromDateTime(
        _malaysiaTime(date),
      ),
      final CellValue cellValue => cellValue,
      _ => TextCellValue(''),
    });
  }

  void _styleRange(Sheet sheet, String range, CellStyle style) {
    for (final row in sheet.selectRangeWithString(range)) {
      if (row == null) continue;
      for (final cell in row) {
        if (cell != null) cell.cellStyle = style;
      }
    }
  }

  void _formatCurrency(
    Sheet sheet,
    String address, {
    bool preserveExistingStyle = false,
  }) {
    final cell = sheet.cell(CellIndex.indexByString(address));
    cell.cellStyle = preserveExistingStyle
        ? (cell.cellStyle ?? CellStyle()).copyWith(
            numberFormat: const CustomNumericNumFormat(
              formatCode: '"RM" #,##0.00',
            ),
          )
        : CellStyle(
            numberFormat: const CustomNumericNumFormat(
              formatCode: '"RM" #,##0.00',
            ),
          );
  }

  void _formatDate(
    Sheet sheet,
    String address, {
    required bool dateTime,
    bool preserveExistingStyle = false,
  }) {
    final cell = sheet.cell(CellIndex.indexByString(address));
    final format = CustomDateTimeNumFormat(
      formatCode: dateTime ? 'dd/mm/yyyy hh:mm AM/PM' : 'dd/mm/yyyy',
    );
    cell.cellStyle = preserveExistingStyle
        ? (cell.cellStyle ?? CellStyle()).copyWith(numberFormat: format)
        : CellStyle(numberFormat: format);
  }

  CellStyle _headerStyle() => CellStyle(
    bold: true,
    fontSize: 10,
    fontColorHex: ExcelColor.fromHexString(_white),
    backgroundColorHex: ExcelColor.fromHexString(_navy),
    verticalAlign: VerticalAlign.Center,
    textWrapping: TextWrapping.WrapText,
    bottomBorder: Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: ExcelColor.fromHexString(_border),
    ),
  );

  CellStyle _titleStyle() => CellStyle(
    bold: true,
    fontSize: 18,
    fontColorHex: ExcelColor.fromHexString(_white),
    backgroundColorHex: ExcelColor.fromHexString(_navy),
    verticalAlign: VerticalAlign.Center,
  );

  CellStyle _sectionStyle() => CellStyle(
    bold: true,
    fontSize: 12,
    fontColorHex: ExcelColor.fromHexString(_white),
    backgroundColorHex: ExcelColor.fromHexString(_navy),
  );

  CellStyle _labelStyle() => CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString(_navy),
    backgroundColorHex: ExcelColor.fromHexString(_lightBlue),
  );

  CellStyle _valueStyle({bool wrap = false}) => CellStyle(
    verticalAlign: VerticalAlign.Center,
    textWrapping: wrap ? TextWrapping.WrapText : TextWrapping.Clip,
  );

  CellStyle _kpiValueStyle() => CellStyle(
    bold: true,
    fontSize: 18,
    fontColorHex: ExcelColor.fromHexString(_navy),
    backgroundColorHex: ExcelColor.fromHexString(_lightBlue),
    verticalAlign: VerticalAlign.Center,
  );

  double _columnWidth(String header) {
    if (header.contains('Date') || header.contains('Time')) return 23;
    if (header.contains('Amount') ||
        header.contains('Balance') ||
        header.contains('Cost')) {
      return 21;
    }
    if (header.contains('Customer')) return 26;
    if (header.contains('Workshop')) return 25;
    if (header.contains('Number')) return 25;
    return 20;
  }

  static String _absoluteRange(
    int startColumn,
    int startRow,
    int endColumn,
    int endRow,
  ) =>
      r'$' +
      _columnName(startColumn) +
      r'$' +
      '${startRow + 1}' +
      ':' +
      r'$' +
      _columnName(endColumn) +
      r'$' +
      '${endRow + 1}';

  static String _cellName(int column, int rowZeroBased) =>
      '${_columnName(column)}${rowZeroBased + 1}';

  static String _columnName(int zeroBased) {
    var value = zeroBased + 1;
    var result = '';
    while (value > 0) {
      final remainder = (value - 1) % 26;
      result = String.fromCharCode(65 + remainder) + result;
      value = (value - 1) ~/ 26;
    }
    return result;
  }

  static DateTime _malaysiaTime(DateTime date) =>
      date.toUtc().add(const Duration(hours: 8));
}

class _ChartSource {
  const _ChartSource(this.categoryRange, this.valueRanges, this.rowCount);

  final String categoryRange;
  final List<String> valueRanges;
  final int rowCount;
}
