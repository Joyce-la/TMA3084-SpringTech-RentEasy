import 'package:backend/database/database.dart';

/// Reads and writes vehicle records in the `vehicles` table.
class VehicleRepository {
  /// Creates a repository that uses the shared MySQL connection pool.
  const VehicleRepository();

  static const _columns = '''
    vehicle_id,
    plate_no,
    model,
    category,
    status,
    insurance_no,
    insurance_expiry_date,
    road_tax_expiry_date,
    photo_url,
    created_at,
    updated_at
  ''';

  /// Returns every vehicle and its maintenance count.
  Future<List<Map<String, Object?>>> getAll() async {
    final result = await DatabaseConnection.pool.execute(
      '''
      SELECT $_columns,
        (SELECT COUNT(*) FROM maintenances m
         WHERE m.vehicle_id = vehicles.vehicle_id) AS service_count
      FROM vehicles
      ORDER BY vehicle_id
      ''',
    );
    return result.rows.map((row) => _serialize(row.assoc())).toList();
  }

  /// Returns a vehicle with its maintenance records, or `null` if missing.
  Future<Map<String, Object?>?> getById(int id) async {
    final result = await DatabaseConnection.pool.execute(
      'SELECT $_columns FROM vehicles WHERE vehicle_id = :id LIMIT 1',
      {'id': id},
    );
    if (result.rows.isEmpty) return null;
    final vehicle = _serialize(result.rows.first.assoc());
    final maintenanceResult = await DatabaseConnection.pool.execute(
      '''
      SELECT maintenance_id, vehicle_id, service_category, service_type,
             start_date, end_date, completed_date, service_status,
             cost, workshop_name, description, created_at, updated_at
      FROM maintenances
      WHERE vehicle_id = :id
      ORDER BY start_date DESC, maintenance_id DESC
      ''',
      {'id': id},
    );
    return {
      ...vehicle,
      'maintenance_records': maintenanceResult.rows
          .map((row) => _serialize(row.assoc()))
          .toList(),
    };
  }

  /// Checks for a matching plate, optionally excluding one vehicle ID.
  Future<bool> plateExists(String plateNo, {int? exceptId}) async {
    final result = await DatabaseConnection.pool.execute(
      '''
      SELECT vehicle_id FROM vehicles
      WHERE UPPER(REPLACE(plate_no, ' ', '')) =
            UPPER(REPLACE(:plate_no, ' ', ''))
      ${exceptId == null ? '' : 'AND vehicle_id <> :except_id '}
      LIMIT 1
      ''',
      {
        'plate_no': plateNo,
        if (exceptId != null) 'except_id': exceptId,
      },
    );
    return result.rows.isNotEmpty;
  }

  /// Inserts a vehicle and returns its generated ID.
  Future<int> create(Map<String, Object?> vehicle) async {
    final result = await DatabaseConnection.pool.execute(
      '''
      INSERT INTO vehicles (
        plate_no, model, category, status, insurance_no,
        insurance_expiry_date, road_tax_expiry_date, photo_url
      ) VALUES (
        :plate_no, :model, :category, :status, :insurance_no,
        :insurance_expiry_date, :road_tax_expiry_date, :photo_url
      )
      ''',
      vehicle,
    );
    return result.lastInsertID.toInt();
  }

  /// Updates a vehicle by its ID.
  Future<void> update(int id, Map<String, Object?> vehicle) async {
    await DatabaseConnection.pool.execute(
      '''
      UPDATE vehicles
      SET plate_no = :plate_no,
          model = :model,
          category = :category,
          status = :status,
          insurance_no = :insurance_no,
          insurance_expiry_date = :insurance_expiry_date,
          road_tax_expiry_date = :road_tax_expiry_date,
          photo_url = :photo_url
      WHERE vehicle_id = :id
      ''',
      {...vehicle, 'id': id},
    );
  }

  /// Deletes maintenance records and their vehicle in one transaction.
  Future<bool> delete(int id) async {
    return DatabaseConnection.pool.transactional((connection) async {
      await connection.execute(
        'DELETE FROM maintenances WHERE vehicle_id = :id',
        {'id': id},
      );
      final result = await connection.execute(
        'DELETE FROM vehicles WHERE vehicle_id = :id',
        {'id': id},
      );
      return result.affectedRows > BigInt.zero;
    });
  }

  static Map<String, Object?> _serialize(Map<String, dynamic> row) => {
    for (final entry in row.entries)
      entry.key: switch (entry.value) {
        final DateTime value => value.toIso8601String(),
        _ => entry.value,
      },
  };
}
