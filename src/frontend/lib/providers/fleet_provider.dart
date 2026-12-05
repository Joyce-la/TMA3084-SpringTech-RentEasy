import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../mock_data/vehicles.dart';
import '../services/fleet_api_client.dart';

class FleetProvider extends ChangeNotifier {
  FleetProvider({
    List<VehicleData>? initialVehicles,
    FleetApiClient? apiClient,
    bool loadFromApi = false,
  }) : _apiClient = apiClient,
       _vehicles = List<VehicleData>.from(
         initialVehicles ?? (apiClient == null ? mockVehicles : const []),
       ),
       _isLoading = loadFromApi && apiClient != null {
    if (_isLoading) unawaited(refresh());
  }

  final FleetApiClient? _apiClient;
  final List<VehicleData> _vehicles;
  String _searchQuery = '';
  VehicleStatus? _selectedStatus;
  bool _isLoading;
  String? _errorMessage;

  List<VehicleData> get vehicles =>
      UnmodifiableListView<VehicleData>(_vehicles);
  String get searchQuery => _searchQuery;
  VehicleStatus? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> refresh() async {
    final apiClient = _apiClient;
    if (apiClient == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final vehicles = await apiClient.getVehicles();
      _vehicles
        ..clear()
        ..addAll(vehicles);
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> uploadVehiclePhoto(XFile file) {
    final apiClient = _apiClient;
    if (apiClient == null) {
      throw const FleetApiException('Photo upload requires the Fleet API.');
    }
    return apiClient.uploadVehiclePhoto(file);
  }

  Future<VehicleData> getVehicleDetails(VehicleData vehicle) async {
    final apiClient = _apiClient;
    final id = vehicle.vehicleId;
    if (apiClient == null || id == null) return vehicle;

    final detailed = await apiClient.getVehicle(id);
    _replaceVehicle(detailed);
    notifyListeners();
    return detailed;
  }

  List<VehicleData> get visibleVehicles {
    final query = _searchQuery.trim().toLowerCase();
    return _vehicles.where((vehicle) {
      final matchesStatus =
          _selectedStatus == null || vehicle.status == _selectedStatus;
      final matchesSearch =
          query.isEmpty ||
          vehicle.plateNumber.toLowerCase().contains(query) ||
          vehicle.name.toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedStatus(VehicleStatus? status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    notifyListeners();
  }

  int countFor(VehicleStatus? status) {
    if (status == null) return _vehicles.length;
    return _vehicles.where((vehicle) => vehicle.status == status).length;
  }

  Future<void> addVehicle(VehicleData vehicle) async {
    if (hasPlate(vehicle.plateNumber)) {
      if (_apiClient == null) return;
      throw const FleetApiException('Plate number already exists.');
    }
    final apiClient = _apiClient;
    final created = apiClient == null
        ? vehicle
        : await apiClient.createVehicle(vehicle);
    _vehicles.add(created);
    notifyListeners();
  }

  Future<void> updateVehicle(VehicleData vehicle) async {
    final index = _indexOf(vehicle);
    if (index == -1) return;
    if (identical(_vehicles[index], vehicle)) return;
    final apiClient = _apiClient;
    _vehicles[index] = apiClient == null
        ? vehicle
        : await apiClient.updateVehicle(vehicle);
    notifyListeners();
  }

  Future<void> removeVehicle(String plateNumber) async {
    final exists = _vehicles.any(
      (vehicle) => vehicle.plateNumber == plateNumber,
    );
    if (!exists) return;
    final vehicle = _vehicles.firstWhere(
      (item) => item.plateNumber == plateNumber,
    );
    final apiClient = _apiClient;
    if (apiClient != null) {
      final id = vehicle.vehicleId;
      if (id == null) {
        throw const FleetApiException('This vehicle has no database ID.');
      }
      await apiClient.deleteVehicle(id);
    }
    _vehicles.removeWhere((vehicle) => vehicle.plateNumber == plateNumber);
    notifyListeners();
  }

  void _replaceVehicle(VehicleData vehicle) {
    final index = _indexOf(vehicle);
    if (index == -1) {
      _vehicles.add(vehicle);
    } else {
      _vehicles[index] = vehicle;
    }
  }

  int _indexOf(VehicleData vehicle) => _vehicles.indexWhere(
    (item) => vehicle.vehicleId != null && item.vehicleId != null
        ? item.vehicleId == vehicle.vehicleId
        : item.plateNumber == vehicle.plateNumber,
  );

  bool hasPlate(String plateNumber, {String? except}) {
    final plate = _normalize(plateNumber);
    return _vehicles.any(
      (v) =>
          _normalize(v.plateNumber) == plate &&
          _normalize(v.plateNumber) != _normalize(except ?? ''),
    );
  }

  static String _normalize(String plate) =>
      plate.replaceAll(' ', '').toUpperCase();
}
