import 'api_client.dart';
import '../models/deposit.dart';
import '../models/invoice.dart';

class PaymentsApi {
  const PaymentsApi({required this.apiClient});

  final ApiClient apiClient;

  Future<Map<String, dynamic>> createInvoice({required int rentalId}) async {
    final data = await apiClient.post(
      '/payments/invoices',
      body: {'rental_id': rentalId},
    );
    return _asMap(data, 'Created invoice');
  }

  Future<List<InvoiceData>> getInvoices() async {
    final results = await Future.wait([
      apiClient.get('/payments/invoices'),
      apiClient.get('/payments/records'),
    ]);
    final paymentRecords = _asList(results[1], 'Payment list');
    final paymentsByInvoice = <int, List<InvoicePaymentData>>{};
    for (final record in paymentRecords) {
      final payment = _asMap(record, 'Payment');
      final invoiceId = _int(payment['invoice_id']);
      if (invoiceId == null) continue;
      paymentsByInvoice
          .putIfAbsent(invoiceId, () => [])
          .add(_invoicePaymentFromJson(payment));
    }

    return _asList(results[0], 'Invoice list')
        .map((item) {
          final json = _asMap(item, 'Invoice');
          final invoiceId = _requiredInt(json['invoice_id'], 'invoice_id');
          final rentalTotal = _number(json['rental_total'], 'rental_total');
          final deposit = _number(json['deposit_amount'], 'deposit_amount');
          return InvoiceData(
            invoiceId: invoiceId,
            invoiceNumber: _string(json['invoice_no']),
            customerName: _string(json['customer_name']),
            carType: _vehicleDescription(json),
            plateNumber: _string(json['plate_no']),
            date: _displayDate(json['issue_date']),
            pickupDate: _displayDate(json['start_datetime']),
            returnDate: _displayDate(json['end_datetime']),
            rental: rentalTotal,
            delivery: 0,
            outstation: 0,
            deposit: deposit,
            addOns: 0,
            discount: 0,
            paidAmount: _number(json['paid_amount'], 'paid_amount'),
            status: _invoiceStatus(json['payment_status']),
            payments: List.unmodifiable(
              paymentsByInvoice[invoiceId] ?? const [],
            ),
          );
        })
        .toList(growable: false);
  }

  Future<List<DepositData>> getDeposits() async {
    final data = await apiClient.get('/payments/deposits');
    return _asList(data, 'Deposit list')
        .map((item) {
          final json = _asMap(item, 'Deposit');
          final deductedAmount = _number(
            json['deducted_amount'],
            'deducted_amount',
          );
          final description = _string(json['description']);
          final detail = deductedAmount > 0
              ? 'Deducted RM ${deductedAmount.toStringAsFixed(2)}'
                    '${description.isEmpty ? '' : ' · $description'}'
              : description.isEmpty
              ? _depositStatusLabel(json['status'])
              : description;
          return DepositData(
            depositId: _requiredInt(json['deposit_id'], 'deposit_id'),
            invoiceNumber: _string(json['invoice_no']).isEmpty
                ? 'Rental ${_string(json['rental_id'])}'
                : _string(json['invoice_no']),
            customerName: _string(json['customer_name']),
            plateNumber: _string(json['plate_no']),
            carType: _vehicleDescription(json),
            status: _depositStatus(json['status']),
            collectedAmount: _number(
              json['collected_amount'],
              'collected_amount',
            ),
            statusDetail: detail,
            returnedDate: _displayDate(json['end_datetime']),
            refundedAmount: _number(json['refunded_amount'], 'refunded_amount'),
            depositAmount: _number(json['deposit_amount'], 'deposit_amount'),
            deductedAmount: deductedAmount,
          );
        })
        .toList(growable: false);
  }

  Future<void> recordPayment({
    required int invoiceId,
    required int? depositId,
    required double totalAmount,
    required double rentalAmount,
    required double depositAmount,
    required String method,
    required String reference,
    required DateTime date,
  }) async {
    if (depositAmount > 0 && depositId == null) {
      throw const ApiException('This invoice has no linked deposit record.');
    }
    final allocations = <Map<String, Object?>>[
      if (rentalAmount > 0)
        {
          'invoice_id': invoiceId,
          'payment_type': 'rental',
          'payment_amount': rentalAmount,
        },
      if (depositAmount > 0)
        {
          'invoice_id': invoiceId,
          'deposit_id': depositId,
          'payment_type': 'deposit',
          'payment_amount': depositAmount,
        },
    ];
    await apiClient.post(
      '/payments/records',
      body: {
        'receipt_number': _newReceiptNumber(),
        'total_amount': totalAmount,
        'payment_method': _paymentMethod(method),
        'reference_no': reference.trim().isEmpty ? null : reference.trim(),
        'payment_date_time': _dateTime(date),
        'allocations': allocations,
      },
    );
  }

