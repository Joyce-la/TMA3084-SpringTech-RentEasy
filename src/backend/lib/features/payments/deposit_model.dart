import 'package:backend/features/payments/database_row.dart';

/// JSON representation of a deposit joined with its rental/customer/vehicle.
class DepositModel {
  const DepositModel(this.values);
  final Map<String, Object?> values;

  factory DepositModel.fromRow(Map<String, dynamic> row) =>
      DepositModel(serializeDatabaseRow(row));

  Map<String, Object?> toJson() => values;
}
