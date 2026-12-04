import 'package:material_ui/material_ui.dart';

import '../models/invoice.dart';
import '../theme/rent_easy_theme.dart';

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
      RentEasyTheme.onErrorContainer,
      RentEasyTheme.errorContainer,
    ),
    InvoicePaymentStatus.partiallyPaid => (
      compact ? 'Partial' : 'Partially paid',
      RentEasyTheme.onInfoContainer,
      RentEasyTheme.infoContainer,
    ),
    InvoicePaymentStatus.paid => (
      'Paid',
      RentEasyTheme.onSuccessContainer,
      RentEasyTheme.successContainer,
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
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontSize: compact ? 10 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
