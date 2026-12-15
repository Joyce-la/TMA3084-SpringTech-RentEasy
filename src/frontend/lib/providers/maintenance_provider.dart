import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../mock_data/database_records.dart';
import '../mock_data/maintenance_records.dart';
import '../mock_data/vehicles.dart';
import '../models/maintenance_record.dart';
import '../services/maintenance_api_client.dart';
import 'fleet_provider.dart';

class MaintenanceProvider extends ChangeNotifier {
  MaintenanceProvider({
    List<MaintenanceRecord>? initialRecords,
    List<VehicleData>? initialVehicles,
    MaintenanceApiClient? apiClient,
    FleetProvider? fleetProvider,
    bool loadFromApi = false,
  }) : _records = List<MaintenanceRecord>.from(
         initialRecords ??
             (loadFromApi && apiClient != null
                 ? const []
                 : mockMaintenanceRecords),
       ),
       _vehicles = List<VehicleData>.from(initialVehicles ?? mockVehicles),
       _apiClient = apiClient,
       _isLoading = loadFromApi && apiClient != null {
    _fleetProvider = fleetProvider;
    _fleetProvider?.addListener(_onFleetChanged);
    if (_isLoading) unawaited(refresh());
  }

  final List<MaintenanceRecord> _records;
  final List<VehicleData> _vehicles;
  final MaintenanceApiClient? _apiClient;
  late final FleetProvider? _fleetProvider;
  String _searchQuery = '';
  String _selectedStatus = 'All';
  bool _isLoading;
  String? _errorMessage;

  List<MaintenanceRecord> get records =>
      UnmodifiableListView<MaintenanceRecord>(_records);
  List<VehicleData> get vehicles =>
      UnmodifiableListView<VehicleData>(_fleetProvider?.vehicles ?? _vehicles);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get usesApi => _apiClient != null;
  String get searchQuery => _searchQuery;
  String get selectedStatus => _selectedStatus;
  int get nextMaintenanceId => _records.isEmpty
      ? 1
      : _records
                .map((record) => record.maintenanceId)
                .reduce((a, b) => a > b ? a : b) +
            1;

