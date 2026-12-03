import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';
import '../theme/rent_easy_theme.dart';
import '../theme/rent_easy_typography.dart';
import 'invoice_status_tag.dart';

export '../models/invoice.dart' show InvoicePaymentStatus;

class InvoiceCard extends StatelessWidget {
  const InvoiceCard({
    super.key,
    required this.invoiceNumber,
    required this.customerName,
    required this.plateNumber,
    required this.date,
    required this.paidAmount,
    required this.totalAmount,
    required this.status,
    this.vehicleDescription,
    this.onTap,
  });

  final String invoiceNumber;
  final String customerName;
  final String plateNumber;
  final String date;
  final double paidAmount;
  final double totalAmount;
  final InvoicePaymentStatus status;
  final String? vehicleDescription; // 只放在无障碍朗读里
  final VoidCallback? onTap;

  double get _balance => (totalAmount - paidAmount).clamp(0.0, totalAmount);

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Semantics(
      container: true,
      button: onTap != null,
      label:
          '$customerName, $plateNumber'
          '${vehicleDescription != null ? ', $vehicleDescription' : ''}, '
          'invoice $invoiceNumber, total ${_money(totalAmount)}, '
          'balance ${_money(_balance)}',
      child: ExcludeSemantics(
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: RentEasyTheme.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: RentEasyTheme.outline),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: invoice no. (left) + date (right)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          invoiceNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RentEasyTypography.code.copyWith(
                            color: RentEasyTheme.primary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        date,
                        style: RentEasyTypography.tabularNumbers.copyWith(
                          color: RentEasyTheme.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Row 2: customer · plate + status tag
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: customerName,
                                style: textTheme.titleMedium?.copyWith(
                                  color: RentEasyTheme.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text: ' · $plateNumber',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: RentEasyTheme.neutralInk,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InvoiceStatusTag(status: status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Divider(height: 1, color: RentEasyTheme.outline),
                  const SizedBox(height: 10),

                  // Row 3: total (left) + balance (right)
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Total ',
                                style: textTheme.bodySmall?.copyWith(
                                  color: RentEasyTheme.muted,
                                ),
                              ),
                              TextSpan(
                                text: _money(totalAmount),
                                style: RentEasyTypography.heroAmount.copyWith(
                                  color: RentEasyTheme.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500, // 原来是 w700
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Balance ',
                              style: textTheme.bodySmall?.copyWith(
                                color: RentEasyTheme.muted,
                              ),
                            ),
                            TextSpan(
                              text: _money(_balance),
                              style: RentEasyTypography.heroAmount.copyWith(
                                color: _balance > 0
                                    ? RentEasyTheme.error
                                    : RentEasyTheme.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
