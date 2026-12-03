import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';

class InvoiceStatusTag extends StatelessWidget {
  const InvoiceStatusTag({
    super.key,
    required this.status,
    this.compact = false,
  });

  final InvoicePaymentStatus status;
  final bool compact;

  (String, Color, Color) get _appearance => switch (status) {
    InvoicePaymentStatus.unpaid => (
      'Unpaid',
      const Color(0xFF991B1B),
      const Color(0xFFFEE2E2),
    ),
    InvoicePaymentStatus.partiallyPaid => (
      compact ? 'Partial' : 'Partially paid',
      const Color(0xFF1E40AF),
      const Color(0xFFDBEAFE),
    ),
    InvoicePaymentStatus.paid => (
      'Paid',
      const Color(0xFF166534),
      const Color(0xFFDCFCE7),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (label, foregroundColor, backgroundColor) = _appearance;

    return Container(
      constraints: BoxConstraints(minHeight: compact ? 22 : 30),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foregroundColor,
          fontSize: compact ? 10 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
