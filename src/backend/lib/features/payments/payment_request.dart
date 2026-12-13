/// Validated request payloads accepted by the Payments API.
class PaymentRequest {
  const PaymentRequest._(this.values);

  final Map<String, Object?> values;

  static const paymentTypes = {'rental', 'deposit', 'refund'};
  static const paymentMethods = {
    'cash',
    'bank_transfer',
    'online_transfer',
    'other',
  };

  static PaymentRequest? tryParse(Object? json) {
    if (json is! Map) return null;
    final type = json['payment_type'];
    final method = json['payment_method'];
    final amount = _number(json['payment_amount']);
    if (type is! String ||
        !paymentTypes.contains(type) ||
        method is! String ||
        !paymentMethods.contains(method) ||
        amount == null ||
        amount <= 0) {
      return null;
    }

    final invoiceId = _optionalId(json['invoice_id']);
    final depositId = _optionalId(json['deposit_id']);
    if (invoiceId == _invalid || depositId == _invalid) return null;
    if (type == 'rental' && (invoiceId == null || depositId != null)) {
      return null;
    }
    if (type == 'deposit' && depositId == null) return null;
    if (type == 'refund' && invoiceId == null && depositId == null) {
      return null;
    }

    final reference = _optionalText(json['reference_no']);
    final receipt = _requiredText(json['receipt_number']);
    final notes = _optionalText(json['notes']);
    final date = _optionalDateTime(json['payment_date_time']);
    if (reference == _invalid ||
        notes == _invalid ||
        date == _invalid ||
        receipt == null ||
        receipt.length > 50) {
      return null;
    }

    return PaymentRequest._({
      'invoice_id': invoiceId,
      'deposit_id': depositId,
      'payment_type': type,
      'payment_amount': amount,
      'payment_method': method,
      'reference_no': reference,
      'receipt_number': receipt,
      'notes': notes,
      'payment_date_time': date,
    });
  }

  static Object? _optionalId(Object? value) {
    if (value == null) return null;
    if (value is int && value > 0) return value;
    return _invalid;
  }

  static double? _number(Object? value) {
    if (value is! num || !value.isFinite) return null;
    final number = value.toDouble();
    if (number.abs() > 99999999.99 ||
        (number * 100 - (number * 100).round()).abs() > 0.000001) {
      return null;
    }
    return number;
  }

