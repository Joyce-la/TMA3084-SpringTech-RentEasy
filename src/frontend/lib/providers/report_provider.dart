import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/report_data.dart';
import '../models/vehicle.dart' show vehicleCategoryOptions;
import '../services/report_api.dart';
import '../services/report_excel_export_service.dart';
import '../services/report_pdf_export_service.dart';

class ReportProvider extends ChangeNotifier {
  ReportProvider({
    this.api,
    Map<String, List<Map<String, Object?>>>? initialRecords,
    Duration refreshInterval = const Duration(seconds: 15),
    DateTime? initialDate,
  }) : _selectedDate = _initialReportDate(initialDate),
       _sourceRecords = Map.from(initialRecords ?? const {}) {
    if (api != null) {
      unawaited(refresh());
      _refreshTimer = Timer.periodic(
        refreshInterval,
        (_) => unawaited(refresh()),
      );
    }
  }

  final ReportApi? api;
  final Map<String, List<Map<String, Object?>>> _sourceRecords;
  Timer? _refreshTimer;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  DateTime? _lastUpdated;
  ReportPeriod _period = ReportPeriod.monthly;
  DateTime _selectedDate;
  Set<String>? _selectedCategories;
  String? _activeChartId;
  int? _activePointIndex;
  bool _isExporting = false;

  ReportPeriod get period => _period;
  DateTime get selectedDate => _selectedDate;
  bool get isExporting => _isExporting;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  DateTime? get lastUpdated => _lastUpdated;
  String? get activeChartId => _activeChartId;
  int? get activePointIndex => _activePointIndex;

  /// Reloads report inputs from the configured backend API.
  Future<void> refresh() async {
    final reportApi = api;
    if (reportApi == null || _isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final snapshot = await reportApi.getSnapshot();
      _sourceRecords
        ..clear()
        ..addAll(snapshot);
      final selected = _selectedCategories;
      if (selected != null) {
        selected.removeWhere((category) => !categories.contains(category));
        if (selected.length == categories.length &&
            selected.containsAll(categories)) {
          _selectedCategories = null;
        }
      }
      _lastUpdated = DateTime.now();
      _hasLoaded = true;
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      clearTooltip(notify: false);
      notifyListeners();
    }
  }

  List<String> get categories {
    final observed =
        _records('Vehicle')
            .map((vehicle) => _stringValue(vehicle['category']).trim())
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return List.unmodifiable([
      ...vehicleCategoryOptions,
      ...observed.where(
        (category) => !vehicleCategoryOptions.contains(category),
      ),
    ]);
  }

  bool get allCategoriesSelected => _selectedCategories == null;

  List<String> get selectedCategories {
    final all = categories;
    final selected = _selectedCategories;
    if (selected == null) return all;
    return all.where(selected.contains).toList(growable: false);
  }

  String get periodLabel => switch (_period) {
    ReportPeriod.daily => _fullDate(_selectedDate),
    ReportPeriod.monthly =>
      '${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}',
    ReportPeriod.yearly => '${_selectedDate.year}',
  };

