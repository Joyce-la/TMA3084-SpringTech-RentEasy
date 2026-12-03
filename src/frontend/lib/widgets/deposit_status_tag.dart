import 'package:material_ui/material_ui.dart';

import '../models/deposit.dart';
import '../theme/rent_easy_theme.dart';

class DepositStatusTag extends StatelessWidget {
  const DepositStatusTag({super.key, required this.status});

  final DepositStatus status;

  (Color, Color) get _colors => switch (status) {
    DepositStatus.eligibleToRefund => (
      RentEasyTheme.successContainer,
      RentEasyTheme.onSuccessContainer,
    ),
    DepositStatus.checking => (
      RentEasyTheme.warningContainer,
      RentEasyTheme.onWarningContainer,
    ),
    DepositStatus.pending || DepositStatus.holding || DepositStatus.refunded =>
      (RentEasyTheme.neutralContainer, RentEasyTheme.neutralInk),
    DepositStatus.partiallyRefunded => (
      RentEasyTheme.infoContainer,
      RentEasyTheme.onInfoContainer,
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
