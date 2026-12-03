import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';
import '../theme/rent_easy_typography.dart';
import 'invoice_status_tag.dart';
import 'receipt_divider.dart';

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
  final String? vehicleDescription;
  final VoidCallback? onTap;

  double get _balance => (totalAmount - paidAmount).clamp(0.0, totalAmount);

  InlineSpan get _subtitle {
    final plateStyle = RentEasyTypography.code.copyWith(
      fontSize: 13,
      color: const Color(0xFF666C7A),
    );
    final details = switch (status) {
      InvoicePaymentStatus.unpaid => [
        if (vehicleDescription != null)
          TextSpan(text: ' · $vehicleDescription'),
      ],
      InvoicePaymentStatus.partiallyPaid => [
        const TextSpan(text: ' · '),
        TextSpan(
          text: _money(paidAmount),
          style: RentEasyTypography.tabularNumbers,
        ),
        const TextSpan(text: ' paid'),
      ],
      InvoicePaymentStatus.paid => [const TextSpan(text: ' · Paid in full')],
    };

    return TextSpan(
      children: [
        TextSpan(text: plateNumber, style: plateStyle),
        ...details,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: const Color(0xFFFFFFFF),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E5EB)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F3F5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: const Color(0xFF111827)),
                        ),
                        const SizedBox(height: 3),
                        Text.rich(
                          _subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Color(0xFF666C7A),
                                fontSize: 13,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _money(totalAmount),
                        style: RentEasyTypography.tabularNumbers.copyWith(
                          color: Color(0xFF111827),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Bal ${_money(_balance)}',
                        style: RentEasyTypography.tabularNumbers.copyWith(
                          color: _balance > 0
                              ? const Color(0xFFBA1A1A)
                              : const Color(0xFF666C7A),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: ReceiptDivider(),
              ),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            invoiceNumber,
                            overflow: TextOverflow.ellipsis,
                            style: RentEasyTypography.code.copyWith(
                              color: Color(0xFF666C7A),
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InvoiceStatusTag(status: status, compact: true),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    date,
                    style: RentEasyTypography.tabularNumbers.copyWith(
                      color: Color(0xFF666C7A),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';
}