  ReportDashboardData get dashboard {
    final generatedAt = DateTime.now();
    final rangeStart = _rangeStart;
    final rangeEnd = _rangeEnd;
    final selected = selectedCategories.toSet();
    final previousTotals = _summaryFor(
      _previousRangeStart,
      rangeStart,
      selected,
      generatedAt,
    );
    final labels = _trendLabels;
    final trendStart = _trendRangeStart;
    final trendEnd = _rangeEnd;
    final trendRevenue = List<double>.filled(labels.length, 0);
    final trendMaintenance = List<double>.filled(labels.length, 0);
    final outstandingByAge = List<double>.filled(3, 0);
    final allCategories = categories;
    final revenueByCategory = <String, double>{
      for (final category in allCategories) category: 0,
    };
    final details = <ReportRecordDetail>[];
    var rentalCount = 0;
    var totalRevenue = 0.0;
    var totalOutstanding = 0.0;
    var totalMaintenanceCost = 0.0;
    var dailyOvernightRevenue = 0.0;

    for (final rental in _records('Rental')) {
      final pickup = _dateValue(rental['pickupDateTime']);
      final plannedReturn = _dateValue(rental['returnDateTime']);
      final vehicleId = _integerValue(rental['vehicleId']);
      if (pickup == null || vehicleId == null || !_isActiveRental(rental)) {
        continue;
      }
      final vehicle = _vehicleInfo(vehicleId);
      if (!_isInPeriod(pickup, rangeStart, rangeEnd) ||
          !_matchesCategory(vehicle.category, selected)) {
        continue;
      }
      rentalCount++;
      final customer = _customerNameForRental(rental);
      final rentalAmount = _numberValue(rental['rentalTotal']);
      details.add(
        ReportRecordDetail(
          date: pickup,
          reference: customer,
          vehiclePlate: vehicle.plate,
          vehicleModel: vehicle.model,
          vehicleCategory: vehicle.category,
          recordType: 'Rental',
          description: 'Rental booking',
          amount: rentalAmount,
          databaseId: _integerValue(rental['rentalId']),
          fields: [
            ReportRecordField(label: 'Customer', value: customer),
            ReportRecordField(
              label: 'Vehicle',
              value: '${vehicle.model} - ${vehicle.plate}',
            ),
            ReportRecordField(
              label: 'Pickup date and time',
              value: _displayDateTime(pickup),
              rawValue: pickup,
            ),
            ReportRecordField(
              label: 'Return date and time',
              value: plannedReturn == null
                  ? 'Not set'
                  : _displayDateTime(plannedReturn),
              rawValue: plannedReturn,
            ),
            ReportRecordField(
              label: 'Rental amount',
              value: _money(rentalAmount),
              rawValue: rentalAmount,
            ),
            ReportRecordField(
              label: 'Rental status',
              value: _displayStatus(_stringValue(rental['status'])),
            ),
          ],
        ),
      );
    }

    final invoiceRows = _records('Invoice');
    for (final rawInvoice in invoiceRows) {
      final rentalId = _integerValue(rawInvoice['rentalId']);
      final rental = rentalId == null ? null : _rentalById(rentalId);
      final vehicleId = _integerValue(rental?['vehicleId']);
      if (rental == null || vehicleId == null) continue;
      final vehicle = _vehicleInfo(vehicleId);
      final customer = _customerNameForRental(rental);
      final rawInvoiceId = _integerValue(rawInvoice['invoiceId']);
      final matchesCategory = _matchesCategory(vehicle.category, selected);

      final invoiceDate = _dateValue(rawInvoice['issueDate']);
      final collectible = math.max(
        0.0,
        _numberValue(rawInvoice['totalAmount']) -
            _numberValue(rawInvoice['depositAmount']),
      );
      var remaining = collectible;
      final payments =
          _records('Payment')
              .where(
                (payment) =>
                    rawInvoiceId != null &&
                    _integerValue(payment['invoiceId']) == rawInvoiceId,
              )
              .toList()
            ..sort((first, second) {
              final fallback = invoiceDate ?? _selectedDate;
              return (_dateValue(first['paymentDateTime']) ?? fallback)
                  .compareTo(_dateValue(second['paymentDateTime']) ?? fallback);
            });
      for (final rawPayment in payments) {
        final paymentType = _stringValue(rawPayment['paymentType']);
        if (paymentType.toLowerCase() == 'deposit' ||
            paymentType.toLowerCase() == 'refund') {
          continue;
        }
        final paymentAmount = _numberValue(rawPayment['paymentAmount']);
        final paymentDate =
            _dateValue(rawPayment['paymentDateTime']) ??
            invoiceDate ??
            _selectedDate;
        if ((_period != ReportPeriod.daily &&
                paymentDate.isAfter(generatedAt)) ||
            (_period == ReportPeriod.daily &&
                !paymentDate.isBefore(rangeEnd)) ||
            !paymentAmount.isFinite ||
            paymentAmount <= 0) {
          continue;
        }
        final recognized = math.min(remaining, paymentAmount);
        remaining = math.max(0, remaining - recognized);
        if (recognized <= 0) continue;
        final depositExcludedFromPayment = math.min(
          _numberValue(rawInvoice['depositAmount']),
          math.max(0.0, paymentAmount - recognized),
        );
        if (_isInPeriod(paymentDate, trendStart, trendEnd) && matchesCategory) {
          if (_period == ReportPeriod.daily && paymentDate.hour < 6) {
            dailyOvernightRevenue += recognized;
          } else {
            trendRevenue[_trendBucketIndex(paymentDate)] += recognized;
          }
        }
        final inSelectedPeriod = _isInPeriod(paymentDate, rangeStart, rangeEnd);
        if (inSelectedPeriod && matchesCategory) {
          revenueByCategory.update(
            vehicle.category,
            (value) => value + recognized,
            ifAbsent: () => recognized,
          );
        }
        if (!inSelectedPeriod || !matchesCategory) {
          continue;
        }
        totalRevenue += recognized;
        final receiptNumber = _stringValue(
          rawPayment['receiptNumber'],
          fallback: 'Receipt number unavailable',
        );
        details.add(
          ReportRecordDetail(
            date: paymentDate,
            reference: receiptNumber,
            vehiclePlate: vehicle.plate,
            vehicleModel: vehicle.model,
            vehicleCategory: vehicle.category,
            recordType: 'Recognized revenue',
            description: 'Received rent and fees',
            amount: recognized,
            databaseId: _integerValue(rawPayment['paymentId']),
            fields: [
              ReportRecordField(label: 'Customer', value: customer),
              ReportRecordField(label: 'Receipt number', value: receiptNumber),
              ReportRecordField(
                label: 'Vehicle',
                value: '${vehicle.model} - ${vehicle.plate}',
              ),
              ReportRecordField(
                label: 'Payment date',
                value: _displayDateTime(paymentDate),
                rawValue: paymentDate,
              ),
              ReportRecordField(
                label: 'Payment method',
                value: _stringValue(rawPayment['paymentMethod']),
              ),
              ReportRecordField(
                label: 'Payment type',
                value: _stringValue(rawPayment['paymentType']),
              ),
              ReportRecordField(
                label: 'Payment amount',
                value: _money(paymentAmount),
                rawValue: paymentAmount,
              ),
              if (depositExcludedFromPayment > 0)
                ReportRecordField(
                  label: 'Refundable deposit excluded from revenue',
                  value: _money(depositExcludedFromPayment),
                  rawValue: depositExcludedFromPayment,
                ),
              ReportRecordField(
                label: 'Revenue included in this report',
                value: _money(recognized),
                rawValue: recognized,
              ),
            ],
          ),
        );
      }

      final invoiceInSelectedPeriod =
          invoiceDate != null && _isInPeriod(invoiceDate, rangeStart, rangeEnd);
      final invoiceInDailySnapshot =
          _period == ReportPeriod.daily &&
          invoiceDate != null &&
          invoiceDate.isBefore(rangeEnd);
      if (invoiceDate != null &&
          matchesCategory &&
          remaining > 0 &&
          remaining.isFinite) {
        if (invoiceInSelectedPeriod) totalOutstanding += remaining;
        if (_period == ReportPeriod.daily
            ? invoiceInDailySnapshot
            : invoiceInSelectedPeriod) {
          outstandingByAge[_outstandingAgeIndex(
                invoiceDate,
                asOfDate: _period == ReportPeriod.daily ? _selectedDate : null,
              )] +=
              remaining;
        }
      }
      if (invoiceDate != null &&
          invoiceInSelectedPeriod &&
          matchesCategory &&
          remaining > 0 &&
          remaining.isFinite) {
        final paidTowardRental = math
            .max(0.0, collectible - remaining)
            .toDouble();
        final paymentStatus = _displayStatus(
          _stringValue(rawInvoice['paymentStatus']),
        );
        final invoiceNumber = _stringValue(rawInvoice['invoiceNo']);
        details.add(
          ReportRecordDetail(
            date: invoiceDate,
            reference: invoiceNumber,
            vehiclePlate: vehicle.plate,
            vehicleModel: vehicle.model,
            vehicleCategory: vehicle.category,
            recordType: 'Outstanding balance',
            description: 'Unpaid rental and fees',
            amount: remaining,
            databaseId: _integerValue(rawInvoice['invoiceId']),
            fields: [
              ReportRecordField(label: 'Invoice number', value: invoiceNumber),
              ReportRecordField(label: 'Customer', value: customer),
              ReportRecordField(
                label: 'Vehicle',
                value: '${vehicle.model} - ${vehicle.plate}',
              ),
              ReportRecordField(
                label: 'Invoice date',
                value: _displayDateTime(invoiceDate),
                rawValue: invoiceDate,
              ),
              ReportRecordField(
                label: 'Rental amount',
                value: _money(_numberValue(rawInvoice['rentalTotal'])),
                rawValue: _numberValue(rawInvoice['rentalTotal']),
              ),
              ReportRecordField(
                label: 'Paid amount',
                value: _money(paidTowardRental),
                rawValue: paidTowardRental,
              ),
              ReportRecordField(
                label: 'Outstanding balance',
                value: _money(remaining),
                rawValue: remaining,
              ),
              ReportRecordField(label: 'Payment status', value: paymentStatus),
            ],
          ),
        );
      }
    }

    for (final record in _records('Maintenance')) {
      final cost = _numberValue(record['cost']);
      if (!_isCompletedMaintenance(record) || !cost.isFinite || cost < 0) {
        continue;
      }
      final completionDate = _dateValue(record['completedDate']);
      if (completionDate == null) continue;
      final vehicleId = _integerValue(record['vehicleId']);
      if (vehicleId == null) continue;
      final vehicle = _vehicleInfo(vehicleId);
      final matchesCategory = _matchesCategory(vehicle.category, selected);
      if (_period != ReportPeriod.daily &&
          _isInPeriod(completionDate, trendStart, trendEnd) &&
          matchesCategory) {
        trendMaintenance[_trendBucketIndex(completionDate)] += cost;
      }
      if (!_isInPeriod(completionDate, rangeStart, rangeEnd) ||
          !matchesCategory) {
        continue;
      }
      totalMaintenanceCost += cost;
      final serviceStatus = _displayStatus(
        _stringValue(record['serviceStatus']),
      );
      final serviceType = _stringValue(record['serviceType']);
      final workshop = _stringValue(record['workshop']);
      final startDate = _dateValue(record['startDate']);
      final maintenanceId = _integerValue(record['maintenanceId']);
      details.add(
        ReportRecordDetail(
          date: completionDate,
          reference: serviceType,
          vehiclePlate: vehicle.plate,
          vehicleModel: vehicle.model,
          vehicleCategory: vehicle.category,
          recordType: 'Maintenance cost',
          description: serviceType,
          amount: cost,
          databaseId: maintenanceId,
          fields: [
            ReportRecordField(
              label: 'Vehicle',
              value: '${vehicle.model} - ${vehicle.plate}',
            ),
            ReportRecordField(
              label: 'Service category',
              value: _displayStatus(_stringValue(record['serviceCategory'])),
            ),
            ReportRecordField(label: 'Service type', value: serviceType),
            ReportRecordField(label: 'Workshop', value: workshop),
            ReportRecordField(
              label: 'Service start date',
              value: startDate == null ? 'Not set' : _displayDate(startDate),
              rawValue: startDate,
            ),
            ReportRecordField(
              label: 'Service completion date',
              value: _displayDate(completionDate),
              rawValue: completionDate,
            ),
            ReportRecordField(
              label: 'Maintenance cost',
              value: _money(cost),
              rawValue: cost,
            ),
            ReportRecordField(label: 'Service status', value: serviceStatus),
          ],
        ),
      );
    }

    details.sort((a, b) => a.date.compareTo(b.date));
    final categoryLabels = allCategories.toList()
      ..sort((a, b) {
        final revenueOrder = (revenueByCategory[b] ?? 0).compareTo(
          revenueByCategory[a] ?? 0,
        );
        return revenueOrder == 0
            ? allCategories.indexOf(a).compareTo(allCategories.indexOf(b))
            : revenueOrder;
      });
    final selectedCategoryLabels = selected.toList()..sort();
    final categoryValues = categoryLabels
        .map((category) => revenueByCategory[category] ?? 0)
        .toList(growable: false);
    final immutableLabels = List<String>.unmodifiable(labels);
    final revenueVsMaintenanceLabels = _period == ReportPeriod.daily
        ? const ['Total revenue', 'Total maintenance']
        : immutableLabels;
    final today = DateTime(
      generatedAt.year,
      generatedAt.month,
      generatedAt.day,
    );
    final mutedFutureBuckets = <int>{};
    for (var index = 0; index < labels.length; index++) {
      final bucketDate = switch (_period) {
        ReportPeriod.daily => trendStart.add(Duration(hours: 6 + index * 3)),
        ReportPeriod.monthly => trendStart.add(Duration(days: index * 7)),
        ReportPeriod.yearly => DateTime(_selectedDate.year, index + 1),
      };
      if (bucketDate.isAfter(
        _period == ReportPeriod.daily ? generatedAt : today,
      )) {
        mutedFutureBuckets.add(index);
      }
    }
    final selectedTrendIndex = null;
    final revenueVsMaintenanceRevenue = _period == ReportPeriod.daily
        ? [totalRevenue, 0.0]
        : trendRevenue;
    final revenueVsMaintenanceCost = _period == ReportPeriod.daily
        ? [0.0, totalMaintenanceCost]
        : trendMaintenance;
    final hasRevenue = totalRevenue > 0;
    final hasMaintenanceCost = _period == ReportPeriod.daily
        ? totalMaintenanceCost > 0
        : trendMaintenance.any((value) => value > 0);
    final revenueMaintenanceNote = _period == ReportPeriod.daily
        ? totalMaintenanceCost > 0
              ? null
              : !hasMaintenanceCost
              ? hasRevenue
                    ? 'No maintenance cost in this period (RM 0.00)'
                    : 'No revenue or maintenance cost in this period (RM 0.00 each)'
              : !hasRevenue
              ? 'No revenue in this period (RM 0.00)'
              : null
        : hasRevenue && !hasMaintenanceCost
        ? 'No maintenance cost in this period'
        : !hasRevenue && hasMaintenanceCost
        ? 'No revenue in this period'
        : null;

    return ReportDashboardData(
      period: _period,
      periodLabel: periodLabel,
      selectedCategories: List.unmodifiable(selectedCategoryLabels),
      generatedAt: generatedAt,
      summary: ReportSummary(
        totalRentals: rentalCount,
        totalRevenue: totalRevenue,
        outstandingPayments: totalOutstanding,
        maintenanceCost: totalMaintenanceCost,
        comparisonLabel: _comparisonLabel,
        previousTotalRentals: previousTotals.totalRentals,
        previousTotalRevenue: previousTotals.totalRevenue,
        previousMaintenanceCost: previousTotals.maintenanceCost,
      ),
      revenueByPeriod: ReportChartData(
        id: 'revenue',
        title: 'Revenue trend',
        type: ReportChartType.bar,
        labels: immutableLabels,
        series: [
          ReportSeries(
            name: 'Revenue',
            values: List.unmodifiable(trendRevenue),
          ),
        ],
        selectedIndex: selectedTrendIndex,
        mutedIndices: Set.unmodifiable(mutedFutureBuckets),
        subtitle: _period == ReportPeriod.daily
            ? 'Six 3-hour intervals (24-hour time). Overnight 00:00-06:00: ${_money(dailyOvernightRevenue)}.'
            : null,
        valueAxisLabel: _period == ReportPeriod.daily ? 'RM' : 'RM, thousands',
      ),
      revenueVsMaintenance: ReportChartData(
        id: 'revenue-maintenance',
        title: 'Revenue vs maintenance',
        type: ReportChartType.groupedBar,
        labels: List.unmodifiable(revenueVsMaintenanceLabels),
        series: [
          ReportSeries(
            name: 'Revenue',
            values: List.unmodifiable(revenueVsMaintenanceRevenue),
          ),
          ReportSeries(
            name: 'Maintenance cost',
            values: List.unmodifiable(revenueVsMaintenanceCost),
          ),
        ],
        selectedIndex: selectedTrendIndex,
        mutedIndices: _period == ReportPeriod.daily
            ? const <int>{}
            : Set.unmodifiable(mutedFutureBuckets),
        note: revenueMaintenanceNote,
        subtitle: _period == ReportPeriod.daily
            ? 'Total revenue and completed maintenance cost for the selected date.'
            : null,
        valueAxisLabel: _period == ReportPeriod.daily ? 'RM' : 'RM, thousands',
      ),
      outstandingByAge: ReportChartData(
        id: 'outstanding-age',
        title: 'Outstanding by age',
        type: ReportChartType.horizontalBar,
        labels: const ['0-7 days', '8-30 days', '30+ days'],
        series: [
          ReportSeries(
            name: 'Outstanding',
            values: List.unmodifiable(outstandingByAge),
          ),
        ],
        subtitle: _period == ReportPeriod.daily
            ? 'Outstanding by age as of ${_fullDate(_selectedDate)}'
            : null,
      ),
      revenueByCategory: ReportChartData(
        id: 'revenue-category',
        title: 'Revenue by category',
        type: ReportChartType.horizontalBar,
        labels: List.unmodifiable(categoryLabels),
        series: [ReportSeries(name: 'Revenue', values: categoryValues)],
        highlightedLabels: selected,
        useSelectedHighlight: true,
        subtitle: _period == ReportPeriod.daily
            ? 'Revenue received on ${_fullDate(_selectedDate)}'
            : null,
      ),
      details: List.unmodifiable(details),
    );
  }

