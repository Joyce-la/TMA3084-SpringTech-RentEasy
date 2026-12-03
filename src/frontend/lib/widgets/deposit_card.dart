import 'package:material_ui/material_ui.dart';

import '../models/deposit.dart';
import '../theme/rent_easy_typography.dart';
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
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF666C7A);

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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showAction = primaryActionLabel != null && onPrimaryAction != null;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: const Color(0xFFFFFFFF),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E5EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: invoice no.
            Text(
              invoiceNumber,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: RentEasyTypography.code.copyWith(
                color: const Color(0xFF1976D2),
                fontSize: 13,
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
                          style: textTheme.titleMedium?.copyWith(
                            color: _ink,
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
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Deposit ',
                        style: textTheme.bodySmall?.copyWith(color: _muted),
                      ),
                      TextSpan(
                        text: 'RM ${collectedAmount.toStringAsFixed(2)}',
                        style: RentEasyTypography.heroAmount.copyWith(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusDetail,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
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
                    foregroundColor: const Color(0xFF1976D2),
                    backgroundColor: status == DepositStatus.eligibleToRefund
                        ? const Color(0xFF1976D2)
                        : Colors.white,
                    side: const BorderSide(color: Color(0xFF1976D2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    overlayColor: status == DepositStatus.eligibleToRefund
                        ? Colors.white.withValues(alpha: 0.15)
                        : const Color(0xFF1976D2).withValues(alpha: 0.10),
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
    );
  }
}
