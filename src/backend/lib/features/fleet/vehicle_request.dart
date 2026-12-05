/// Status values accepted by the Vehicles table.
const vehicleStatuses = {
  'available',
  'rented',
  'maintenance',
  'unavailable',
};

/// Validates and normalizes a vehicle JSON body for create or update.
Map<String, Object?>? parseVehicleRequest(Object? body) {
  if (body is! Map<String, dynamic>) return null;

  final plateNo = _requiredText(body, 'plate_no');
  final model = _requiredText(body, 'model');
  final category = _requiredText(body, 'category');
  final status = _requiredText(body, 'status');
  if (plateNo == null || model == null || category == null || status == null) {
    return null;
  }
  if (!vehicleStatuses.contains(status)) return null;

  final insuranceNo = _optionalText(body, 'insurance_no');
  final insuranceExpiryDate = _optionalDate(body, 'insurance_expiry_date');
  final roadTaxExpiryDate = _optionalDate(body, 'road_tax_expiry_date');
  final photoUrl = _optionalUrl(body, 'photo_url');
  if (insuranceNo == _invalid ||
      insuranceExpiryDate == _invalid ||
      roadTaxExpiryDate == _invalid ||
      photoUrl == _invalid) {
    return null;
  }

  return {
    'plate_no': plateNo.toUpperCase(),
    'model': model,
    'category': category,
    'status': status,
    'insurance_no': insuranceNo,
    'insurance_expiry_date': insuranceExpiryDate,
    'road_tax_expiry_date': roadTaxExpiryDate,
    'photo_url': photoUrl,
  };
}

const _invalid = Object();

String? _requiredText(Map<String, dynamic> body, String key) {
  final value = body[key];
  if (value is! String || value.trim().isEmpty) return null;
  return value.trim();
}

Object? _optionalText(Map<String, dynamic> body, String key) {
  final value = body[key];
  if (value == null) return null;
  if (value is! String) return _invalid;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Object? _optionalDate(Map<String, dynamic> body, String key) {
  final value = body[key];
  if (value == null || value == '') return null;
  if (value is! String) return _invalid;
  final date = DateTime.tryParse(value);
  if (date == null) return _invalid;
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

Object? _optionalUrl(Map<String, dynamic> body, String key) {
  final value = body[key];
  if (value == null || value == '') return null;
  if (value is! String) return _invalid;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return _invalid;
  }
  return uri.toString();
}