  _SummaryTotals _summaryFor(
    DateTime start,
    DateTime end,
    Set<String> selected,
    DateTime now,
  ) {
    var rentalCount = 0;
    var revenue = 0.0;
    var outstanding = 0.0;
    var maintenance = 0.0;

    for (final rental in _records('Rental')) {
      final pickup = _dateValue(rental['pickupDateTime']);
      final vehicleId = _integerValue(rental['vehicleId']);
      if (pickup == null ||
          vehicleId == null ||
          !_isActiveRental(rental) ||
          !_isInPeriod(pickup, start, end)) {
        continue;
      }
      if (_matchesCategory(_vehicleInfo(vehicleId).category, selected)) {
        rentalCount++;
      }
    }

    for (final rawInvoice in _records('Invoice')) {
      final rentalId = _integerValue(rawInvoice['rentalId']);
      final rental = rentalId == null ? null : _rentalById(rentalId);
      final vehicleId = _integerValue(rental?['vehicleId']);
      if (vehicleId == null) continue;
      final vehicle = _vehicleInfo(vehicleId);
      if (!_matchesCategory(vehicle.category, selected)) continue;

      final invoiceDate = _dateValue(rawInvoice['issueDate']);
      var remaining = math.max(
        0.0,
        _numberValue(rawInvoice['totalAmount']) -
            _numberValue(rawInvoice['depositAmount']),
      );
      final invoiceId = _integerValue(rawInvoice['invoiceId']);
      final payments =
          _records('Payment')
              .where(
                (payment) =>
                    invoiceId != null &&
                    _integerValue(payment['invoiceId']) == invoiceId,
              )
              .toList()
            ..sort((first, second) {
              final fallback = invoiceDate ?? _selectedDate;
              return (_dateValue(first['paymentDateTime']) ?? fallback)
                  .compareTo(_dateValue(second['paymentDateTime']) ?? fallback);
            });
      for (final payment in payments) {
        final paymentType = _stringValue(payment['paymentType']).toLowerCase();
        final amount = _numberValue(payment['paymentAmount']);
        if (paymentType == 'deposit' ||
            paymentType == 'refund' ||
            !amount.isFinite ||
            amount <= 0) {
          continue;
        }
        final date =
            _dateValue(payment['paymentDateTime']) ??
            invoiceDate ??
            _selectedDate;
        if ((_period != ReportPeriod.daily && date.isAfter(now)) ||
            (_period == ReportPeriod.daily && !date.isBefore(end))) {
          continue;
        }
        final recognized = math.min(remaining, amount);
        remaining = math.max(0, remaining - recognized);
        if (recognized > 0 && _isInPeriod(date, start, end)) {
          revenue += recognized;
        }
      }
      if (invoiceDate != null &&
          _isInPeriod(invoiceDate, start, end) &&
          remaining > 0) {
        outstanding += remaining;
      }
    }

    for (final record in _records('Maintenance')) {
      final completionDate = _dateValue(record['completedDate']);
      final cost = _numberValue(record['cost']);
      if (!_isCompletedMaintenance(record) ||
          completionDate == null ||
          !cost.isFinite ||
          cost < 0 ||
          !_isInPeriod(completionDate, start, end)) {
        continue;
      }
      final vehicleId = _integerValue(record['vehicleId']);
      if (vehicleId == null) continue;
      final vehicle = _vehicleInfo(vehicleId);
      if (_matchesCategory(vehicle.category, selected)) {
        maintenance += cost;
      }
    }

    return _SummaryTotals(
      totalRentals: rentalCount,
      totalRevenue: revenue,
      outstandingPayments: outstanding,
      maintenanceCost: maintenance,
    );
  }

