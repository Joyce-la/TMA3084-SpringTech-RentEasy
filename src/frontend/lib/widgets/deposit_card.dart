import 'package:material_ui/material_ui.dart';

import '../models/deposit.dart';
import 'deposit_status_tag.dart';

export '../models/deposit.dart' show DepositStatus;

class DepositCard extends StatelessWidget {
  const DepositCard({
    super.key,
    required this.invoiceNumber,
    required this.customerName,
    required this.plateNumber,
    required this.status,
    required this.collectedAmount,
    required this.statusDetail,
    this.refundedAmount,
    this.onPrimaryAction,
  });

  static const Color navyBlue = Color(0xFF071957);

  final String invoiceNumber;
  final String customerName;
  final String plateNumber;
  final DepositStatus status;
  final double collectedAmount;
  final String statusDetail;
  final double? refundedAmount;
  final VoidCallback? onPrimaryAction;

  String? get primaryActionLabel => switch (status) {
    DepositStatus.eligibleToRefund => 'Refund',
    DepositStatus.checking => 'Record Incident',
    _ => null,
  };

  Color get accentColor => switch (status) {
    DepositStatus.eligibleToRefund => const Color(0xFF2E7D32),
    DepositStatus.checking => const Color(0xFFE08A1E),
    _ => const Color(0xFF8A8D99),
  };

  @override
  Widget build(BuildContext context) {
    final showAction = primaryActionLabel != null && onPrimaryAction != null;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E5EF)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: invoice no.
                    Text(
                      invoiceNumber,
                      style: const TextStyle(
                        color: Colors.blue,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Row 2: customer · plate + status tag
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  customerName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  ' · $plateNumber',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        DepositStatusTag(status: status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Divider(height: 1, color: Colors.grey.shade300),
                    const SizedBox(height: 10),

                    // Row 3: deposit (left) + note (right)
                    Row(
                      children: [
                        Text(
                          'Deposit RM ${collectedAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            statusDetail,
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (showAction) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton(
                          onPressed: onPrimaryAction,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: navyBlue,
                            backgroundColor:
                                status == DepositStatus.eligibleToRefund
                                ? navyBlue
                                : Colors.white,
                            side: const BorderSide(color: navyBlue),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            primaryActionLabel!,
                            style: TextStyle(
                              color: status == DepositStatus.eligibleToRefund
                                  ? Colors.white
                                  : navyBlue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
