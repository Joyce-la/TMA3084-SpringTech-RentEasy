import 'package:backend/features/payments/database_row.dart';

/// JSON representation of an invoice joined with its rental/customer/vehicle.
class InvoiceModel {
  const InvoiceModel(this.values);
  final Map<String, Object?> values;

  factory InvoiceModel.fromRow(Map<String, dynamic> row) =>
      InvoiceModel(serializeDatabaseRow(row));

  Map<String, Object?> toJson() => values;
}
