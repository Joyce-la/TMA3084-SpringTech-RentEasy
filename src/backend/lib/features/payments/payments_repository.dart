import 'package:backend/database/database.dart';
import 'package:backend/features/payments/database_row.dart';
import 'package:backend/features/payments/deposit_deduction_model.dart';
import 'package:backend/features/payments/deposit_model.dart';
import 'package:backend/features/payments/invoice_model.dart';
import 'package:backend/features/payments/invoice_number.dart';
import 'package:backend/features/payments/payment_model.dart';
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
      '''
SELECT charge_id, charge_type, amount, description, created_at
         FROM rental_charges WHERE rental_id = :rental_id ORDER BY charge_id''',
      {'rental_id': data['rental_id']},
    );
    final payments = await DatabaseConnection.pool.execute(
      '''
SELECT payment_id, payment_transaction_id, invoice_id, deposit_id, payment_type,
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

  Future<int> createInvoice(
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final dateResult = await connection.execute(
      '''
SELECT DATE_FORMAT(
         CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+08:00'), '%Y'
       ) AS invoice_year''',
    );
    if (dateResult.rows.isEmpty) {
      throw StateError('Unable to determine the invoice date.');
    }
    final yearValue = dateResult.rows.first.assoc()['invoice_year'];
    final invoiceYear = int.tryParse(yearValue?.toString() ?? '');
    if (invoiceYear == null || invoiceYear < 1000 || invoiceYear > 9999) {
      throw StateError('The database returned an invalid invoice year.');
    }

    await connection.execute(
      '''
INSERT INTO invoice_number_sequences (invoice_year, last_number)
         VALUES (:invoice_year, 0)
         ON DUPLICATE KEY UPDATE invoice_year = :invoice_year''',
      {'invoice_year': invoiceYear},
    );
    final sequenceResult = await connection.execute(
      '''
SELECT last_number FROM invoice_number_sequences
         WHERE invoice_year = :invoice_year FOR UPDATE''',
      {'invoice_year': invoiceYear},
    );
    if (sequenceResult.rows.isEmpty) {
      throw StateError('Unable to lock the invoice number sequence.');
    }
    final lastNumberValue = sequenceResult.rows.first.assoc()['last_number'];
    final lastNumber = switch (lastNumberValue) {
      int number => number,
      BigInt number => number.toInt(),
      _ => int.tryParse(lastNumberValue?.toString() ?? ''),
    };
    if (lastNumber == null || lastNumber < 0) {
      throw StateError('The database returned an invalid invoice sequence.');
    }
    final nextNumber = lastNumber + 1;
    await connection.execute(
      '''
UPDATE invoice_number_sequences SET last_number = :last_number
         WHERE invoice_year = :invoice_year''',
      {'last_number': nextNumber, 'invoice_year': invoiceYear},
    );

    final invoiceNumber = formatInvoiceNumber(invoiceYear, nextNumber);
    final result = await connection.execute(
      '''
INSERT INTO invoices (rental_id, invoice_no, rental_total,
           deposit_amount, total_amount)
         SELECT r.rental_id, :invoice_no, r.rental_total,
           COALESCE(d.deposit_amount, 0),
           r.rental_total + COALESCE(d.deposit_amount, 0)
         FROM rentals r LEFT JOIN deposits d ON d.rental_id = r.rental_id
         WHERE r.rental_id = :rental_id''',
      {'invoice_no': invoiceNumber, 'rental_id': data['rental_id']},
    );
    if (result.affectedRows == BigInt.zero) {
      throw const PaymentRuleException('Rental not found.');
    }
    return result.lastInsertID.toInt();
  });

  Future<void> updateInvoice(int id, Map<String, Object?> data) async =>
      DatabaseConnection.pool.transactional((connection) async {
        await connection.execute(
          '''
UPDATE invoices SET rental_id = COALESCE(:rental_id, rental_id)
         WHERE invoice_id = :id''',
          {...data, 'id': id},
        );
        await connection.execute(
          '''
UPDATE invoices i JOIN rentals r ON r.rental_id = i.rental_id
             LEFT JOIN deposits d ON d.rental_id = r.rental_id
             SET i.rental_total = r.rental_total,
                 i.deposit_amount = COALESCE(d.deposit_amount, 0),
                 i.total_amount = r.rental_total + COALESCE(d.deposit_amount, 0)
             WHERE i.invoice_id = :id''',
          {'id': id},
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
      '''
SELECT payment_id, payment_transaction_id, invoice_id, deposit_id, payment_type,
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
      '''
SELECT payment_id, payment_transaction_id, invoice_id, deposit_id, payment_type,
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
        final transaction = await connection.execute(
          '''
INSERT INTO payment_transactions (receipt_number, total_amount,
             payment_method, reference_no, payment_date_time, notes)
             VALUES (:receipt_number, :payment_amount, :payment_method,
             :reference_no, COALESCE(:payment_date_time, CURRENT_TIMESTAMP), :notes)''',
          data,
        );
        final id = await _insertPayment(
          connection,
          data,
          transactionId: transaction.lastInsertID.toInt(),
        );
        await _refreshInvoice(connection, data['invoice_id']);
        await _refreshDeposit(connection, data['deposit_id']);
        return id;
      });

  Future<int> createPaymentTransaction(
    Map<String, Object?> transactionData,
    List<Map<String, Object?>> allocations,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final header = await connection.execute(
      '''
INSERT INTO payment_transactions (receipt_number, total_amount,
         payment_method, reference_no, payment_date_time, notes)
         VALUES (:receipt_number, :total_amount, :payment_method, :reference_no,
         COALESCE(:payment_date_time, CURRENT_TIMESTAMP), :notes)''',
      transactionData,
    );
    final transactionId = header.lastInsertID.toInt();
    final invoiceIds = <Object?>{};
    final depositIds = <Object?>{};
    for (final allocation in allocations) {
      final data = <String, Object?>{
        ...allocation,
        ...transactionData,
      };
      await _insertPayment(connection, data, transactionId: transactionId);
      if (data['invoice_id'] != null) invoiceIds.add(data['invoice_id']);
      if (data['deposit_id'] != null) depositIds.add(data['deposit_id']);
    }
    for (final id in invoiceIds) {
      await _refreshInvoice(connection, id);
    }
    for (final id in depositIds) {
      await _refreshDeposit(connection, id);
    }
    return transactionId;
  });

  Future<Map<String, Object?>?> paymentTransaction(int id) async {
    final header = await DatabaseConnection.pool.execute(
      '''
SELECT payment_transaction_id, receipt_number, total_amount,
         payment_method, reference_no, payment_date_time, notes, created_at
         FROM payment_transactions WHERE payment_transaction_id = :id''',
      {'id': id},
    );
    if (header.rows.isEmpty) return null;
    final allocations = await DatabaseConnection.pool.execute(
      '''
SELECT payment_id, payment_transaction_id, invoice_id, deposit_id,
         payment_type, payment_amount, payment_method, reference_no,
         payment_date_time, receipt_number, notes, created_at
         FROM payments WHERE payment_transaction_id = :id
         ORDER BY payment_id''',
      {'id': id},
    );
    return {
      ...serializeDatabaseRow(header.rows.first.assoc()),
      'allocations': allocations.rows
          .map((row) => PaymentModel.fromRow(row.assoc()).toJson())
          .toList(),
    };
  }

  Future<void> updatePayment(
    int id,
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final before = await connection.execute(
      'SELECT payment_transaction_id, invoice_id, deposit_id FROM payments WHERE payment_id = :id FOR UPDATE',
      {'id': id},
    );
    if (before.rows.isEmpty) return;
    final old = before.rows.first.assoc();
    await _validatePayment(connection, data, exceptId: id);
    await connection.execute(
      '''
UPDATE payments SET invoice_id = :invoice_id, deposit_id = :deposit_id,
             payment_type = :payment_type, payment_amount = :payment_amount,
             payment_method = :payment_method, reference_no = :reference_no,
             payment_date_time = COALESCE(:payment_date_time, payment_date_time),
             receipt_number = :receipt_number, notes = :notes WHERE payment_id = :id''',
      {...data, 'id': id},
    );
    final transactionId = old['payment_transaction_id'];
    if (transactionId != null) {
      await connection.execute(
        '''
UPDATE payment_transactions SET receipt_number = :receipt_number,
             payment_method = :payment_method, reference_no = :reference_no,
             payment_date_time = COALESCE(:payment_date_time, payment_date_time),
             notes = :notes,
             total_amount = (SELECT COALESCE(SUM(payment_amount), 0) FROM payments
               WHERE payment_transaction_id = :transaction_id)
           WHERE payment_transaction_id = :transaction_id''',
        {...data, 'transaction_id': transactionId},
      );
      await connection.execute(
        '''
UPDATE payments SET receipt_number = :receipt_number,
             payment_method = :payment_method, reference_no = :reference_no,
             payment_date_time = COALESCE(:payment_date_time, payment_date_time),
             notes = :notes WHERE payment_transaction_id = :transaction_id''',
        {...data, 'transaction_id': transactionId},
      );
    }
    await _refreshInvoice(connection, old['invoice_id']);
    await _refreshInvoice(connection, data['invoice_id']);
    await _refreshDeposit(connection, old['deposit_id']);
    await _refreshDeposit(connection, data['deposit_id']);
  });

  Future<bool> deletePayment(
    int id,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final before = await connection.execute(
      'SELECT payment_transaction_id, invoice_id, deposit_id FROM payments WHERE payment_id = :id FOR UPDATE',
      {'id': id},
    );
    if (before.rows.isEmpty) return false;
    final old = before.rows.first.assoc();
    await connection.execute('DELETE FROM payments WHERE payment_id = :id', {
      'id': id,
    });
    final transactionId = old['payment_transaction_id'];
    if (transactionId != null) {
      final remaining = await connection.execute(
        'SELECT COUNT(*) AS count, COALESCE(SUM(payment_amount), 0) AS total FROM payments WHERE payment_transaction_id = :id',
        {'id': transactionId},
      );
      if (_num(remaining.rows.first.assoc()['count']) == 0) {
        await connection.execute(
          'DELETE FROM payment_transactions WHERE payment_transaction_id = :id',
          {'id': transactionId},
        );
      } else {
        await connection.execute(
          'UPDATE payment_transactions SET total_amount = :total WHERE payment_transaction_id = :id',
          {
            'id': transactionId,
            'total': remaining.rows.first.assoc()['total'],
          },
        );
      }
    }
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
      '''
SELECT deduction_id, deposit_id, reason, amount, description, created_at
         FROM deposit_deductions WHERE deposit_id = :id ORDER BY deduction_id''',
      {'id': id},
    );
    final payments = await DatabaseConnection.pool.execute(
      '''
SELECT payment_id, payment_transaction_id, payment_type, payment_amount, payment_method,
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

  Future<int> createDeposit(Map<String, Object?> data) async =>
      DatabaseConnection.pool.transactional((connection) async {
        final result = await connection.execute(
          '''
INSERT INTO deposits (rental_id, deposit_amount, status,
          checking_start_datetime, refund_due_datetime, description)
         VALUES (:rental_id, :deposit_amount, COALESCE(:status, 'pending'),
          :checking_start_datetime, :refund_due_datetime, :description)''',
          data,
        );
        await _refreshInvoiceTotalByRental(connection, data['rental_id']);
        return result.lastInsertID.toInt();
      });

  Future<void> updateDeposit(
    int id,
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    if (data['status'] != null) {
      final current = await connection.execute(
        '''
SELECT status, refund_due_datetime,
             refund_due_datetime <= CURRENT_TIMESTAMP AS is_refund_due
           FROM deposits
           WHERE deposit_id = :id FOR UPDATE''',
        {'id': id},
      );
      if (current.rows.isEmpty) return;
      final previous = current.rows.first.assoc();
      final requested = data['status'];
      if (requested == 'checking' &&
          previous['status'] != 'holding' &&
          previous['status'] != 'checking') {
        throw const PaymentRuleException(
          'A deposit can enter checking only after the full deposit is collected.',
        );
      }
      if (requested == 'eligible_to_refund') {
        if (previous['status'] != 'checking' ||
            _num(previous['is_refund_due']) != 1) {
          throw const PaymentRuleException(
            'A deposit becomes eligible only after its checking period ends.',
          );
        }
      }
    }
    final amount = data['deposit_amount'];
    if (amount != null) {
      final result = await connection.execute(
        '''
SELECT deposit_amount, refunded_amount FROM deposits
           WHERE deposit_id = :id FOR UPDATE''',
        {'id': id},
      );
      if (result.rows.isNotEmpty) {
        final deductions = await connection.execute(
          '''
SELECT COALESCE(SUM(amount), 0) AS total,
               (SELECT COALESCE(SUM(payment_amount), 0) FROM payments
                WHERE deposit_id = :id AND payment_type = 'deposit') AS collected
             FROM deposit_deductions WHERE deposit_id = :id''',
          {'id': id},
        );
        final constraints = deductions.rows.first.assoc();
        final currentAmount = result.rows.first.assoc()['deposit_amount'];
        final requestedAmount = (amount as num).toDouble();
        if (requestedAmount != _num(currentAmount) &&
            (_num(result.rows.first.assoc()['refunded_amount']) > 0 ||
                _num(constraints['total']) > 0 ||
                _num(constraints['collected']) > 0)) {
          throw const PaymentRuleException(
            'Deposit amount cannot change after collection or refund processing starts.',
          );
        }
        if (requestedAmount <
                _num(result.rows.first.assoc()['refunded_amount']) +
                    _num(constraints['total']) ||
            requestedAmount < _num(constraints['collected'])) {
          throw const PaymentRuleException(
            'Deposit amount cannot be lower than existing refunds and deductions.',
          );
        }
      }
    }
    await connection.execute(
      '''
UPDATE deposits SET rental_id = COALESCE(:rental_id, rental_id),
          deposit_amount = COALESCE(:deposit_amount, deposit_amount),
          status = COALESCE(:status, status),
          checking_start_datetime = CASE
            WHEN :status = 'checking' AND status = 'holding' THEN CURRENT_TIMESTAMP
            ELSE COALESCE(:checking_start_datetime, checking_start_datetime) END,
          refund_due_datetime = CASE
            WHEN :status = 'checking' AND status = 'holding'
              THEN DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 3 DAY)
            ELSE COALESCE(:refund_due_datetime, refund_due_datetime) END,
          description = COALESCE(:description, description)
         WHERE deposit_id = :id''',
      {...data, 'id': id},
    );
    if (data['deposit_amount'] != null) {
      await _refreshInvoiceTotalByDeposit(connection, id);
    }
  });

  Future<bool> deleteDeposit(int id) async {
    return DatabaseConnection.pool.transactional((connection) async {
      final deposit = await connection.execute(
        'SELECT rental_id FROM deposits WHERE deposit_id = :id FOR UPDATE',
        {'id': id},
      );
      if (deposit.rows.isEmpty) return false;
      final rentalId = deposit.rows.first.assoc()['rental_id'];
      final result = await connection.execute(
        'DELETE FROM deposits WHERE deposit_id = :id',
        {'id': id},
      );
      if (result.affectedRows > BigInt.zero) {
        await _refreshInvoiceTotalByRental(connection, rentalId);
        return true;
      }
      return false;
    });
  }

  Future<int> createDeduction(
    int depositId,
    Map<String, Object?> data,
  ) async => DatabaseConnection.pool.transactional((connection) async {
    final depositResult = await connection.execute(
      '''
SELECT deposit_amount, refunded_amount, status FROM deposits
             WHERE deposit_id = :id FOR UPDATE''',
      {'id': depositId},
    );
    if (depositResult.rows.isEmpty) {
      throw const PaymentRuleException('Deposit not found.');
    }
    final dep = depositResult.rows.first.assoc();
    if (dep['status'] != 'checking') {
      throw const PaymentRuleException(
        'Deposit deductions can only be recorded while the deposit is checking.',
      );
    }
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
      '''
INSERT INTO deposit_deductions (deposit_id, reason, amount, description)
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
    if (_num(deposit.rows.first.assoc()['refunded_amount']) > 0) {
      throw const PaymentRuleException(
        'Deductions cannot be changed after a refund has been recorded.',
      );
    }
    final current = await connection.execute(
      'SELECT amount FROM deposit_deductions WHERE deposit_id = :id AND deduction_id = :deduction_id',
      {'id': depositId, 'deduction_id': deductionId},
    );
    if (current.rows.isEmpty) return false;
    final remaining = await connection.execute(
      '''
SELECT COALESCE(SUM(amount), 0) AS total FROM deposit_deductions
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

  /// Marks due deposits eligible and creates one in-app reminder per deposit.
  Future<int> processDueDeposits() async =>
      DatabaseConnection.pool.transactional((connection) async {
        final dueDeposits = await connection.execute(
          '''
SELECT deposit_id, rental_id, refund_due_datetime FROM deposits
             WHERE status = 'checking'
               AND refund_due_datetime <= CURRENT_TIMESTAMP
             ORDER BY refund_due_datetime, deposit_id
             LIMIT 100 FOR UPDATE SKIP LOCKED''',
        );
        var processed = 0;
        for (final row in dueDeposits.rows) {
          final deposit = row.assoc();
          final depositId = deposit['deposit_id'];
          final update = await connection.execute(
            '''
UPDATE deposits SET status = 'eligible_to_refund'
               WHERE deposit_id = :deposit_id AND status = 'checking'
                 AND refund_due_datetime <= CURRENT_TIMESTAMP''',
            {'deposit_id': depositId},
          );
          if (update.affectedRows == BigInt.zero) continue;
          await connection.execute(
            '''
INSERT INTO reminders (rental_id, deposit_id, reminder_type,
                 days_before, schedule_datetime, delivery_status, message)
               VALUES (:rental_id, :deposit_id, 'deposit_check', 0,
                 :schedule_datetime, 'pending', :message)''',
            {
              'rental_id': deposit['rental_id'],
              'deposit_id': depositId,
              'schedule_datetime': deposit['refund_due_datetime'],
              'message': 'Deposit $depositId is eligible to refund.',
            },
          );
          processed++;
        }
        return processed;
      });

  /// Returns deposit reminders and marks them delivered to the in-app inbox.
  Future<List<Map<String, Object?>>> reminders() async =>
      DatabaseConnection.pool.transactional((connection) async {
        await connection.execute(
          '''
UPDATE reminders SET delivery_status = 'sent',
               sent_at = COALESCE(sent_at, CURRENT_TIMESTAMP)
             WHERE reminder_type = 'deposit_check'
               AND delivery_status = 'pending' AND read_at IS NULL''',
        );
        final result = await connection.execute(
          '''
SELECT reminder_id, rental_id, deposit_id, reminder_type,
               schedule_datetime, delivery_status, message, sent_at,
               read_at, created_at
             FROM reminders WHERE reminder_type = 'deposit_check'
             ORDER BY schedule_datetime DESC, reminder_id DESC''',
        );
        return result.rows
            .map((row) => serializeDatabaseRow(row.assoc()))
            .toList();
      });

  /// Marks a Payments in-app reminder read. Repeated calls are safe.
  Future<bool> markReminderRead(int id) async =>
      DatabaseConnection.pool.transactional((connection) async {
        final reminder = await connection.execute(
          '''
SELECT reminder_id FROM reminders
             WHERE reminder_id = :id AND reminder_type = 'deposit_check'
             FOR UPDATE''',
          {'id': id},
        );
        if (reminder.rows.isEmpty) return false;
        await connection.execute(
          '''
UPDATE reminders SET read_at = COALESCE(read_at, CURRENT_TIMESTAMP)
             WHERE reminder_id = :id''',
          {'id': id},
        );
        return true;
      });

  static Future<int> _insertPayment(
    MySQLConnection connection,
    Map<String, Object?> data, {
    required int transactionId,
  }) async {
    await _validatePayment(connection, data);
    final result = await connection.execute(
      '''
INSERT INTO payments (payment_transaction_id, invoice_id, deposit_id, payment_type, payment_amount,
          payment_method, reference_no, payment_date_time, receipt_number, notes)
         VALUES (:payment_transaction_id, :invoice_id, :deposit_id, :payment_type, :payment_amount,
          :payment_method, :reference_no, COALESCE(:payment_date_time, CURRENT_TIMESTAMP),
          :receipt_number, :notes)''',
      {...data, 'payment_transaction_id': transactionId},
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
      if (invoice.rows.isEmpty) {
        throw const PaymentRuleException('Invoice not found.');
      }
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
        'SELECT deposit_amount, status FROM deposits WHERE deposit_id = :id FOR UPDATE',
        {'id': depositId},
      );
      if (deposit.rows.isEmpty) {
        throw const PaymentRuleException('Deposit not found.');
      }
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
          '''
SELECT COALESCE(SUM(amount), 0) AS total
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
        final depositAmount = _num(
          deposit.rows.first.assoc()['deposit_amount'],
        );
        final deductionTotal = _num(deductions.rows.first.assoc()['total']);
        final isFullRefund =
            amount + refunded >= depositAmount - 0.005 && deductionTotal == 0;
        final status = deposit.rows.first.assoc()['status'];
        if (isFullRefund && status != 'eligible_to_refund') {
          throw const PaymentRuleException(
            'Full deposit refunds require eligible_to_refund status.',
          );
        }
        if (!isFullRefund && status != 'checking') {
          throw const PaymentRuleException(
            'Partial deposit refunds are only allowed while checking.',
          );
        }
        if (!isFullRefund &&
            (deductionTotal <= 0 ||
                (amount + refunded + deductionTotal - depositAmount).abs() >=
                    0.005)) {
          throw const PaymentRuleException(
            'Partial refund amount and deductions must add up to the deposit amount.',
          );
        }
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
      '''
UPDATE invoices i SET paid_amount = GREATEST(0, COALESCE((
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

  static Future<void> _refreshInvoiceTotalByRental(
    MySQLConnection connection,
    Object? rentalId,
  ) async {
    if (rentalId == null) return;
    await connection.execute(
      '''
UPDATE invoices i JOIN rentals r ON r.rental_id = i.rental_id
         LEFT JOIN deposits d ON d.rental_id = r.rental_id
         SET i.rental_total = r.rental_total,
             i.deposit_amount = COALESCE(d.deposit_amount, 0),
             i.total_amount = r.rental_total + COALESCE(d.deposit_amount, 0)
         WHERE i.rental_id = :rental_id''',
      {'rental_id': rentalId},
    );
    final invoice = await connection.execute(
      'SELECT invoice_id FROM invoices WHERE rental_id = :rental_id',
      {'rental_id': rentalId},
    );
    if (invoice.rows.isNotEmpty) {
      await _refreshInvoice(
        connection,
        invoice.rows.first.assoc()['invoice_id'],
      );
    }
  }

  static Future<void> _refreshInvoiceTotalByDeposit(
    MySQLConnection connection,
    Object? depositId,
  ) async {
    if (depositId == null) return;
    final result = await connection.execute(
      'SELECT rental_id FROM deposits WHERE deposit_id = :id',
      {'id': depositId},
    );
    if (result.rows.isNotEmpty) {
      await _refreshInvoiceTotalByRental(
        connection,
        result.rows.first.assoc()['rental_id'],
      );
    }
  }

  static Future<void> _refreshDeposit(
    MySQLConnection connection,
    Object? id,
  ) async {
    if (id == null) return;
    await connection.execute(
      '''
UPDATE deposits d SET refunded_amount = COALESCE((SELECT SUM(p.payment_amount)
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
           WHEN d.status IN ('partially_refunded', 'refunded')
             THEN CASE WHEN COALESCE((SELECT SUM(x.amount) FROM deposit_deductions x
               WHERE x.deposit_id = d.deposit_id), 0) > 0
               THEN 'checking' ELSE 'eligible_to_refund' END
           WHEN d.status IN ('checking', 'eligible_to_refund') THEN d.status
           WHEN COALESCE((SELECT SUM(p.payment_amount) FROM payments p
             WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'deposit'), 0)
             >= d.deposit_amount THEN 'holding'
           ELSE 'pending' END WHERE d.deposit_id = :id''',
      {'id': id},
    );
  }

  static const _invoiceQuery = '''
SELECT i.invoice_id, i.rental_id, i.invoice_no,
      i.rental_total, i.deposit_amount, i.total_amount, i.paid_amount,
      GREATEST(0, i.total_amount - i.paid_amount) AS balance_amount,
      i.payment_status, i.issue_date, i.created_at, i.updated_at,
      r.start_datetime, r.end_datetime, c.customer_id, c.full_name AS customer_name,
      v.vehicle_id, v.plate_no, v.model, v.category
    FROM invoices i JOIN rentals r ON r.rental_id = i.rental_id
    JOIN customers c ON c.customer_id = r.customer_id
    JOIN vehicles v ON v.vehicle_id = r.vehicle_id''';

  static const _depositQuery = '''
SELECT d.deposit_id, d.rental_id, d.deposit_amount,
      d.checking_start_datetime, d.refund_due_datetime, d.status, d.is_deducted,
      d.refunded_amount, d.description, d.created_at, d.updated_at,
      COALESCE((SELECT SUM(p.payment_amount) FROM payments p
        WHERE p.deposit_id = d.deposit_id AND p.payment_type = 'deposit'), 0)
        AS collected_amount,
      COALESCE((SELECT SUM(x.amount) FROM deposit_deductions x
        WHERE x.deposit_id = d.deposit_id), 0) AS deducted_amount,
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
