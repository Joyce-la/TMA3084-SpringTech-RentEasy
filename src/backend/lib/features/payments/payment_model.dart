import 'package:backend/features/payments/database_row.dart';

/// JSON representation of a payment record.
class PaymentModel {
  const PaymentModel(this.values);
  final Map<String, Object?> values;

  factory PaymentModel.fromRow(Map<String, dynamic> row) =>
      PaymentModel(serializeDatabaseRow(row));

  Map<String, Object?> toJson() => values;
}
