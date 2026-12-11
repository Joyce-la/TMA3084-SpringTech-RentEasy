import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/vehicle.dart';

typedef IdTokenProvider = Future<String?> Function();

class FleetApiException implements Exception {
  const FleetApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class FleetApiClient {
  FleetApiClient({http.Client? client, String? baseUrl, this.idTokenProvider})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? _defaultBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  final IdTokenProvider? idTokenProvider;

  static const _configuredBaseUrl = String.fromEnvironment(
    'FLEET_API_BASE_URL',
  );

  static String get _defaultBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  Future<List<VehicleData>> getVehicles() async {
    final data = await _request('GET', '/vehicles');
    if (data is! List) {
      throw const FleetApiException('The vehicle list response is invalid.');
    }
    return data.map((item) => _vehicleFromJson(_asMap(item))).toList();
  }

  Future<VehicleData> getVehicle(int id) async {
    final data = await _request('GET', '/vehicles/$id');
    return _vehicleFromJson(_asMap(data));
  }

  Future<VehicleData> createVehicle(VehicleData vehicle) async {
    final data = await _request(
      'POST',
      '/vehicles',
      body: _vehicleToJson(vehicle),
    );
    return _vehicleFromJson(_asMap(data));
  }

  Future<VehicleData> updateVehicle(VehicleData vehicle) async {
    final id = vehicle.vehicleId;
    if (id == null) {
      throw const FleetApiException('This vehicle has no database ID.');
    }
    final data = await _request(
      'PUT',
      '/vehicles/$id',
      body: _vehicleToJson(vehicle),
    );
    return _vehicleFromJson(_asMap(data));
  }

  Future<void> deleteVehicle(int id) async {
    await _request('DELETE', '/vehicles/$id');
  }

  Future<String> uploadVehiclePhoto(XFile file) async {
    final data = await _request(
      'POST',
      '/vehicles/photo',
      body: {
        'filename': file.name,
        'image_base64': base64Encode(await file.readAsBytes()),
      },
      timeout: const Duration(seconds: 60),
    );
    final photoUrl = _asMap(data)['photo_url']?.toString();
    if (photoUrl == null || photoUrl.isEmpty) {
      throw const FleetApiException('The photo upload response is invalid.');
    }
    return photoUrl;
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    final token = await idTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final uri = Uri.parse('${_baseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
    final encodedBody = body == null ? null : jsonEncode(body);
    final response = switch (method) {
      'GET' => await _client.get(uri, headers: headers).timeout(timeout),
      'POST' =>
        await _client
            .post(uri, headers: headers, body: encodedBody)
            .timeout(timeout),
      'PUT' =>
        await _client
            .put(uri, headers: headers, body: encodedBody)
            .timeout(timeout),
      'DELETE' => await _client.delete(uri, headers: headers).timeout(timeout),
      _ => throw ArgumentError.value(method, 'method'),
    };

    final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message']?.toString()
          : null;
      throw FleetApiException(
        message ?? 'Fleet request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw const FleetApiException('The Fleet API response is invalid.');
    }
    return decoded['data'];
  }

  Map<String, Object?> _vehicleToJson(VehicleData vehicle) => {
    'plate_no': vehicle.plateNumber,
    'model': vehicle.name,
    'category': vehicle.type,
    'status': vehicle.status.name,
    'insurance_no': vehicle.insuranceNumber,
    'insurance_expiry_date': _dateOnly(vehicle.insuranceExpiry),
    'road_tax_expiry_date': _dateOnly(vehicle.roadTaxExpiry),
    'photo_url': _isRemotePhoto(vehicle.photoPath) ? vehicle.photoPath : null,
  };

  VehicleData _vehicleFromJson(Map<String, dynamic> json) {
    final maintenance = (json['maintenance_records'] as List? ?? const [])
        .map((item) => _maintenanceFromJson(_asMap(item)))
        .toList(growable: false);
    final status = VehicleStatus.values.firstWhere(
      (value) => value.name == json['status'],
      orElse: () =>
          throw FleetApiException('Unknown vehicle status: ${json['status']}.'),
    );

    return VehicleData(
      vehicleId: _toInt(json['vehicle_id']),
      plateNumber: json['plate_no']?.toString() ?? '',
      name: json['model']?.toString() ?? '',
      type: json['category']?.toString() ?? '',
      status: status,
      insuranceNumber: json['insurance_no']?.toString() ?? '',
      insuranceCompany: '',
      insuranceExpiry: _parseDate(json['insurance_expiry_date']),
      roadTaxExpiry: _parseDate(json['road_tax_expiry_date']),
      maintenanceRecords: maintenance,
      serviceCount: _toInt(json['service_count']),
      photoPath: json['photo_url']?.toString(),
    );
  }

  static bool _isRemotePhoto(String? value) {
    if (value == null) return false;
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  MaintenanceData _maintenanceFromJson(Map<String, dynamic> json) {
    // Maintenance records use start_date/completed_date. Accept the former
    // service_date field too so older API responses remain readable.
    final serviceDate = _parseDate(json['start_date'] ?? json['service_date']);
    final completionDate = _parseDate(json['completed_date']);
    final endDate = _parseDate(json['end_date']);
    final cost = json['cost'];
    return MaintenanceData(
      serviceType: json['service_type']?.toString() ?? '',
      startDate: serviceDate == null ? '-' : _displayDate(serviceDate),
      endDate: completionDate == null
          ? endDate == null
                ? null
                : _displayDate(endDate)
          : _displayDate(completionDate),
      cost: cost is num ? cost.toDouble() : double.tryParse('$cost') ?? 0,
      description: json['description']?.toString() ?? '',
      workshop: json['workshop_name']?.toString() ?? 'Workshop not specified',
      status: switch (json['service_status']?.toString()) {
        'done' => MaintenanceStatus.completed,
        'in_progress' => MaintenanceStatus.inProgress,
        'scheduled' || 'overdue' => MaintenanceStatus.scheduled,
        _ => MaintenanceStatus.unknown,
      },
    );
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FleetApiException('The Fleet API returned invalid data.');
  }

  static int? _toInt(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text),
    _ => null,
  };

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static String? _dateOnly(DateTime? value) {
    if (value == null) return null;
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  static String _displayDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
