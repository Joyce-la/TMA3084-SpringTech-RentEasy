import 'package:backend/features/payments/database_row.dart';

/// JSON representation of an invoice joined with its rental/customer/vehicle.
class InvoiceModel {

  const InvoiceModel(this.values);
  factory InvoiceModel.fromRow(Map<String, dynamic> row) =>
      InvoiceModel(serializeDatabaseRow(row));
  final Map<String, Object?> values;

  Map<String, Object?> toJson() => values;
}
