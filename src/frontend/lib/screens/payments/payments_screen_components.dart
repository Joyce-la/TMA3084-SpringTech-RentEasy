import 'package:material_ui/material_ui.dart';

Widget buildPaymentsSectionTabs({
  required bool depositsSelected,
  required VoidCallback onInvoiceTap,
  required VoidCallback onDepositsTap,
  bool invoiceStyle = false,
}) {
  return Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: invoiceStyle ? const Color(0xFFECEEF2) : const Color(0xFFF1F1F5),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        _PaymentsSectionTab(
          label: 'Invoice',
          selected: !depositsSelected,
          invoiceStyle: invoiceStyle,
          onTap: depositsSelected ? onInvoiceTap : null,
        ),
        _PaymentsSectionTab(
          label: 'Deposits',
          selected: depositsSelected,
          invoiceStyle: invoiceStyle,
          onTap: depositsSelected ? null : onDepositsTap,
        ),
      ],
    ),
  );
}

class _PaymentsSectionTab extends StatelessWidget {
  const _PaymentsSectionTab({
    required this.label,
    required this.selected,
    required this.invoiceStyle,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool invoiceStyle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: 48,
        child: Material(
          color: selected
              ? invoiceStyle
                    ? Colors.white
                    : const Color(0xFF071957)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(invoiceStyle ? 999 : 12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(invoiceStyle ? 999 : 12),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? invoiceStyle
                            ? const Color(0xFF111827)
                            : Colors.white
                      : invoiceStyle
                      ? const Color(0xFF495C95)
                      : Colors.black87,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