  Future<void> refresh() async {
    final apiClient = _apiClient;
    if (apiClient == null) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final records = await apiClient.getAll();
      _records
        ..clear()
        ..addAll(records);
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onFleetChanged() => notifyListeners();

  @override
  void dispose() {
    _fleetProvider?.removeListener(_onFleetChanged);
    super.dispose();
  }

  List<MaintenanceRecord> get visibleRecords {
    final query = _searchQuery.trim().toLowerCase();
    final records = _records.where((record) {
      final statusMatches =
          _selectedStatus == 'All' || statusFor(record) == _selectedStatus;
      final vehicle = vehicleFor(record.vehicleId);
      final searchable =
          '${record.serviceType} ${vehicle?.plateNumber ?? ''} '
                  '${vehicle?.name ?? ''}'
              .toLowerCase();
      return statusMatches && (query.isEmpty || searchable.contains(query));
    }).toList();
    records.sort((first, second) {
      final priority =
          _priority(statusFor(first)) - _priority(statusFor(second));
      if (priority != 0) return priority;
      return first.startDate.compareTo(second.startDate);
    });
    return records;
  }

  int _priority(String status) => switch (status) {
    'Overdue' => 0,
    'In Progress' => 1,
    'Scheduled' => 2,
    'Done' => 3,
    _ => 4,
  };

  VehicleData? vehicleFor(int vehicleId) {
    final fleetVehicle = _fleetProvider == null
        ? null
        : vehicles
              .where((vehicle) => vehicle.vehicleId == vehicleId)
              .firstOrNull;
    if (fleetVehicle != null) return fleetVehicle;
    if (_fleetProvider != null) return null;
    final vehicleRows = mockDatabase['Vehicle'] ?? const [];
    final row = vehicleRows.cast<Map<String, Object?>>().firstWhere(
      (record) => record['vehicleId'] == vehicleId,
      orElse: () => const <String, Object?>{},
    );
    final plateNumber = row['plateNo'];
    if (plateNumber is String) {
      for (final vehicle in _vehicles) {
        if (vehicle.plateNumber == plateNumber) return vehicle;
      }
    }
    final fallbackIndex = vehicleId - 1;
    return fallbackIndex >= 0 && fallbackIndex < _vehicles.length
        ? _vehicles[fallbackIndex]
        : null;
  }

  int? vehicleIdFor(VehicleData vehicle) {
    if (_fleetProvider != null) return vehicle.vehicleId;
    final vehicleRows = mockDatabase['Vehicle'] ?? const [];
    for (final row in vehicleRows.cast<Map<String, Object?>>()) {
      if (row['plateNo'] == vehicle.plateNumber) {
        final id = row['vehicleId'];
        return id is int ? id : null;
      }
    }
    final fallbackIndex = _vehicles.indexWhere(
      (candidate) => candidate.plateNumber == vehicle.plateNumber,
    );
    return fallbackIndex == -1 ? null : fallbackIndex + 1;
  }

  String statusFor(MaintenanceRecord record, {DateTime? now}) {
    if (record.status == MaintenanceRecordStatus.completed) return 'Done';

    final today = _dateOnly(now ?? DateTime.now());
    final start = _dateOnly(record.startDate);
    final end = _dateOnly(record.endDate);
    if (today.isAfter(end)) return 'Overdue';
    if (record.category.isCompliance) return 'Scheduled';
    if (today.isBefore(start)) return 'Scheduled';
    return 'In Progress';
  }

  bool canMarkAsDone(MaintenanceRecord record, {DateTime? now}) {
    if (record.status == MaintenanceRecordStatus.completed) return false;
    final today = _dateOnly(now ?? DateTime.now());
    if (record.category.isCompliance) {
      final renewalWindowStart = _dateOnly(
        record.endDate.subtract(const Duration(days: 30)),
      );
      return !today.isBefore(renewalWindowStart);
    }
    final status = statusFor(record, now: now);
    return status == 'In Progress' || status == 'Overdue';
  }

  int countFor(String status) {
    if (status == 'All') return _records.length;
    return _records.where((record) => statusFor(record) == status).length;
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedStatus(String value) {
    if (_selectedStatus == value) return;
    _selectedStatus = value;
    notifyListeners();
  }

  bool addMaintenance(MaintenanceRecord record) {
    if (_records.any((item) => item.maintenanceId == record.maintenanceId)) {
      return false;
    }
    _records.add(record);
    notifyListeners();
    return true;
  }

  /// Persists a form submission remotely when an API client is configured,
  /// while retaining the existing local mock-data behavior for tests/demos.
  Future<MaintenanceRecord?> saveMaintenance(MaintenanceRecord record) async {
    if (_apiClient == null) {
      final exists = _records.any(
        (item) => item.maintenanceId == record.maintenanceId,
      );
      final saved = exists ? updateMaintenance(record) : addMaintenance(record);
      return saved ? record : null;
    }
    try {
      final serviceStatus = statusFor(record);
      final existing = _records.any(
        (item) => item.maintenanceId == record.maintenanceId,
      );
      final persisted = existing
          ? await _apiClient.update(record, serviceStatus: serviceStatus)
          : await _apiClient.create(record, serviceStatus: serviceStatus);
      _upsert(persisted);
      _errorMessage = null;
      notifyListeners();
      return persisted;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> markAsDoneRemote(
    int maintenanceId, {
    DateTime? completedDate,
  }) async {
    final record = _find(maintenanceId);
    if (record == null || !canMarkAsDone(record)) return false;
    if (_apiClient == null) {
      return markAsDone(maintenanceId, completedDate: completedDate);
    }
    final completed = _dateOnly(completedDate ?? DateTime.now());
    return _persistRemote(
      record.copyWith(
        status: MaintenanceRecordStatus.completed,
        completedDate: completed,
      ),
    );
  }

  Future<bool> reopenMaintenanceRemote(int maintenanceId) async {
    final record = _find(maintenanceId);
    if (record == null || record.status != MaintenanceRecordStatus.completed) {
      return false;
    }
    if (_apiClient == null) return reopenMaintenance(maintenanceId);
    return _persistRemote(
      record.copyWith(
        status: MaintenanceRecordStatus.scheduled,
        clearCompletedDate: true,
      ),
    );
  }

  Future<bool> removeMaintenanceRemote(int maintenanceId) async {
    if (_apiClient == null) return removeMaintenance(maintenanceId);
    try {
      await _apiClient.delete(maintenanceId);
      removeMaintenance(maintenanceId);
      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> _persistRemote(MaintenanceRecord record) async {
    try {
      final persisted = await _apiClient!.update(
        record,
        serviceStatus: statusFor(record),
      );
      _upsert(persisted);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      return false;
    }
  }

  MaintenanceRecord? _find(int id) =>
      _records.where((record) => record.maintenanceId == id).firstOrNull;

  void _upsert(MaintenanceRecord record) {
    final index = _records.indexWhere(
      (item) => item.maintenanceId == record.maintenanceId,
    );
    if (index == -1) {
      _records.add(record);
    } else {
      _records[index] = record;
    }
  }

  bool updateMaintenance(MaintenanceRecord record) {
    final index = _records.indexWhere(
      (item) => item.maintenanceId == record.maintenanceId,
    );
    if (index == -1) return false;
    _records[index] = record;
    notifyListeners();
    return true;
  }

  bool markAsDone(int maintenanceId, {DateTime? completedDate}) {
    final index = _records.indexWhere(
      (record) => record.maintenanceId == maintenanceId,
    );
    if (index == -1 || !canMarkAsDone(_records[index])) return false;
    _records[index] = _records[index].copyWith(
      status: MaintenanceRecordStatus.completed,
      completedDate: _dateOnly(completedDate ?? DateTime.now()),
    );
    notifyListeners();
    return true;
  }

  bool reopenMaintenance(int maintenanceId) {
    final index = _records.indexWhere(
      (record) => record.maintenanceId == maintenanceId,
    );
    if (index == -1 ||
        _records[index].status != MaintenanceRecordStatus.completed) {
      return false;
    }
    _records[index] = _records[index].copyWith(
      status: MaintenanceRecordStatus.scheduled,
      clearCompletedDate: true,
    );
    notifyListeners();
    return true;
  }

  bool removeMaintenance(int maintenanceId) {
    final exists = _records.any(
      (record) => record.maintenanceId == maintenanceId,
    );
    if (!exists) return false;
    _records.removeWhere((record) => record.maintenanceId == maintenanceId);
    notifyListeners();
    return true;
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
