import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';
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
    this.onTap,
  });

  static const Color navyBlue = Color(0xFF071957);

  final String invoiceNumber;
  final String customerName;
  final String plateNumber;
  final String date;
  final double paidAmount;
  final double totalAmount;
  final InvoicePaymentStatus status;
  final VoidCallback? onTap;

  double get paymentProgress => totalAmount <= 0
      ? 0
      : (paidAmount / totalAmount).clamp(0.0, 1.0).toDouble();

  // Left accent strip colour, by payment status
  Color get accentColor => switch (status) {
    InvoicePaymentStatus.unpaid => const Color(0xFFC62828),
    InvoicePaymentStatus.partiallyPaid => const Color(0xFFE08A1E),
    InvoicePaymentStatus.paid => const Color(0xFF2E7D32),
  };

  @override
  Widget build(BuildContext context) {
    final balance = (totalAmount - paidAmount).clamp(0.0, totalAmount);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E5EF)),
      ),
      child: InkWell(
        onTap: onTap,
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invoiceNumber,
                              style: const TextStyle(
                                color: Colors.blue,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            date,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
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
                          InvoiceStatusTag(status: status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: paymentProgress,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFEDEDF2),
                          color: navyBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'RM ${paidAmount.toStringAsFixed(2)} of RM ${totalAmount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                          Text(
                            'Balance RM ${balance.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
