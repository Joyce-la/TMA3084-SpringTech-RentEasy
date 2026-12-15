import 'package:backend/database/database.dart';

/// Executes the small, read-only query surface exposed to Gemini.
///
/// The model can choose a named operation and validated arguments; it cannot
/// provide SQL or select arbitrary tables/columns.
class AssistantDataTools {
  const AssistantDataTools();

  static const declarations = <Map<String, Object?>>[
    {
      'name': 'list_vehicles',
      'description':
          'List fleet vehicles, optionally filtered by status or category.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'status': {
            'type': 'STRING',
            'description': 'Optional vehicle status.',
          },
          'category': {
            'type': 'STRING',
            'description': 'Optional vehicle category.',
          },
        },
      },
    },
    {
      'name': 'get_maintenance_records',
      'description':
          'Find maintenance records, optionally by plate number or status.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'plate': {
            'type': 'STRING',
            'description': 'Optional exact or partial plate number.',
          },
          'status': {
            'type': 'STRING',
            'description': 'Optional service status.',
          },
        },
      },
    },
    {
      'name': 'get_fleet_report',
      'description':
          'Get fleet counts and maintenance cost totals. Supports optional date bounds for maintenance costs.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'start_date': {
            'type': 'STRING',
            'description': 'Optional inclusive YYYY-MM-DD date.',
          },
          'end_date': {
            'type': 'STRING',
            'description': 'Optional inclusive YYYY-MM-DD date.',
          },
          'category': {
            'type': 'STRING',
            'description': 'Optional vehicle category.',
          },
        },
      },
    },
    {
      'name': 'list_invoices',
      'description':
          'List invoices, optionally filtered by invoice number, plate number, or payment status.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'invoice': {
            'type': 'STRING',
            'description': 'Optional invoice number.',
          },
          'plate': {
            'type': 'STRING',
            'description': 'Optional exact or partial plate number.',
          },
          'status': {
            'type': 'STRING',
            'description': 'Optional unpaid, partially_paid, or paid status.',
          },
        },
      },
    },
    {
      'name': 'list_payments',
      'description':
          'List payment and refund records without reference numbers or customer details.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'invoice': {
            'type': 'STRING',
            'description': 'Optional invoice number.',
          },
          'plate': {
            'type': 'STRING',
            'description': 'Optional exact or partial plate number.',
          },
          'start_date': {
            'type': 'STRING',
            'description': 'Optional inclusive YYYY-MM-DD date.',
          },
          'end_date': {
            'type': 'STRING',
            'description': 'Optional inclusive YYYY-MM-DD date.',
          },
        },
      },
    },
    {
      'name': 'list_deposits',
      'description':
          'List deposits, optionally filtered by plate number or refundable status.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'plate': {
            'type': 'STRING',
            'description': 'Optional exact or partial plate number.',
          },
          'status': {
            'type': 'STRING',
            'description': 'Optional deposit status.',
          },
        },
      },
    },
    {
      'name': 'get_payment_summary',
      'description':
          'Get invoice, payment, outstanding balance, and deposit totals.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'start_date': {
            'type': 'STRING',
            'description': 'Optional inclusive YYYY-MM-DD date.',
          },
          'end_date': {
            'type': 'STRING',
            'description': 'Optional inclusive YYYY-MM-DD date.',
          },
        },
      },
    },
  ];

  Future<Map<String, Object?>> execute(String name, Object? rawArgs) async {
    final args = rawArgs is Map
        ? Map<Object?, Object?>.from(rawArgs)
        : const <Object?, Object?>{};
    return switch (name) {
      'list_vehicles' => _listVehicles(args),
      'get_maintenance_records' => _maintenance(args),
      'get_fleet_report' => _fleetReport(args),
      'list_invoices' => _invoices(args),
      'list_payments' => _payments(args),
      'list_deposits' => _deposits(args),
      'get_payment_summary' => _paymentSummary(args),
      _ => {'error': 'Unknown data operation.'},
    };
  }

  Future<Map<String, Object?>> _listVehicles(
    Map<Object?, Object?> args,
  ) async {
    final status = _filter(args['status'], 30);
    final category = _filter(args['category'], 60);
    final result = await DatabaseConnection.pool.execute(
      '''SELECT vehicle_id, plate_no, model, category, status,
                insurance_expiry_date, road_tax_expiry_date
         FROM vehicles
         WHERE (:status IS NULL OR status = :status)
           AND (:category IS NULL OR category = :category)
         ORDER BY vehicle_id LIMIT 100''',
      {'status': status, 'category': category},
    );
    return {
      'vehicles': result.rows.map((row) => _serialize(row.assoc())).toList(),
      'count': result.rows.length,
    };
  }

  Future<Map<String, Object?>> _maintenance(
    Map<Object?, Object?> args,
  ) async {
    final plate = _filter(args['plate'], 20);
    final status = _filter(args['status'], 30);
    final result = await DatabaseConnection.pool.execute(
      '''SELECT m.maintenance_id, v.plate_no, v.model, v.category,
                m.service_category, m.service_type, m.start_date, m.end_date,
                m.completed_date, m.service_status, m.cost, m.workshop_name,
                m.description
         FROM maintenances m JOIN vehicles v ON v.vehicle_id = m.vehicle_id
         WHERE (:plate IS NULL OR UPPER(REPLACE(v.plate_no, ' ', '')) LIKE
                CONCAT('%', UPPER(REPLACE(:plate, ' ', '')), '%'))
           AND (:status IS NULL OR m.service_status = :status)
         ORDER BY m.start_date DESC, m.maintenance_id DESC LIMIT 100''',
      {'plate': plate, 'status': status},
    );
    return {
      'records': result.rows.map((row) => _serialize(row.assoc())).toList(),
      'count': result.rows.length,
    };
  }

  Future<Map<String, Object?>> _fleetReport(
    Map<Object?, Object?> args,
  ) async {
    final category = _filter(args['category'], 60);
    final startDate = _date(args['start_date']);
    final endDate = _date(args['end_date']);
    if ((args['start_date'] != null && startDate == null) ||
        (args['end_date'] != null && endDate == null)) {
      return {'error': 'Dates must use YYYY-MM-DD format.'};
    }
    if (startDate != null &&
        endDate != null &&
        startDate.compareTo(endDate) > 0) {
      return {'error': 'start_date must not be after end_date.'};
    }

    final fleet = await DatabaseConnection.pool.execute(
      '''SELECT COUNT(*) AS total_vehicles,
                SUM(status = 'available') AS available_vehicles,
                SUM(status = 'rented') AS rented_vehicles,
                SUM(status = 'maintenance') AS vehicles_in_maintenance
         FROM vehicles WHERE (:category IS NULL OR category = :category)''',
      {'category': category},
    );
    final maintenance = await DatabaseConnection.pool.execute(
      '''SELECT COUNT(*) AS record_count,
                COALESCE(SUM(m.cost), 0) AS total_cost,
                COALESCE(SUM(m.service_status = 'done'), 0) AS completed_count
         FROM maintenances m JOIN vehicles v ON v.vehicle_id = m.vehicle_id
         WHERE (:category IS NULL OR v.category = :category)
           AND (:start_date IS NULL OR m.start_date >= :start_date)
           AND (:end_date IS NULL OR m.start_date <= :end_date)''',
      {'category': category, 'start_date': startDate, 'end_date': endDate},
    );
    return {
      'fleet': _serialize(fleet.rows.first.assoc()),
      'maintenance': _serialize(maintenance.rows.first.assoc()),
      'maintenance_date_basis': 'start_date',
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (category != null) 'category': category,
    };
  }

  Future<Map<String, Object?>> _invoices(
    Map<Object?, Object?> args,
  ) async {
    final invoice = _filter(args['invoice'], 30);
    final plate = _filter(args['plate'], 20);
    final status = _filter(args['status'], 30);
    final result = await DatabaseConnection.pool.execute(
      '''SELECT i.invoice_no, v.plate_no, v.model,
                i.issue_date, i.rental_total, i.deposit_amount,
                i.total_amount, i.paid_amount,
                GREATEST(0, i.total_amount - i.paid_amount) AS balance_amount,
                i.payment_status
         FROM invoices i
         JOIN rentals r ON r.rental_id = i.rental_id
         JOIN vehicles v ON v.vehicle_id = r.vehicle_id
         WHERE (:invoice IS NULL OR UPPER(i.invoice_no) LIKE CONCAT('%', UPPER(:invoice), '%'))
           AND (:plate IS NULL OR UPPER(REPLACE(v.plate_no, ' ', '')) LIKE
                CONCAT('%', UPPER(REPLACE(:plate, ' ', '')), '%'))
           AND (:status IS NULL OR i.payment_status = :status)
         ORDER BY i.issue_date DESC, i.invoice_id DESC LIMIT 100''',
      {'invoice': invoice, 'plate': plate, 'status': status},
    );
    return {
      'invoices': result.rows.map((row) => _serialize(row.assoc())).toList(),
      'count': result.rows.length,
    };
  }

  Future<Map<String, Object?>> _payments(
    Map<Object?, Object?> args,
  ) async {
    final invoice = _filter(args['invoice'], 30);
    final plate = _filter(args['plate'], 20);
    final startDate = _date(args['start_date']);
    final endDate = _date(args['end_date']);
    if ((args['start_date'] != null && startDate == null) ||
        (args['end_date'] != null && endDate == null)) {
      return {'error': 'Dates must use YYYY-MM-DD format.'};
    }
    final result = await DatabaseConnection.pool.execute(
      '''SELECT i.invoice_no, v.plate_no, p.payment_type,
                p.payment_amount, p.payment_method, p.payment_date_time
         FROM payments p
         LEFT JOIN invoices i ON i.invoice_id = p.invoice_id
         LEFT JOIN rentals r ON r.rental_id = i.rental_id
         LEFT JOIN vehicles v ON v.vehicle_id = r.vehicle_id
         WHERE (:invoice IS NULL OR UPPER(i.invoice_no) LIKE CONCAT('%', UPPER(:invoice), '%'))
           AND (:plate IS NULL OR UPPER(REPLACE(v.plate_no, ' ', '')) LIKE
                CONCAT('%', UPPER(REPLACE(:plate, ' ', '')), '%'))
           AND (:start_date IS NULL OR DATE(p.payment_date_time) >= :start_date)
           AND (:end_date IS NULL OR DATE(p.payment_date_time) <= :end_date)
         ORDER BY p.payment_date_time DESC, p.payment_id DESC LIMIT 100''',
      {
        'invoice': invoice,
        'plate': plate,
        'start_date': startDate,
        'end_date': endDate,
      },
    );
    return {
      'payments': result.rows.map((row) => _serialize(row.assoc())).toList(),
      'count': result.rows.length,
    };
  }

  Future<Map<String, Object?>> _deposits(
    Map<Object?, Object?> args,
  ) async {
    final plate = _filter(args['plate'], 20);
    final status = _filter(args['status'], 30);
    final result = await DatabaseConnection.pool.execute(
      '''SELECT d.deposit_id, i.invoice_no, v.plate_no, d.status,
                d.deposit_amount, d.refunded_amount,
                COALESCE((SELECT SUM(x.amount) FROM deposit_deductions x
                          WHERE x.deposit_id = d.deposit_id), 0) AS deducted_amount,
                d.refund_due_datetime, d.description
         FROM deposits d
         JOIN rentals r ON r.rental_id = d.rental_id
         JOIN vehicles v ON v.vehicle_id = r.vehicle_id
         LEFT JOIN invoices i ON i.rental_id = r.rental_id
         WHERE (:plate IS NULL OR UPPER(REPLACE(v.plate_no, ' ', '')) LIKE
                CONCAT('%', UPPER(REPLACE(:plate, ' ', '')), '%'))
           AND (:status IS NULL OR d.status = :status)
         ORDER BY d.refund_due_datetime ASC, d.deposit_id DESC LIMIT 100''',
      {'plate': plate, 'status': status},
    );
    return {
      'deposits': result.rows.map((row) => _serialize(row.assoc())).toList(),
      'count': result.rows.length,
    };
  }

  Future<Map<String, Object?>> _paymentSummary(
    Map<Object?, Object?> args,
  ) async {
    final startDate = _date(args['start_date']);
    final endDate = _date(args['end_date']);
    if ((args['start_date'] != null && startDate == null) ||
        (args['end_date'] != null && endDate == null)) {
      return {'error': 'Dates must use YYYY-MM-DD format.'};
    }
    final invoices = await DatabaseConnection.pool.execute(
      '''SELECT COUNT(*) AS invoice_count,
                COALESCE(SUM(i.total_amount), 0) AS total_invoiced,
                COALESCE(SUM(i.paid_amount), 0) AS total_paid,
                COALESCE(SUM(GREATEST(0, i.total_amount - i.paid_amount)), 0)
                  AS outstanding_balance
         FROM invoices i
         WHERE (:start_date IS NULL OR i.issue_date >= :start_date)
           AND (:end_date IS NULL OR i.issue_date <= :end_date)''',
      {'start_date': startDate, 'end_date': endDate},
    );
    final deposits = await DatabaseConnection.pool.execute(
      '''SELECT COALESCE(SUM(d.deposit_amount), 0) AS deposit_total,
                COALESCE(SUM(d.refunded_amount), 0) AS refunded_total,
                COALESCE((SELECT SUM(x.amount) FROM deposit_deductions x), 0)
                  AS deducted_total
         FROM deposits d''',
    );
    return {
      'invoices': _serialize(invoices.rows.first.assoc()),
      'deposits': _serialize(deposits.rows.first.assoc()),
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
    };
  }

  static String? _filter(Object? value, int maxLength) {
    if (value is! String) return null;
    final text = value.trim();
    if (text.isEmpty) return null;
    return text.length > maxLength ? text.substring(0, maxLength) : text;
  }

  static String? _date(Object? value) {
    if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      return null;
    }
    final parsed = DateTime.tryParse(value);
    return parsed == null || parsed.toIso8601String().substring(0, 10) != value
        ? null
        : value;
  }

  static Map<String, Object?> _serialize(Map<String, dynamic> row) => {
    for (final entry in row.entries)
      entry.key: switch (entry.value) {
        final DateTime value => value.toIso8601String().substring(0, 10),
        final BigInt value => value.toInt(),
        final num value => value.toDouble(),
        _ => entry.value,
      },
  };
}
