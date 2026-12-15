import 'package:flutter/foundation.dart';
import 'package:src/models/rental.dart';
import 'package:src/models/vehicle.dart';

class RentalProvider extends ChangeNotifier {
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );
  RentalStatus? _selectedStatus; // null means "All"
  String _searchQuery = '';
  final List<RentalData> _rentals = [];

  // Date range picked on the calendar (date-only values, end inclusive).
  DateTime? _rangeStart;
  DateTime? _rangeEnd;

  DateTime get selectedDate => _selectedDate;
  DateTime get focusedMonth => _focusedMonth;
  RentalStatus? get selectedStatus => _selectedStatus;
  String get searchQuery => _searchQuery;
  List<RentalData> get rentals => List.unmodifiable(_rentals);
  DateTime? get rangeStart => _rangeStart;
  DateTime? get rangeEnd => _rangeEnd;

  bool get isPickingEndDate => _rangeStart != null && _rangeEnd == null;

  /// Rentals that overlap the selected range (or the selected day when no
  /// range is complete yet).
  List<RentalData> get rentalsForSelectedDate {
    final start = _rangeStart ?? _selectedDate;
    final endExclusive = (_rangeEnd ?? start).add(const Duration(days: 1));
    return _rentals
        .where(
          (r) =>
              r.pickupDateTime.isBefore(endExclusive) &&
              r.returnDateTime.isAfter(start),
        )
        .toList();
  }

  int countForStatus(RentalStatus? status) {
    final baseList = rentalsForSelectedDate;
    if (status == null) return baseList.length;
    return baseList.where((r) => r.status == status).length;
  }

  List<RentalData> get filteredRentals {
    final q = _searchQuery.trim().toLowerCase();
    return rentalsForSelectedDate.where((r) {
      final matchesStatus =
          _selectedStatus == null || r.status == _selectedStatus;
      final matchesSearch =
          q.isEmpty ||
          r.rentalId.toLowerCase().contains(q) ||
          r.customerName.toLowerCase().contains(q) ||
          r.plateNumber.toLowerCase().contains(q) ||
          r.vehicleName.toLowerCase().contains(q);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  bool isVehicleAvailable({
    required String plateNumber,
    required DateTime pickupDateTime,
    required DateTime returnDateTime,
    String? excludeRentalId,
  }) {
    if (!returnDateTime.isAfter(pickupDateTime)) return false;

    for (final r in _rentals) {
      if (excludeRentalId != null && r.rentalId == excludeRentalId) continue;
      if (r.plateNumber.toLowerCase() != plateNumber.toLowerCase()) continue;
      if (r.status == RentalStatus.returned || r.status == RentalStatus.done) {
        continue;
      }
      final overlaps =
          pickupDateTime.isBefore(r.returnDateTime) &&
          returnDateTime.isAfter(r.pickupDateTime);
      if (overlaps) return false;
    }
    return true;
  }

  bool selectRangeDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = _rangeStart;
    if (start == null || _rangeEnd != null || day.isBefore(start)) {
      _rangeStart = day;
      _rangeEnd = null;
    } else {
      _rangeEnd = day;
    }
    _selectedDate = _rangeStart!;
    _focusedMonth = DateTime(day.year, day.month, 1);
    notifyListeners();
    return _rangeEnd != null;
  }

  void clearRange() {
    _rangeStart = null;
    _rangeEnd = null;
    notifyListeners();
  }

  /// Vehicles free for the whole selected range: not in maintenance or
  /// unavailable, not rented today if the range includes today, and with no
  /// overlapping booking. Returns an empty list until a range is complete.
  List<VehicleData> availableVehiclesForRange(
    List<VehicleData> fleet, {
    DateTime? now,
  }) {
    final start = _rangeStart;
    final end = _rangeEnd;
    if (start == null || end == null) return const [];

    final pickup = start;
    final returnTime = end.add(const Duration(days: 1));
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final includesToday = !today.isBefore(start) && !today.isAfter(end);

    return fleet.where((v) {
      if (v.status == VehicleStatus.maintenance ||
          v.status == VehicleStatus.unavailable) {
        return false;
      }
      if (includesToday && v.status == VehicleStatus.rented) return false;
      return isVehicleAvailable(
        plateNumber: v.plateNumber,
        pickupDateTime: pickup,
        returnDateTime: returnTime,
      );
    }).toList();
  }

  void selectDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    _focusedMonth = DateTime(date.year, date.month, 1);
    notifyListeners();
  }

  void changeMonth(int monthOffset) {
    _focusedMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + monthOffset,
      1,
    );
    notifyListeners();
  }

  void selectStatus(RentalStatus? status) {
    _selectedStatus = status;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  bool addRental(RentalData rental) {
    final available = isVehicleAvailable(
      plateNumber: rental.plateNumber,
      pickupDateTime: rental.pickupDateTime,
      returnDateTime: rental.returnDateTime,
    );
    if (!available) return false;

    final nextNumber = _rentals.length + 1;
    final formattedId = 'RNT-${nextNumber.toString().padLeft(4, '0')}';
    _rentals.insert(0, _copyRental(rental, rentalId: formattedId));
    notifyListeners();
    return true;
  }

  bool updateRental(RentalData updated) {
    final index = _rentals.indexWhere((r) => r.rentalId == updated.rentalId);
    if (index == -1) return false;

    final available = isVehicleAvailable(
      plateNumber: updated.plateNumber,
      pickupDateTime: updated.pickupDateTime,
      returnDateTime: updated.returnDateTime,
      excludeRentalId: updated.rentalId,
    );
    if (!available) return false;

    _rentals[index] = updated;
    notifyListeners();
    return true;
  }

  void updateStatus(String rentalId, RentalStatus newStatus) {
    final index = _rentals.indexWhere((r) => r.rentalId == rentalId);
    if (index == -1) return;
    _rentals[index] = _copyRental(_rentals[index], status: newStatus);
    notifyListeners();
  }

  void updatePaymentStatus(String rentalId, PaymentStatus newPaymentStatus) {
    final index = _rentals.indexWhere((r) => r.rentalId == rentalId);
    if (index == -1) return;
    _rentals[index] = _copyRental(
      _rentals[index],
      paymentStatus: newPaymentStatus,
    );
    notifyListeners();
  }

  void removeRental(String rentalId) {
    _rentals.removeWhere((r) => r.rentalId == rentalId);
    notifyListeners();
  }

  RentalData _copyRental(
    RentalData source, {
    String? rentalId,
    RentalStatus? status,
    PaymentStatus? paymentStatus,
  }) {
    return RentalData(
      rentalId: rentalId ?? source.rentalId,
      customerName: source.customerName,
      icPassport: source.icPassport,
      phoneNumber: source.phoneNumber,
      emergencyContact: source.emergencyContact,
      vehicleName: source.vehicleName,
      plateNumber: source.plateNumber,
      rentalRatePerDay: source.rentalRatePerDay,
      pickupDateTime: source.pickupDateTime,
      returnDateTime: source.returnDateTime,
      deposit: source.deposit,
      deliveryFee: source.deliveryFee,
      outstationFee: source.outstationFee,
      addOnsFee: source.addOnsFee,
      discount: source.discount,
      driverName: source.driverName,
      driverPhone: source.driverPhone,
      driverFee: source.driverFee,
      uploadedFileName: source.uploadedFileName,
      status: status ?? source.status,
      paymentStatus: paymentStatus ?? source.paymentStatus,
    );
  }
}
