import 'package:material_ui/material_ui.dart';

import '../models/deposit.dart';

class DepositStatusTag extends StatelessWidget {
  const DepositStatusTag({super.key, required this.status});

  final DepositStatus status;

  (Color, Color) get _colors => switch (status) {
    DepositStatus.eligibleToRefund => (
      const Color(0xFFDCFCE7),
      const Color(0xFF166534),
    ),
    DepositStatus.checking => (
      const Color(0xFFFEF3C7),
      const Color(0xFF92400E),
    ),
    DepositStatus.pending || DepositStatus.holding || DepositStatus.refunded =>
      (const Color(0xFFECEEF2), const Color(0xFF374151)),
    DepositStatus.partiallyRefunded => (
      const Color(0xFFDBEAFE),
      const Color(0xFF1E40AF),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (backgroundColor, foregroundColor) = _colors;

    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foregroundColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}
