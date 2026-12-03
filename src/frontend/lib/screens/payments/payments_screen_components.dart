import 'package:material_ui/material_ui.dart';

import '../../theme/rent_easy_theme.dart';

Widget buildPaymentsSectionTabs({
  required bool depositsSelected,
  required VoidCallback onInvoiceTap,
  required VoidCallback onDepositsTap,
}) {
  return Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: RentEasyTheme.neutralContainer,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      children: [
        Expanded(
          child: _PaymentsSectionTab(
            label: 'Invoice',
            selected: !depositsSelected,
            onTap: onInvoiceTap,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _PaymentsSectionTab(
            label: 'Deposits',
            selected: depositsSelected,
            onTap: onDepositsTap,
          ),
        ),
      ],
    ),
  );
}

class _PaymentsSectionTab extends StatelessWidget {
  const _PaymentsSectionTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(999);

    return SizedBox(
      height: 48,
      child: Material(
        color: selected ? RentEasyTheme.surface : Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: selected ? null : onTap,
          borderRadius: borderRadius,
          child: Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? RentEasyTheme.ink : RentEasyTheme.muted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
