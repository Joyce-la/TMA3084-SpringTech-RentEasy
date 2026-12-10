import 'package:backend/database/database.dart';
import 'package:backend/features/payments/payment_model.dart';
import 'package:backend/features/payments/invoice_model.dart';
import 'package:backend/features/payments/deposit_model.dart';
import 'package:backend/features/payments/deposit_deduction_model.dart';
import 'package:backend/features/payments/database_row.dart';
import 'package:mysql_dart/mysql_dart.dart';

/// Persistence operations for invoices, payments, deposits, and deductions.
class PaymentsRepository {
  const PaymentsRepository();

  Future<List<Map<String, Object?>>> invoices() async {
    final result = await DatabaseConnection.pool.execute(_invoiceQuery);
    return result.rows
        .map((row) => InvoiceModel.fromRow(row.assoc()).toJson())
        .toList();
  }

  Future<Map<String, Object?>?> invoice(int id) async {
    final result = await DatabaseConnection.pool.execute(
      '$_invoiceQuery WHERE i.invoice_id = :id',
      {'id': id},
    );
    if (result.rows.isEmpty) return null;
    final data = InvoiceModel.fromRow(result.rows.first.assoc()).toJson();
    final details = await DatabaseConnection.pool.execute(
      '''SELECT charge_id, charge_type, amount, description, created_at
         FROM rental_charges WHERE rental_id = :rental_id ORDER BY charge_id''',
      {'rental_id': data['rental_id']},
    );
    final payments = await DatabaseConnection.pool.execute(
      '''SELECT payment_id, invoice_id, deposit_id, payment_type,
                payment_amount, payment_method, reference_no,
                payment_date_time, receipt_number, notes, created_at
         FROM payments WHERE invoice_id = :id ORDER BY payment_date_time, payment_id''',
      {'id': id},
    );
    return {
      ...data,
      'charges': details.rows
          .map((row) => serializeDatabaseRow(row.assoc()))
          .toList(),
      'payments': payments.rows
          .map((row) => PaymentModel.fromRow(row.assoc()).toJson())
          .toList(),
    };
  }

  Future<int> createInvoice(Map<String, Object?> data) async {
    final result = await DatabaseConnection.pool.execute(
      '''INSERT INTO invoices (rental_id, invoice_no, rental_total,
           deposit_amount, total_amount) VALUES (:rental_id, :invoice_no,
           :rental_total, :deposit_amount, :total_amount)''',
      data,
    );
    return result.lastInsertID.toInt();
  }

  Future<void> updateInvoice(int id, Map<String, Object?> data) async =>
      DatabaseConnection.pool.transactional((connection) async {
        await connection.execute(
          '''UPDATE invoices SET rental_id = COALESCE(:rental_id, rental_id),
           invoice_no = COALESCE(:invoice_no, invoice_no),
           rental_total = :rental_total,
           deposit_amount = COALESCE(:deposit_amount, deposit_amount),
           total_amount = :rental_total + COALESCE(:deposit_amount, deposit_amount)
         WHERE invoice_id = :id''',
          {...data, 'id': id},
        );
        await _refreshInvoice(connection, id);
      });

  Future<bool> deleteInvoice(int id) async {
    final result = await DatabaseConnection.pool.execute(
      'DELETE FROM invoices WHERE invoice_id = :id',
      {'id': id},
    );
    return result.affectedRows > BigInt.zero;
  }

  Future<List<Map<String, Object?>>> payments() async {
    final result = await DatabaseConnection.pool.execute(
      '''SELECT payment_id, invoice_id, deposit_id, payment_type,
                payment_amount, payment_method, reference_no,
                payment_date_time, receipt_number, notes, created_at
         FROM payments ORDER BY payment_date_time DESC, payment_id DESC''',
    );
    return result.rows
        .map((row) => PaymentModel.fromRow(row.assoc()).toJson())
        .toList();
  }

  Future<Map<String, Object?>?> payment(int id) async {
    final result = await DatabaseConnection.pool.execute(
      '''SELECT payment_id, invoice_id, deposit_id, payment_type,
                payment_amount, payment_method, reference_no,
                payment_date_time, receipt_number, notes, created_at
         FROM payments WHERE payment_id = :id LIMIT 1''',
      {'id': id},
    );
    return result.rows.isEmpty
        ? null
        : PaymentModel.fromRow(result.rows.first.assoc()).toJson();
  }

