import 'package:material_ui/material_ui.dart';

import '../models/deposit.dart';
import '../theme/rent_easy_theme.dart';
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
      color: RentEasyTheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: RentEasyTheme.outline),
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
                color: RentEasyTheme.primary,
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
                            color: RentEasyTheme.ink,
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
                            color: RentEasyTheme.neutralInk,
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
            Divider(height: 1, color: RentEasyTheme.outline),
            const SizedBox(height: 10),

            // Row 3: deposit (left) + note (right)
            Row(
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Deposit ',
                        style: textTheme.bodySmall?.copyWith(
                          color: RentEasyTheme.muted,
                        ),
                      ),
                      TextSpan(
                        text: 'RM ${collectedAmount.toStringAsFixed(2)}',
                        style: RentEasyTypography.heroAmount.copyWith(
                          color: RentEasyTheme.ink,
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
                    style: textTheme.bodySmall?.copyWith(
                      color: RentEasyTheme.neutralInk,
                    ),
                  ),
                ),
              ],
            ),

            if (showAction) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: status == DepositStatus.eligibleToRefund
                    ? ElevatedButton(
                        onPressed: onPrimaryAction,
                        child: Text(primaryActionLabel!),
                      )
                    : OutlinedButton(
                        onPressed: onPrimaryAction,
                        child: Text(primaryActionLabel!),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