  static String? _requiredText(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static Object? _optionalText(Object? value) {
    if (value == null) return null;
    if (value is! String) return _invalid;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static Object? _optionalDateTime(Object? value) {
    if (value == null) return null;
    if (value is! String) return _invalid;
    final parsed = DateTime.tryParse(value);
    return parsed?.toIso8601String() ?? _invalid;
  }
}

/// A single receipt that may be allocated across an invoice and a deposit.
class PaymentTransactionRequest {
  const PaymentTransactionRequest._(this.values, this.allocations);

  final Map<String, Object?> values;
  final List<Map<String, Object?>> allocations;

  static PaymentTransactionRequest? tryParse(Object? json) {
    if (json is! Map) return null;
    final receipt = PaymentRequest._requiredText(json['receipt_number']);
    final method = json['payment_method'];
    final reference = PaymentRequest._optionalText(json['reference_no']);
    final notes = PaymentRequest._optionalText(json['notes']);
    final date = PaymentRequest._optionalDateTime(json['payment_date_time']);
    final total = PaymentRequest._number(json['total_amount']);
    final rawAllocations = json['allocations'];
    if (receipt == null ||
        receipt.length > 50 ||
        method is! String ||
        !PaymentRequest.paymentMethods.contains(method) ||
        reference == _invalid ||
        notes == _invalid ||
        date == _invalid ||
        total == null ||
        total <= 0 ||
        rawAllocations is! List ||
        rawAllocations.isEmpty) {
      return null;
    }

    final allocations = <Map<String, Object?>>[];
    var sum = 0.0;
    for (final raw in rawAllocations) {
      if (raw is! Map) return null;
      final type = raw['payment_type'];
      final amount = PaymentRequest._number(raw['payment_amount']);
      final invoiceId = PaymentRequest._optionalId(raw['invoice_id']);
      final depositId = PaymentRequest._optionalId(raw['deposit_id']);
      if (type is! String ||
          !PaymentRequest.paymentTypes.contains(type) ||
          amount == null ||
          amount <= 0 ||
          invoiceId == _invalid ||
          depositId == _invalid) {
        return null;
      }
      if ((type == 'rental' && (invoiceId == null || depositId != null)) ||
          (type == 'deposit' && depositId == null) ||
          (type == 'refund' && invoiceId == null && depositId == null)) {
        return null;
      }
      // Refunds carry their own refund workflow and cannot be combined with
      // other receipt allocations.
      if (type == 'refund' &&
          (rawAllocations.length != 1 || allocations.isNotEmpty)) {
        return null;
      }
      sum += amount;
      allocations.add({
        'invoice_id': invoiceId,
        'deposit_id': depositId,
        'payment_type': type,
        'payment_amount': amount,
      });
    }
    if ((sum - total).abs() >= 0.005) return null;
    return PaymentTransactionRequest._({
      'receipt_number': receipt,
      'total_amount': total,
      'payment_method': method,
      'reference_no': reference,
      'payment_date_time': date,
      'notes': notes,
    }, allocations);
  }
}

/// Validated invoice create/update request.
class InvoiceRequest {
  const InvoiceRequest._(this.values);
  final Map<String, Object?> values;

  static InvoiceRequest? tryParse(Object? json, {bool update = false}) {
    if (json is! Map) return null;
    final rentalId = json['rental_id'];
    final number = json['invoice_no'];
    if ((!update && (rentalId is! int || rentalId <= 0)) ||
        (rentalId != null && (rentalId is! int || rentalId <= 0)) ||
        (!update &&
            (number is! String ||
                number.trim().isEmpty ||
                number.length > 50)) ||
        (number != null &&
            (number is! String ||
                number.trim().isEmpty ||
                number.length > 50)) ||
        (update && rentalId == null && number == null) ||
        json.containsKey('rental_total') ||
        json.containsKey('deposit_amount') ||
        json.containsKey('total_amount')) {
      return null;
    }

    final values = <String, Object?>{
      'rental_id': rentalId,
      'invoice_no': number is String ? number.trim() : null,
    };
    return InvoiceRequest._(values);
  }
}

/// Validated deposit create/update payload.
class DepositRequest {
  const DepositRequest._(this.values);
  final Map<String, Object?> values;
  static const statuses = {
    'pending',
    'holding',
    'checking',
    'eligible_to_refund',
  };

  static DepositRequest? tryParse(Object? json, {bool update = false}) {
    if (json is! Map) return null;
    final rentalId = json['rental_id'];
    final amount = json['deposit_amount'];
    final status = json['status'];
    if ((!update && (rentalId is! int || rentalId <= 0)) ||
        (rentalId != null && (rentalId is! int || rentalId <= 0)) ||
        (!update &&
            (amount is! num ||
                !amount.isFinite ||
                amount <= 0 ||
                amount > 99999999.99 ||
                (amount * 100 - (amount * 100).round()).abs() > 0.000001)) ||
        (amount != null &&
            (amount is! num ||
                !amount.isFinite ||
                amount <= 0 ||
                amount > 99999999.99 ||
                (amount * 100 - (amount * 100).round()).abs() > 0.000001)) ||
        (status != null &&
            (status is! String ||
                !statuses.contains(status) ||
                !update && status != 'pending' ||
                update &&
                    status != 'checking' &&
                    status != 'eligible_to_refund'))) {
      return null;
    }
    if (json.containsKey('checking_start_datetime') ||
        json.containsKey('refund_due_datetime')) {
      return null;
    }
    final description = json['description'];
    if (description != null && description is! String) return null;
    return DepositRequest._({
      'rental_id': rentalId,
      'deposit_amount': amount is num ? amount.toDouble() : null,
      'status': status,
      'checking_start_datetime': null,
      'refund_due_datetime': null,
      'description': description is String ? description.trim() : null,
    });
  }
}

/// Validated deposit deduction payload.
class DeductionRequest {
  const DeductionRequest(this.values);
  final Map<String, Object?> values;

  static DeductionRequest? tryParse(Object? json) {
    if (json is! Map) return null;
    final reason = json['reason'];
    final amount = json['amount'];
    final description = json['description'];
    if (reason is! String ||
        reason.trim().isEmpty ||
        reason.length > 100 ||
        amount is! num ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > 99999999.99 ||
        (amount * 100 - (amount * 100).round()).abs() > 0.000001 ||
        (description != null && description is! String)) {
      return null;
    }
    return DeductionRequest({
      'reason': reason.trim(),
      'amount': amount.toDouble(),
      'description': description is String ? description.trim() : null,
    });
  }
}

const _invalid = Object();