  void setPeriod(ReportPeriod value) {
    if (_period == value) return;
    _period = value;
    _selectedDate = _normalizeDate(_selectedDate, value);
    clearTooltip(notify: false);
    notifyListeners();
  }

  void setSelectedDate(DateTime value) {
    final normalized = _normalizeDate(value, _period);
    if (_sameDate(_selectedDate, normalized)) return;
    _selectedDate = normalized;
    clearTooltip(notify: false);
    notifyListeners();
  }

  void movePeriod(int amount) {
    final next = switch (_period) {
      ReportPeriod.daily => _selectedDate.add(Duration(days: amount)),
      ReportPeriod.monthly => DateTime(
        _selectedDate.year,
        _selectedDate.month + amount,
      ),
      ReportPeriod.yearly => DateTime(_selectedDate.year + amount),
    };
    setSelectedDate(next);
  }

  void setSelectedCategories(Iterable<String> values) {
    final available = categories.toSet();
    final next = values.where(available.contains).toSet();
    if (next.length == available.length && next.containsAll(available)) {
      if (_selectedCategories == null) return;
      _selectedCategories = null;
    } else {
      if (_selectedCategories != null && setEquals(_selectedCategories, next)) {
        return;
      }
      _selectedCategories = next;
    }
    clearTooltip(notify: false);
    notifyListeners();
  }

