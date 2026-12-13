import 'package:backend/features/payments/database_row.dart';

/// JSON representation of a payment record.
class PaymentModel {

  const PaymentModel(this.values);
  factory PaymentModel.fromRow(Map<String, dynamic> row) =>
      PaymentModel(serializeDatabaseRow(row));
  final Map<String, Object?> values;

  Map<String, Object?> toJson() => values;
}
