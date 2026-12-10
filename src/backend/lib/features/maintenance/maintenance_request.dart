/// Database values accepted for maintenance categories and statuses.
/// Category values accepted by the Maintenance database and API.
const maintenanceCategories = {
  'repair',
  'preventiveUpkeep',
  'insurance',
  'roadTax',
};

/// Persisted service statuses accepted by the Maintenance API.
const maintenanceStatuses = {'overdue', 'scheduled', 'in_progress', 'done'};

/// Validates and normalizes a maintenance JSON body for create or update.
///
/// Status is derived from the reporting dates and completion date so that an
/// outdated client value cannot turn a completed record overdue.
/// Returns `null` when a field or cross-field business rule is invalid.
Map<String, Object?>? parseMaintenanceRequest(
  Object? body, {
  DateTime Function()? now,
}) {
  if (body is! Map<String, dynamic>) return null;

  final vehicleId = _positiveInt(body['vehicle_id']);
  final category = body['service_category'];
  final serviceType = _requiredText(body['service_type']);
  final startDate = _strictDate(body['start_date']);
  final endDate = _strictDate(body['end_date']);
  final completedDate = _optionalStrictDate(body['completed_date']);
  final status = body['service_status'];
  final cost = _cost(body['cost']);
  final workshop = _requiredText(body['workshop_name']);
  final description = _optionalText(body['description']);

  if (vehicleId == null ||
      category is! String ||
      !maintenanceCategories.contains(category) ||
      serviceType == null ||
      startDate == null ||
      endDate == null ||
      completedDate == _invalid ||
      status is! String ||
      !maintenanceStatuses.contains(status) ||
      cost == null ||
      workshop == null ||
      description == _invalid) {
    return null;
  }

  final categoryValue = category;
  final start = startDate;
  final end = endDate;
  final completed = completedDate as DateTime?;
  if (end.isBefore(start)) return null;
  if ((categoryValue == 'insurance' || categoryValue == 'roadTax') &&
      !end.isAfter(start)) {
    return null;
  }

  final malaysiaToday = _dateOnly(
    (now ?? _malaysiaNow)(),
  );
  final completion = completed;
  if (completion != null) {
    if (completion.isAfter(malaysiaToday)) return null;
    if (categoryValue != 'insurance' &&
        categoryValue != 'roadTax' &&
        completion.isBefore(start)) {
      return null;
    }
  }
  if ((status == 'done') != (completion != null)) return null;

  final serviceStatus = _deriveStatus(
    category: categoryValue,
    start: start,
    end: end,
    completed: completion,
    today: malaysiaToday,
  );

  return {
    'vehicle_id': vehicleId,
    'service_category': categoryValue,
    'service_type': serviceType,
    'start_date': _formatDate(start),
    'end_date': _formatDate(end),
    'completed_date': completed == null ? null : _formatDate(completed),
    'service_status': serviceStatus,
    'cost': cost,
    'workshop_name': workshop,
    'description': description,
  };
}

String _deriveStatus({
  required String category,
  required DateTime start,
  required DateTime end,
  required DateTime? completed,
  required DateTime today,
}) {
  if (completed != null) return 'done';
  if (today.isAfter(end)) return 'overdue';
  if (category == 'insurance' ||
      category == 'roadTax' ||
      today.isBefore(start)) {
    return 'scheduled';
  }
  return 'in_progress';
}

DateTime _malaysiaNow() => DateTime.now().toUtc().add(const Duration(hours: 8));

Object? _optionalStrictDate(Object? value) {
  if (value == null || value == '') return null;
  return _strictDate(value) ?? _invalid;
}

DateTime? _strictDate(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    return null;
  }
  final date = DateTime.tryParse(value);
  if (date == null || _formatDate(date) != value) return null;
  return date;
}

String _formatDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

const _invalid = Object();

int? _positiveInt(Object? value) => switch (value) {
  int number when number > 0 => number,
  num number when number > 0 && number == number.toInt() => number.toInt(),
  _ => null,
};

String? _requiredText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

Object? _optionalText(Object? value) {
  if (value == null) return '';
  if (value is! String) return _invalid;
  return value.trim();
}

double? _cost(Object? value) {
  final amount = switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text),
    _ => null,
  };
  if (amount == null ||
      !amount.isFinite ||
      amount < 0 ||
      amount > 99999999.99) {
    return null;
  }
  return amount;
}
