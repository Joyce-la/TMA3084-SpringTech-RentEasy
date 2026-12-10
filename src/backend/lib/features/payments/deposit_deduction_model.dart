import 'package:backend/features/payments/database_row.dart';

/// JSON representation of a deposit deduction row.
class DepositDeductionModel {
  const DepositDeductionModel(this.values);
  final Map<String, Object?> values;

  factory DepositDeductionModel.fromRow(Map<String, dynamic> row) =>
      DepositDeductionModel(serializeDatabaseRow(row));

  Map<String, Object?> toJson() => values;
}
