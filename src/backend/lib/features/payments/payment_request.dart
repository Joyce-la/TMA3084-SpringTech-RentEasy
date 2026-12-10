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
        amount <= 0)
      return null;

    final invoiceId = _optionalId(json['invoice_id']);
    final depositId = _optionalId(json['deposit_id']);
    if (invoiceId == _invalid || depositId == _invalid) return null;
    if (type == 'rental' && (invoiceId == null || depositId != null))
      return null;
    if (type == 'deposit' && depositId == null) return null;
    if (type == 'refund' &&
        (invoiceId == null && depositId == null ||
            invoiceId != null && depositId != null))
      return null;

    final reference = _optionalText(json['reference_no']);
    final receipt = _requiredText(json['receipt_number']);
    final notes = _optionalText(json['notes']);
    final date = _optionalDateTime(json['payment_date_time']);
    if (reference == _invalid ||
        notes == _invalid ||
        date == _invalid ||
        receipt == null ||
        receipt.length > 50)
      return null;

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
    return value.toDouble();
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

/// Validated invoice create/update request.
class InvoiceRequest {
  const InvoiceRequest._(this.values);
  final Map<String, Object?> values;

  static InvoiceRequest? tryParse(Object? json, {bool update = false}) {
    if (json is! Map) return null;
    final rentalId = json['rental_id'];
    final number = json['invoice_no'];
    final rentalTotal = _amount(json['rental_total']);
    final depositAmount = json.containsKey('deposit_amount')
        ? _amount(json['deposit_amount'])
        : (update ? null : 0.0);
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
        rentalTotal == null ||
        (json.containsKey('deposit_amount') && depositAmount == null) ||
        (!update && depositAmount == null))
      return null;

    final values = <String, Object?>{
      'rental_id': rentalId,
      'invoice_no': number is String ? number.trim() : null,
      'rental_total': rentalTotal,
      'deposit_amount': depositAmount,
      if (depositAmount != null) 'total_amount': rentalTotal + depositAmount,
    };
    return InvoiceRequest._(values);
  }

  static double? _amount(Object? value) {
    if (value is! num || !value.isFinite || value < 0) return null;
    return value.toDouble();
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
        (!update && (amount is! num || !amount.isFinite || amount <= 0)) ||
        (amount != null &&
            (amount is! num || !amount.isFinite || amount <= 0)) ||
        (status != null && (status is! String || !statuses.contains(status)))) {
      return null;
    }
    final checking = _date(json['checking_start_datetime']);
    final due = _date(json['refund_due_datetime']);
    final description = json['description'];
    if (checking == _invalid ||
        due == _invalid ||
        (description != null && description is! String))
      return null;
    return DepositRequest._({
      'rental_id': rentalId,
      'deposit_amount': amount is num ? amount.toDouble() : null,
      'status': status,
      'checking_start_datetime': checking,
      'refund_due_datetime': due,
      'description': description is String ? description.trim() : null,
    });
  }

  static Object? _date(Object? value) {
    if (value == null || value == '') return null;
    if (value is! String) return _invalid;
    return DateTime.tryParse(value)?.toIso8601String() ?? _invalid;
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
        (description != null && description is! String))
      return null;
    return DeductionRequest({
      'reason': reason.trim(),
      'amount': amount.toDouble(),
      'description': description is String ? description.trim() : null,
    });
  }
}

const _invalid = Object();