  Future<int> createPayment(Map<String, Object?> data) async =>
      DatabaseConnection.pool.transactional((connection) async {
        final id = await _insertPayment(connection, data);
        await _refreshInvoice(connection, data['invoice_id']);
        await _refreshDeposit(connection, data['deposit_id']);
        return id;
      });

  Future<void> updatePayment(
    int id,
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final before = await connection.execute(
      'SELECT invoice_id, deposit_id FROM payments WHERE payment_id = :id FOR UPDATE',
      {'id': id},
    );
    if (before.rows.isEmpty) return;
    final old = before.rows.first.assoc();
    await _validatePayment(connection, data, exceptId: id);
    await connection.execute(
      '''UPDATE payments SET invoice_id = :invoice_id, deposit_id = :deposit_id,
             payment_type = :payment_type, payment_amount = :payment_amount,
             payment_method = :payment_method, reference_no = :reference_no,
             payment_date_time = COALESCE(:payment_date_time, payment_date_time),
             receipt_number = :receipt_number, notes = :notes WHERE payment_id = :id''',
      {...data, 'id': id},
    );
    await _refreshInvoice(connection, old['invoice_id']);
    await _refreshInvoice(connection, data['invoice_id']);
    await _refreshDeposit(connection, old['deposit_id']);
    await _refreshDeposit(connection, data['deposit_id']);
  });

  Future<bool> deletePayment(
    int id,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final before = await connection.execute(
      'SELECT invoice_id, deposit_id FROM payments WHERE payment_id = :id FOR UPDATE',
      {'id': id},
    );
    if (before.rows.isEmpty) return false;
    final old = before.rows.first.assoc();
    await connection.execute('DELETE FROM payments WHERE payment_id = :id', {
      'id': id,
    });
    await _refreshInvoice(connection, old['invoice_id']);
    await _refreshDeposit(connection, old['deposit_id']);
    return true;
  });

  Future<List<Map<String, Object?>>> deposits() async {
    final result = await DatabaseConnection.pool.execute(_depositQuery);
    return result.rows
        .map((row) => DepositModel.fromRow(row.assoc()).toJson())
        .toList();
  }

  Future<Map<String, Object?>?> deposit(int id) async {
    final result = await DatabaseConnection.pool.execute(
      '$_depositQuery WHERE d.deposit_id = :id',
      {'id': id},
    );
    if (result.rows.isEmpty) return null;
    final data = DepositModel.fromRow(result.rows.first.assoc()).toJson();
    final deductions = await DatabaseConnection.pool.execute(
      '''SELECT deduction_id, deposit_id, reason, amount, description, created_at
         FROM deposit_deductions WHERE deposit_id = :id ORDER BY deduction_id''',
      {'id': id},
    );
    final payments = await DatabaseConnection.pool.execute(
      '''SELECT payment_id, payment_type, payment_amount, payment_method,
                reference_no, payment_date_time, receipt_number, notes
         FROM payments WHERE deposit_id = :id ORDER BY payment_date_time, payment_id''',
      {'id': id},
    );
    return {
      ...data,
      'deductions': deductions.rows
          .map((row) => DepositDeductionModel.fromRow(row.assoc()).toJson())
          .toList(),
      'payments': payments.rows
          .map((row) => PaymentModel.fromRow(row.assoc()).toJson())
          .toList(),
    };
  }

  Future<int> createDeposit(Map<String, Object?> data) async {
    final result = await DatabaseConnection.pool.execute(
      '''INSERT INTO deposits (rental_id, deposit_amount, status,
          checking_start_datetime, refund_due_datetime, description)
         VALUES (:rental_id, :deposit_amount, COALESCE(:status, 'pending'),
          :checking_start_datetime, :refund_due_datetime, :description)''',
      data,
    );
    return result.lastInsertID.toInt();
  }

  Future<void> updateDeposit(
    int id,
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final amount = data['deposit_amount'];
    if (amount != null) {
      final result = await connection.execute(
        '''SELECT refunded_amount FROM deposits WHERE deposit_id = :id FOR UPDATE''',
        {'id': id},
      );
      if (result.rows.isNotEmpty) {
        final deductions = await connection.execute(
          'SELECT COALESCE(SUM(amount), 0) AS total FROM deposit_deductions WHERE deposit_id = :id',
          {'id': id},
        );
        if ((amount as num).toDouble() <
            _num(result.rows.first.assoc()['refunded_amount']) +
                _num(deductions.rows.first.assoc()['total'])) {
          throw const PaymentRuleException(
            'Deposit amount cannot be lower than existing refunds and deductions.',
          );
        }
      }
    }
    await connection.execute(
      '''UPDATE deposits SET rental_id = COALESCE(:rental_id, rental_id),
          deposit_amount = COALESCE(:deposit_amount, deposit_amount),
          status = COALESCE(:status, status),
          checking_start_datetime = COALESCE(:checking_start_datetime, checking_start_datetime),
          refund_due_datetime = COALESCE(:refund_due_datetime, refund_due_datetime),
          description = COALESCE(:description, description)
         WHERE deposit_id = :id''',
      {...data, 'id': id},
    );
  });

  Future<bool> deleteDeposit(int id) async {
    final result = await DatabaseConnection.pool.execute(
      'DELETE FROM deposits WHERE deposit_id = :id',
      {'id': id},
    );
    return result.affectedRows > BigInt.zero;
  }

  Future<int> createDeduction(
    int depositId,
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final depositResult = await connection.execute(
      '''SELECT deposit_amount, refunded_amount FROM deposits
             WHERE deposit_id = :id FOR UPDATE''',
      {'id': depositId},
    );
    if (depositResult.rows.isEmpty)
      throw const PaymentRuleException('Deposit not found.');
    final dep = depositResult.rows.first.assoc();
    final deductions = await connection.execute(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM deposit_deductions WHERE deposit_id = :id',
      {'id': depositId},
    );
    final amount =
        _num(deductions.rows.first.assoc()['total']) +
        (data['amount']! as num).toDouble();
    if (amount + _num(dep['refunded_amount']) > _num(dep['deposit_amount'])) {
      throw const PaymentRuleException(
        'Deduction exceeds the remaining deposit balance.',
      );
    }
    final result = await connection.execute(
      '''INSERT INTO deposit_deductions (deposit_id, reason, amount, description)
             VALUES (:deposit_id, :reason, :amount, :description)''',
      {...data, 'deposit_id': depositId},
    );
    await connection.execute(
      '''UPDATE deposits SET is_deducted = 1 WHERE deposit_id = :id''',
      {'id': depositId},
    );
    return result.lastInsertID.toInt();
  });

  Future<bool> deleteDeduction(
    int depositId,
    int deductionId,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final deposit = await connection.execute(
      'SELECT deposit_amount, refunded_amount FROM deposits WHERE deposit_id = :id FOR UPDATE',
      {'id': depositId},
    );
    if (deposit.rows.isEmpty) return false;
    final current = await connection.execute(
      'SELECT amount FROM deposit_deductions WHERE deposit_id = :id AND deduction_id = :deduction_id',
      {'id': depositId, 'deduction_id': deductionId},
    );
    if (current.rows.isEmpty) return false;
    final remaining = await connection.execute(
      '''SELECT COALESCE(SUM(amount), 0) AS total FROM deposit_deductions
             WHERE deposit_id = :id AND deduction_id <> :deduction_id''',
      {'id': depositId, 'deduction_id': deductionId},
    );
    if (_num(deposit.rows.first.assoc()['refunded_amount']) +
            _num(remaining.rows.first.assoc()['total']) >
        _num(deposit.rows.first.assoc()['deposit_amount'])) {
      throw const PaymentRuleException(
        'Cannot remove this deduction because existing refunds exceed the remaining balance.',
      );
    }
    final result = await connection.execute(
      'DELETE FROM deposit_deductions WHERE deposit_id = :deposit_id AND deduction_id = :id',
      {'deposit_id': depositId, 'id': deductionId},
    );
    if (result.affectedRows > BigInt.zero) {
      final remaining = await connection.execute(
        'SELECT COUNT(*) AS count FROM deposit_deductions WHERE deposit_id = :id',
        {'id': depositId},
      );
      await connection.execute(
        '''UPDATE deposits SET is_deducted = :deducted WHERE deposit_id = :id''',
        {
          'id': depositId,
          'deducted': _num(remaining.rows.first.assoc()['count']) > 0 ? 1 : 0,
        },
      );
      return true;
    }
    return false;
  });

  static Future<int> _insertPayment(
    MySQLConnection connection,
    Map<String, Object?> data,
  ) async {
    await _validatePayment(connection, data);
    final result = await connection.execute(
      '''INSERT INTO payments (invoice_id, deposit_id, payment_type, payment_amount,
          payment_method, reference_no, payment_date_time, receipt_number, notes)
         VALUES (:invoice_id, :deposit_id, :payment_type, :payment_amount,
          :payment_method, :reference_no, COALESCE(:payment_date_time, CURRENT_TIMESTAMP),
          :receipt_number, :notes)''',
      data,
    );
    return result.lastInsertID.toInt();
  }

  static Future<void> _validatePayment(
    MySQLConnection connection,
    Map<String, Object?> data, {
    int? exceptId,
  }) async {
    final amount = _num(data['payment_amount']);
    final type = data['payment_type'];
    final invoiceId = data['invoice_id'];
    final depositId = data['deposit_id'];
    if (invoiceId != null) {
      final invoice = await connection.execute(
        'SELECT total_amount FROM invoices WHERE invoice_id = :id FOR UPDATE',
        {'id': invoiceId},
      );
      if (invoice.rows.isEmpty)
        throw const PaymentRuleException('Invoice not found.');
      final params = <String, Object?>{'id': invoiceId};
      if (exceptId != null) params['except_id'] = exceptId;
      final sum = await connection.execute(
        '''SELECT COALESCE(SUM(CASE WHEN payment_type = 'refund'
          THEN -payment_amount ELSE payment_amount END), 0) AS net
          FROM payments WHERE invoice_id = :id
          ${exceptId == null ? '' : 'AND payment_id <> :except_id'}''',
        params,
      );
      final net = _num(sum.rows.first.assoc()['net']);
      final total = _num(invoice.rows.first.assoc()['total_amount']);
      if (type == 'refund' ? amount > net : amount > total - net) {
        throw PaymentRuleException(
          type == 'refund'
              ? 'Refund exceeds the amount paid on the invoice.'
              : 'Payment exceeds the invoice balance.',
        );
      }
    }
    if (depositId != null) {
      final deposit = await connection.execute(
        'SELECT deposit_amount FROM deposits WHERE deposit_id = :id FOR UPDATE',
        {'id': depositId},
      );
      if (deposit.rows.isEmpty)
        throw const PaymentRuleException('Deposit not found.');
      final params = <String, Object?>{'id': depositId};
      if (exceptId != null) params['except_id'] = exceptId;
      final result = await connection.execute(
        '''SELECT COALESCE(SUM(CASE WHEN payment_type = 'deposit'
          THEN payment_amount ELSE 0 END), 0) AS collected,
          COALESCE(SUM(CASE WHEN payment_type = 'refund'
          THEN payment_amount ELSE 0 END), 0) AS refunded
          FROM payments WHERE deposit_id = :id
          ${exceptId == null ? '' : 'AND payment_id <> :except_id'}''',
        params,
      );
      final collected = _num(result.rows.first.assoc()['collected']);
      final refunded = _num(result.rows.first.assoc()['refunded']);
      if (type == 'refund') {
        final deductions = await connection.execute(
          '''SELECT COALESCE(SUM(amount), 0) AS total
             FROM deposit_deductions WHERE deposit_id = :id''',
          {'id': depositId},
        );
        final deductibleBalance =
            _num(deposit.rows.first.assoc()['deposit_amount']) -
            _num(deductions.rows.first.assoc()['total']);
        final refundableTotal = collected < deductibleBalance
            ? collected
            : deductibleBalance;
        final available = refundableTotal - refunded;
        if (amount > available) {
          throw const PaymentRuleException(
            'Refund exceeds the refundable deposit balance.',
          );
        }
      } else if (type == 'deposit' &&
          amount >
              _num(deposit.rows.first.assoc()['deposit_amount']) - collected) {
        throw const PaymentRuleException('Payment exceeds the deposit amount.');
      }
    }
  }

  static Future<void> _refreshInvoice(
    MySQLConnection connection,
    Object? id,
  ) async {
    if (id == null) return;
    await connection.execute(
      '''UPDATE invoices i SET paid_amount = GREATEST(0, COALESCE((
           SELECT SUM(CASE WHEN p.payment_type = 'refund' THEN -p.payment_amount
                           ELSE p.payment_amount END)
           FROM payments p WHERE p.invoice_id = i.invoice_id), 0)),
         payment_status = CASE
           WHEN GREATEST(0, COALESCE((SELECT SUM(CASE WHEN p.payment_type = 'refund'
             THEN -p.payment_amount ELSE p.payment_amount END) FROM payments p
             WHERE p.invoice_id = i.invoice_id), 0)) = 0 THEN 'unpaid'
           WHEN GREATEST(0, COALESCE((SELECT SUM(CASE WHEN p.payment_type = 'refund'
             THEN -p.payment_amount ELSE p.payment_amount END) FROM payments p
             WHERE p.invoice_id = i.invoice_id), 0)) >= i.total_amount THEN 'paid'
           ELSE 'partially_paid' END WHERE i.invoice_id = :id''',
      {'id': id},
    );
  }

  static Future<void> _refreshDeposit(
    MySQLConnection connection,
    Object? id,
  ) async {
    if (id == null) return;
    await connection.execute(
      '''UPDATE deposits d SET refunded_amount = COALESCE((SELECT SUM(p.payment_amount)
           FROM payments p WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'refund'), 0),
         status = CASE
           WHEN COALESCE((SELECT SUM(p.payment_amount) FROM payments p
             WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'refund'), 0) > 0
             AND COALESCE((SELECT SUM(p.payment_amount) FROM payments p
             WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'refund'), 0) >=
             GREATEST(0, LEAST(d.deposit_amount, COALESCE((SELECT SUM(p.payment_amount)
               FROM payments p WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'deposit'), 0))
               - COALESCE((SELECT SUM(x.amount) FROM deposit_deductions x
                 WHERE x.deposit_id = d.deposit_id), 0))
             AND COALESCE((SELECT SUM(x.amount) FROM deposit_deductions x
               WHERE x.deposit_id = d.deposit_id), 0) = 0 THEN 'refunded'
           WHEN COALESCE((SELECT SUM(p.payment_amount) FROM payments p
             WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'refund'), 0) > 0
             THEN 'partially_refunded'
           WHEN d.status IN ('partially_refunded', 'refunded') THEN 'eligible_to_refund'
           ELSE d.status END WHERE d.deposit_id = :id''',
      {'id': id},
    );
  }

  static const _invoiceQuery =
      '''SELECT i.invoice_id, i.rental_id, i.invoice_no,
      i.rental_total, i.deposit_amount, i.total_amount, i.paid_amount,
      i.payment_status, i.issue_date, i.created_at, i.updated_at,
      r.start_datetime, r.end_datetime, c.customer_id, c.full_name AS customer_name,
      v.vehicle_id, v.plate_no, v.model, v.category
    FROM invoices i JOIN rentals r ON r.rental_id = i.rental_id
    JOIN customers c ON c.customer_id = r.customer_id
    JOIN vehicles v ON v.vehicle_id = r.vehicle_id''';

  static const _depositQuery =
      '''SELECT d.deposit_id, d.rental_id, d.deposit_amount,
      d.checking_start_datetime, d.refund_due_datetime, d.status, d.is_deducted,
      d.refunded_amount, d.description, d.created_at, d.updated_at,
      r.start_datetime, r.end_datetime, c.customer_id, c.full_name AS customer_name,
      v.vehicle_id, v.plate_no, v.model, v.category, i.invoice_no
    FROM deposits d JOIN rentals r ON r.rental_id = d.rental_id
    JOIN customers c ON c.customer_id = r.customer_id
    JOIN vehicles v ON v.vehicle_id = r.vehicle_id
    LEFT JOIN invoices i ON i.rental_id = r.rental_id''';

  static double _num(Object? value) => switch (value) {
    final BigInt n => n.toDouble(),
    final num n => n.toDouble(),
    _ => double.tryParse(value?.toString() ?? '') ?? 0,
  };
}

/// A domain rule rejected a payment or deposit operation.
class PaymentRuleException implements Exception {
  const PaymentRuleException(this.message);
  final String message;
  @override
  String toString() => message;
}
