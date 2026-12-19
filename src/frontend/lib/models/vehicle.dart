enum VehicleStatus { available, rented, maintenance, unavailable }

/// Vehicle categories offered by Fleet and used by Reports filters.
const List<String> vehicleCategoryOptions = [
  'Sedan',
  'Hatchback',
  'SUV',
  'MPV',
  'Pickup',
];

class VehicleData {
  const VehicleData({
    this.vehicleId,
    required this.plateNumber,
    required this.name,
    required this.type,
    required this.status,
    required this.insuranceNumber,
    required this.insuranceCompany,
    required this.insuranceExpiry,
    required this.roadTaxExpiry,
    required this.maintenanceRecords,
    this.serviceCount,
    this.photoPath,
  });

  final int? vehicleId;
  final String? photoPath;
  final String plateNumber;
  final String name;
  final String type;
  final VehicleStatus status;
  final String insuranceNumber;
  final String insuranceCompany;
  final DateTime? insuranceExpiry;
  final DateTime? roadTaxExpiry;
  final List<MaintenanceData> maintenanceRecords;
  final int? serviceCount;

  int get services => serviceCount ?? maintenanceRecords.length;

  int? get taxExpiryDays {
    final expiry = roadTaxExpiry;
    if (expiry == null) return null;
    final now = DateTime.now();
    final days = expiry
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return days <= 30 ? days : null;
  }
}

enum MaintenanceStatus { scheduled, inProgress, completed, unknown }

class MaintenanceData {
  const MaintenanceData({
    required this.serviceType,
    required this.startDate,
    required this.endDate,
    required this.cost,
    required this.description,
    required this.workshop,
    required this.status,
  });

  final String serviceType;
  final String startDate;
  final String? endDate;
  final double cost;
  final String description;
  final String workshop;
  final MaintenanceStatus status;
}
