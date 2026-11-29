import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';

class InvoiceStatusTag extends StatelessWidget {
  const InvoiceStatusTag({super.key, required this.status});

  final InvoicePaymentStatus status;

  (String, Color, Color) get _appearance => switch (status) {
    InvoicePaymentStatus.unpaid => (
      'Unpaid',
      const Color(0xFFC62828),
      const Color(0xFFFDECEA),
    ),
    InvoicePaymentStatus.partiallyPaid => (
      'Partially paid',
      const Color(0xFFB26A00),
      const Color(0xFFFFF3E0),
    ),
    InvoicePaymentStatus.paid => (
      'Paid',
      const Color(0xFF2E7D32),
      const Color(0xFFE8F5E9),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (label, foregroundColor, backgroundColor) = _appearance;

    return Container(
      constraints: const BoxConstraints(minHeight: 34),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foregroundColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