  Future<void> recordDepositRefund({
    required int depositId,
    required int? invoiceId,
    required double refundAmount,
    required double deductionAmount,
    required String method,
    required String reference,
    required String description,
  }) async {
    if (deductionAmount > 0) {
      await apiClient.post(
        '/payments/deposits/$depositId/deductions',
        body: {
          'reason': 'Deposit deduction',
          'amount': deductionAmount,
          'description': description.trim(),
        },
      );
    }
    await apiClient.post(
      '/payments/records',
      body: {
        'receipt_number': _newReceiptNumber(),
        'total_amount': refundAmount,
        'payment_method': _paymentMethod(method),
        'reference_no': reference.trim().isEmpty ? null : reference.trim(),
        'notes': description.trim().isEmpty ? null : description.trim(),
        'payment_date_time': _dateTime(DateTime.now()),
        'allocations': [
          {
            'invoice_id': invoiceId,
            'deposit_id': depositId,
            'payment_type': 'refund',
            'payment_amount': refundAmount,
          },
        ],
      },
    );
  }

  static InvoicePaymentData _invoicePaymentFromJson(Map<String, dynamic> json) {
    final type = _string(json['payment_type']);
    final amount = _number(json['payment_amount'], 'payment_amount');
    final isDeposit =
        type == 'deposit' || (type == 'refund' && json['deposit_id'] != null);
    return InvoicePaymentData(
      date: _displayDate(json['payment_date_time'], includeYear: false),
      method: _paymentMethodLabel(json['payment_method']),
      description: isDeposit ? 'Deposit' : 'Rental charges',
      amount: type == 'refund' ? -amount : amount,
    );
  }

  static String _newReceiptNumber() =>
      'RCT-${DateTime.now().microsecondsSinceEpoch}';

  static String _dateTime(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day 12:00:00';
  }

  static String _paymentMethod(String label) => switch (label) {
    'Bank transfer' => 'bank_transfer',
    'Online transfer' => 'online_transfer',
    'Other' => 'other',
    _ => 'cash',
  };

  static String _paymentMethodLabel(Object? value) => switch (value) {
    'bank_transfer' => 'Bank transfer',
    'online_transfer' => 'Online transfer',
    'other' => 'Other',
    _ => 'Cash',
  };

  static InvoicePaymentStatus _invoiceStatus(Object? value) => switch (value) {
    'unpaid' => InvoicePaymentStatus.unpaid,
    'partially_paid' => InvoicePaymentStatus.partiallyPaid,
    'paid' => InvoicePaymentStatus.paid,
    _ => throw ApiException('Unknown invoice status: $value.'),
  };

  static DepositStatus _depositStatus(Object? value) => switch (value) {
    'eligible_to_refund' => DepositStatus.eligibleToRefund,
    'checking' => DepositStatus.checking,
    'pending' => DepositStatus.pending,
    'holding' => DepositStatus.holding,
    'partially_refunded' => DepositStatus.partiallyRefunded,
    'refunded' => DepositStatus.refunded,
    _ => throw ApiException('Unknown deposit status: $value.'),
  };

  static String _depositStatusLabel(Object? value) => switch (value) {
    'eligible_to_refund' => 'Eligible to refund',
    'checking' => 'Deposit under checking',
    'pending' => 'Deposit pending',
    'holding' => 'Deposit held',
    'partially_refunded' => 'Partially refunded',
    'refunded' => 'Refunded',
    _ => 'Deposit status unavailable',
  };

  static String _vehicleDescription(Map<String, dynamic> json) {
    final category = _string(json['category']);
    final model = _string(json['model']);
    if (category.isEmpty) return model;
    if (model.isEmpty) return category;
    return '$category ($model)';
  }

  static String _displayDate(Object? value, {bool includeYear = true}) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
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
    final formatted = '${date.day} ${months[date.month - 1]}';
    return includeYear ? '$formatted ${date.year}' : formatted;
  }

  static List<Object?> _asList(Object? value, String label) {
    if (value is List) return value;
    throw ApiException('The $label response is invalid.');
  }

  static Map<String, dynamic> _asMap(Object? value, String label) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw ApiException('The $label response is invalid.');
  }

  static String _string(Object? value) => value?.toString() ?? '';

  static int _requiredInt(Object? value, String field) {
    final parsed = _int(value);
    if (parsed == null || parsed <= 0) {
      throw ApiException('The Payments API returned an invalid $field.');
    }
    return parsed;
  }

  static int? _int(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text),
    _ => null,
  };

  static double _number(Object? value, String field) {
    final parsed = switch (value) {
      num number => number.toDouble(),
      String text => double.tryParse(text),
      _ => null,
    };
    if (parsed == null || !parsed.isFinite) {
      throw ApiException('The Payments API returned an invalid $field.');
    }
    return parsed;
  }
}
