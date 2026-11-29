import 'package:material_ui/material_ui.dart';

import '../models/deposit.dart';

class DepositStatusTag extends StatelessWidget {
  const DepositStatusTag({super.key, required this.status});

  final DepositStatus status;

  Color get _statusColor => switch (status) {
    DepositStatus.eligibleToRefund => const Color(0xFF48A85A),
    DepositStatus.checking => const Color(0xFFFFBE69),
    DepositStatus.pending => const Color(0xFFC9C9CD),
    DepositStatus.holding => const Color(0xFF98989D),
    DepositStatus.partiallyRefunded => const Color(0xFFC9C9CD),
    DepositStatus.refunded => const Color(0xFFC9C9CD),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _statusColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