  void selectAllCategories() {
    if (_selectedCategories == null) return;
    _selectedCategories = null;
    clearTooltip(notify: false);
    notifyListeners();
  }

  void toggleTooltip(String chartId, int? pointIndex) {
    if (pointIndex == null) {
      clearTooltip();
      return;
    }
    _activeChartId = chartId;
    _activePointIndex = pointIndex;
    notifyListeners();
  }

  void clearTooltip({bool notify = true}) {
    if (_activeChartId == null && _activePointIndex == null) return;
    _activeChartId = null;
    _activePointIndex = null;
    if (notify) notifyListeners();
  }

  final _pdfExportService = ReportPdfExportService();
  final _excelExportService = ReportExcelExportService();

  Future<Uint8List> buildPdfBytes({
    required Map<String, Uint8List> chartImages,
  }) => _pdfExportService.build(dashboard, chartImages: chartImages);

  Uint8List buildExcelBytes() => _excelExportService.build(dashboard);

  Future<void> exportReport(
    ReportExportFormat format, {
    Map<String, Uint8List>? chartImages,
  }) async {
    if (_isExporting) return;
    _isExporting = true;
    notifyListeners();
    try {
      final data = dashboard;
      final fileName = _fileName(data, format);
      if (format == ReportExportFormat.pdf) {
        await Printing.sharePdf(
          bytes: await _pdfExportService.build(
            data,
            chartImages: chartImages ?? const {},
          ),
          filename: fileName,
        );
      } else {
        final bytes = _excelExportService.build(data);
        await SharePlus.instance.share(
          ShareParams(
            title: 'RentEasy report',
            files: [
              XFile.fromData(
                bytes,
                mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                name: fileName,
              ),
            ],
            fileNameOverrides: [fileName],
            downloadFallbackEnabled: true,
          ),
        );
      }
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  String _fileName(ReportDashboardData data, ReportExportFormat format) {
    final extension = format == ReportExportFormat.pdf ? 'pdf' : 'xlsx';
    final periodName = switch (data.period) {
      ReportPeriod.daily =>
        'Daily_Report_${_selectedDate.year.toString().padLeft(4, '0')}-'
            '${_selectedDate.month.toString().padLeft(2, '0')}-'
            '${_selectedDate.day.toString().padLeft(2, '0')}',
      ReportPeriod.monthly =>
        'Monthly_Report_${_monthNames[_selectedDate.month - 1]}_${_selectedDate.year}',
      ReportPeriod.yearly => 'Annual_Report_${_selectedDate.year}',
    };
    return 'RentEasy_$periodName.$extension';
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  DateTime get _rangeStart => switch (_period) {
    ReportPeriod.daily => _dateOnly(_selectedDate),
    ReportPeriod.monthly => DateTime(_selectedDate.year, _selectedDate.month),
    ReportPeriod.yearly => DateTime(_selectedDate.year),
  };

  DateTime get _previousRangeStart => switch (_period) {
    ReportPeriod.daily => _rangeStart.subtract(const Duration(days: 1)),
    ReportPeriod.monthly => DateTime(
      _selectedDate.year,
      _selectedDate.month - 1,
    ),
    ReportPeriod.yearly => DateTime(_selectedDate.year - 1),
  };

  String get _comparisonLabel => switch (_period) {
    ReportPeriod.daily =>
      'vs ${_previousRangeStart.day} ${_shortMonthNames[_previousRangeStart.month - 1]}',
    ReportPeriod.monthly =>
      'vs ${_shortMonthNames[_previousRangeStart.month - 1]}${_previousRangeStart.year == _selectedDate.year ? '' : ' ${_previousRangeStart.year}'}',
    ReportPeriod.yearly => 'vs ${_selectedDate.year - 1}',
  };

  DateTime get _rangeEnd => switch (_period) {
    ReportPeriod.daily => _rangeStart.add(const Duration(days: 1)),
    ReportPeriod.monthly => DateTime(
      _selectedDate.year,
      _selectedDate.month + 1,
    ),
    ReportPeriod.yearly => DateTime(_selectedDate.year + 1),
  };

  DateTime get _trendRangeStart => switch (_period) {
    ReportPeriod.daily => _rangeStart,
    ReportPeriod.monthly || ReportPeriod.yearly => _rangeStart,
  };

  List<String> get _trendLabels => switch (_period) {
    ReportPeriod.daily => const [
      '06:00',
      '09:00',
      '12:00',
      '15:00',
      '18:00',
      '21:00',
    ],
    ReportPeriod.monthly => List.generate(5, (index) => 'W${index + 1}'),
    ReportPeriod.yearly => _shortMonthNames,
  };

  int _trendBucketIndex(DateTime date) => switch (_period) {
    ReportPeriod.daily => ((date.hour - 6) ~/ 3).clamp(0, 5),
    ReportPeriod.monthly => ((date.day - 1) ~/ 7).clamp(0, 4),
    ReportPeriod.yearly => (date.month - 1).clamp(0, 11),
  };

  int _outstandingAgeIndex(DateTime issueDate, {DateTime? asOfDate}) {
    final days = math.max(
      0,
      _dateOnly(asOfDate ?? DateTime.now())
          .difference(_dateOnly(issueDate))
          .inDays,
    );
    if (days <= 7) return 0;
    if (days <= 30) return 1;
    return 2;
  }

  bool _isInPeriod(DateTime date, DateTime start, DateTime end) =>
      !date.isBefore(start) && date.isBefore(end);

  bool _matchesCategory(String category, Set<String> selected) =>
      selected.contains(category);

  List<Map<String, Object?>> _records(String table) =>
      _sourceRecords[table] ?? const <Map<String, Object?>>[];

  Map<String, Object?>? _rentalById(int id) =>
      _findById('Rental', 'rentalId', id);

  /// Resolves a report row with its internal database key. Callers must only
  /// present business fields from the returned record, never the key itself.
  Map<String, Object?>? findUnderlyingRecord(ReportRecordDetail detail) {
    final id = detail.databaseId;
    if (id == null) return null;
    return switch (detail.recordType) {
      'Rental' => _findById('Rental', 'rentalId', id),
      'Recognized revenue' => _findById('Payment', 'paymentId', id),
      'Outstanding balance' => _findById('Invoice', 'invoiceId', id),
      'Maintenance cost' => _maintenanceRecordById(id),
      _ => null,
    };
  }

  Map<String, Object?>? _maintenanceRecordById(int id) {
    return _findById('Maintenance', 'maintenanceId', id);
  }

  Map<String, Object?>? _findById(String table, String field, int id) {
    for (final row in _records(table)) {
      if (_integerValue(row[field]) == id) return row;
    }
    return null;
  }

  _VehicleInfo _vehicleInfo(int id) {
    final row = _findById('Vehicle', 'vehicleId', id);
    return _VehicleInfo(
      plate: _stringValue(row?['plateNo']),
      model: _stringValue(row?['model']),
      category: _stringValue(row?['category']),
    );
  }

  String _customerNameForRental(Map<String, Object?> rental) => _stringValue(
    rental['customerName'],
    fallback: 'Customer name unavailable',
  );

  bool _isCompletedMaintenance(Map<String, Object?> record) {
    final status = _stringValue(record['serviceStatus']).toLowerCase();
    return status == 'done' || status == 'completed';
  }

  bool _isActiveRental(Map<String, Object?> record) {
    final status = _stringValue(record['status']).toLowerCase();
    return status != 'cancelled' && status != 'canceled';
  }

  DateTime? _dateValue(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  String _displayDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';

  String _displayDateTime(DateTime? value) {
    if (value == null) return 'Not set';
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final meridiem = value.hour >= 12 ? 'PM' : 'AM';
    return '${_displayDate(value)} at $hour:$minute $meridiem';
  }

  String _displayStatus(String value) {
    final spaced = value
        .replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match[1]} ${match[2]}',
        )
        .replaceAll('_', ' ')
        .trim();
    if (spaced.isEmpty) return 'Not set';
    return spaced
        .split(RegExp(r'\s+'))
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  static DateTime _initialReportDate(DateTime? supplied) {
    if (supplied != null) return _dateOnly(supplied);
    return _dateOnly(DateTime.now());
  }

  static DateTime _normalizeDate(DateTime date, ReportPeriod period) =>
      switch (period) {
        ReportPeriod.daily => _dateOnly(date),
        ReportPeriod.monthly => DateTime(date.year, date.month),
        ReportPeriod.yearly => DateTime(date.year),
      };

  static bool _sameDate(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static int? _integerValue(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text.trim()),
    _ => null,
  };

  static double _numberValue(Object? value) {
    final parsed = switch (value) {
      num number => number.toDouble(),
      String text => double.tryParse(text),
      _ => null,
    };
    return parsed != null && parsed.isFinite ? parsed : 0;
  }

  static String _stringValue(Object? value, {String fallback = ''}) =>
      value is String && value.isNotEmpty ? value : fallback;

  static String _fullDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _shortMonthNames = [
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
}

class _VehicleInfo {
  const _VehicleInfo({
    required this.plate,
    required this.model,
    required this.category,
  });

  final String plate;
  final String model;
  final String category;
}

class _SummaryTotals {
  const _SummaryTotals({
    required this.totalRentals,
    required this.totalRevenue,
    required this.outstandingPayments,
    required this.maintenanceCost,
  });

  final int totalRentals;
  final double totalRevenue;
  final double outstandingPayments;
  final double maintenanceCost;
}
