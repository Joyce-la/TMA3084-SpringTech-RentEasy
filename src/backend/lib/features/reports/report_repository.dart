import 'package:backend/database/database.dart';
import 'package:backend/features/payments/database_row.dart';

/// Reads a current snapshot from Railway MySQL without using bundled fixtures.
class ReportRepository {
  /// Creates a repository backed by the shared MySQL connection pool.
  const ReportRepository();

  /// Returns report source tables with field names expected by Flutter.
  Future<Map<String, Object?>> snapshot() =>
      DatabaseConnection.pool.transactional((connection) async {
        final vehicles = await connection.execute('''
      SELECT vehicle_id AS vehicleId, plate_no AS plateNo, model, category
      FROM vehicles
      ORDER BY vehicle_id
      ''');
        final rentals = await connection.execute('''
      SELECT r.rental_id AS rentalId, r.vehicle_id AS vehicleId,
             c.full_name AS customerName,
             r.start_datetime AS pickupDateTime,
             r.end_datetime AS returnDateTime,
             r.rental_total AS rentalTotal, r.status
      FROM rentals r
      INNER JOIN customers c ON c.customer_id = r.customer_id
      ORDER BY r.start_datetime, r.rental_id
      ''');
        final invoices = await connection.execute('''
      SELECT invoice_id AS invoiceId, rental_id AS rentalId,
             invoice_no AS invoiceNo, rental_total AS rentalTotal,
             deposit_amount AS depositAmount, total_amount AS totalAmount,
             paid_amount AS paidAmount, payment_status AS paymentStatus,
             issue_date AS issueDate
      FROM invoices
      ORDER BY issue_date, invoice_id
      ''');
        final payments = await connection.execute('''
      SELECT payment_id AS paymentId, invoice_id AS invoiceId,
             deposit_id AS depositId, payment_type AS paymentType,
             payment_amount AS paymentAmount, payment_method AS paymentMethod,
             payment_date_time AS paymentDateTime,
             receipt_number AS receiptNumber
      FROM payments
      ORDER BY payment_date_time, payment_id
      ''');
        final maintenance = await connection.execute('''
      SELECT maintenance_id AS maintenanceId, vehicle_id AS vehicleId,
             service_category AS serviceCategory, service_type AS serviceType,
             start_date AS startDate, end_date AS endDate,
             completed_date AS completedDate, service_status AS serviceStatus,
             cost, workshop_name AS workshop, description
      FROM maintenances
      ORDER BY start_date, maintenance_id
      ''');

        return {
          'Vehicle': vehicles.rows
              .map((row) => serializeDatabaseRow(row.typedAssoc()))
              .toList(growable: false),
          'Rental': rentals.rows
              .map((row) => serializeDatabaseRow(row.typedAssoc()))
              .toList(growable: false),
          'Invoice': invoices.rows
              .map((row) => serializeDatabaseRow(row.typedAssoc()))
              .toList(growable: false),
          'Payment': payments.rows
              .map((row) => serializeDatabaseRow(row.typedAssoc()))
              .toList(growable: false),
          'Maintenance': maintenance.rows
              .map((row) => serializeDatabaseRow(row.typedAssoc()))
              .toList(growable: false),
        };
      });
}
