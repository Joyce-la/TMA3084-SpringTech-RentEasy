import 'package:backend/database/database.dart';

/// Persistence contract used by the Maintenance routes and their tests.
abstract interface class MaintenanceStore {
  /// Returns all maintenance records ordered by their start dates.
  Future<List<Map<String, Object?>>> getAll();

  /// Returns a maintenance record by its database ID, or `null` if missing.
  Future<Map<String, Object?>?> getById(int id);

  /// Checks whether a vehicle exists for a maintenance record.
  Future<bool> vehicleExists(int vehicleId);

  /// Inserts a maintenance record and returns its generated database ID.
  Future<int> create(Map<String, Object?> maintenance);

  /// Replaces the editable fields of a maintenance record.
  Future<void> update(int id, Map<String, Object?> maintenance);

  /// Deletes a maintenance record and reports whether a row was removed.
  Future<bool> delete(int id);
}

/// Reads and writes maintenance records in the existing `maintenances` table.
class MaintenanceRepository implements MaintenanceStore {
  /// Creates a repository backed by the shared MySQL connection pool.
  const MaintenanceRepository();

  static const _columns = '''
    maintenance_id,
    vehicle_id,
    service_category,
    service_type,
    start_date,
    end_date,
    completed_date,
    service_status,
    cost,
    workshop_name,
    description,
    created_at,
    updated_at
  ''';

  @override
  Future<List<Map<String, Object?>>> getAll() async {
    final result = await DatabaseConnection.pool.execute(
      'SELECT $_columns FROM maintenances '
      'ORDER BY start_date DESC, maintenance_id DESC',
    );
    return result.rows.map((row) => _serialize(row.assoc())).toList();
  }

  @override
  Future<Map<String, Object?>?> getById(int id) async {
    final result = await DatabaseConnection.pool.execute(
      'SELECT $_columns FROM maintenances WHERE maintenance_id = :id LIMIT 1',
      {'id': id},
    );
    if (result.rows.isEmpty) return null;
    return _serialize(result.rows.first.assoc());
  }

  @override
  Future<bool> vehicleExists(int vehicleId) async {
    final result = await DatabaseConnection.pool.execute(
      'SELECT vehicle_id FROM vehicles WHERE vehicle_id = :id LIMIT 1',
      {'id': vehicleId},
    );
    return result.rows.isNotEmpty;
  }

  @override
  Future<int> create(Map<String, Object?> maintenance) async {
    final result = await DatabaseConnection.pool.execute(
      '''
      INSERT INTO maintenances (
        vehicle_id, service_category, service_type, start_date, end_date,
        completed_date, service_status, cost, workshop_name, description
      ) VALUES (
        :vehicle_id, :service_category, :service_type, :start_date, :end_date,
        :completed_date, :service_status, :cost, :workshop_name, :description
      )
      ''',
      maintenance,
    );
    return result.lastInsertID.toInt();
  }

  @override
  Future<void> update(int id, Map<String, Object?> maintenance) async {
    await DatabaseConnection.pool.execute(
      '''
      UPDATE maintenances
      SET vehicle_id = :vehicle_id,
          service_category = :service_category,
          service_type = :service_type,
          start_date = :start_date,
          end_date = :end_date,
          completed_date = :completed_date,
          service_status = :service_status,
          cost = :cost,
          workshop_name = :workshop_name,
          description = :description
      WHERE maintenance_id = :id
      ''',
      {...maintenance, 'id': id},
    );
  }

  @override
  Future<bool> delete(int id) async {
    final result = await DatabaseConnection.pool.execute(
      'DELETE FROM maintenances WHERE maintenance_id = :id',
      {'id': id},
    );
    return result.affectedRows > BigInt.zero;
  }

  static Map<String, Object?> _serialize(Map<String, dynamic> row) => {
    for (final entry in row.entries)
      entry.key: switch (entry.key) {
        'start_date' ||
        'end_date' ||
        'completed_date' => _dateOnlyValue(entry.value),
        'cost' => _decimalValue(entry.value),
        _ => _timestampValue(entry.value),
      },
  };

  static Object? _dateOnlyValue(Object? value) {
    if (value is DateTime) {
      return '${value.year.toString().padLeft(4, '0')}-'
          '${value.month.toString().padLeft(2, '0')}-'
          '${value.day.toString().padLeft(2, '0')}';
    }
    return value?.toString();
  }

  static Object? _decimalValue(Object? value) => switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text) ?? text,
    _ => value,
  };

  static Object? _timestampValue(Object? value) => switch (value) {
    DateTime date => date.toIso8601String(),
    BigInt number => number.toInt(),
    _ => value,
  };
}
