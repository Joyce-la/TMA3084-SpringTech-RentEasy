import 'package:material_ui/material_ui.dart';
import 'package:src/models/rental.dart';
import 'package:src/theme/rent_easy_theme.dart';
import 'package:src/theme/rent_easy_typography.dart';

class RentalCard extends StatelessWidget {
  const RentalCard({
    super.key,
    required this.rental,
    required this.formattedDates,
    required this.formattedTotal,
    required this.onTap,
    required this.onInvoiceTap,
  });

  final RentalData rental;
  final String formattedDates;
  final String formattedTotal;
  final VoidCallback onTap;
  final VoidCallback onInvoiceTap;

  String get _rentalStatusText {
    return switch (rental.status) {
      RentalStatus.active => 'Active',
      RentalStatus.onRental => 'On Rental',
      RentalStatus.returned => 'Returned',
      RentalStatus.overdue => 'Overdue',
      RentalStatus.done => 'Done',
    };
  }

  String get _paymentStatusText {
    return switch (rental.paymentStatus) {
      PaymentStatus.unpaid => 'Unpaid',
      PaymentStatus.halfPay => 'Half Paid',
      PaymentStatus.paidFull => 'Paid Full',
    };
  }

  /// Payment chip colours (background, text) from the theme's status palette.
  (Color, Color) get _paymentColors {
    return switch (rental.paymentStatus) {
      PaymentStatus.unpaid => (
        RentEasyTheme.errorContainer,
        RentEasyTheme.onErrorContainer,
      ),
      PaymentStatus.halfPay => (
        RentEasyTheme.warningContainer,
        RentEasyTheme.onWarningContainer,
      ),
      PaymentStatus.paidFull => (
        RentEasyTheme.successContainer,
        RentEasyTheme.onSuccessContainer,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (paymentBackground, paymentForeground) = _paymentColors;
    final captionStyle = text.labelSmall?.copyWith(color: RentEasyTheme.muted);
    final valueStyle = text.labelMedium?.copyWith(
      color: RentEasyTheme.ink,
      fontWeight: FontWeight.w600,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: RentEasyTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: RentEasyTheme.outline),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: RentEasyTheme.neutralContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.directions_car_outlined,
                    color: RentEasyTheme.muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rental.rentalId,
                        style: text.labelSmall?.copyWith(
                          color: RentEasyTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        rental.customerName,
                        style: text.titleSmall?.copyWith(
                          color: RentEasyTheme.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StatusChip(
                      label: _rentalStatusText,
                      background: RentEasyTheme.neutralContainer,
                      foreground: RentEasyTheme.neutralInk,
                    ),
                    const SizedBox(height: 4),
                    _StatusChip(
                      label: _paymentStatusText,
                      background: paymentBackground,
                      foreground: paymentForeground,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Vehicle', style: captionStyle),
                      Text(
                        '${rental.vehicleName} (${rental.plateNumber})',
                        style: valueStyle,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Duration', style: captionStyle),
                      Text(formattedDates, style: valueStyle),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Total Rental: ',
                  style: text.labelMedium?.copyWith(color: RentEasyTheme.muted),
                ),
                Text(
                  formattedTotal,
                  style: text.labelLarge
                      ?.merge(RentEasyTypography.tabularNumbers)
                      .copyWith(color: RentEasyTheme.onSuccessContainer),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onInvoiceTap,
                  child: Text(
                    'View Invoice',
                    style: text.labelSmall?.copyWith(
                      color: RentEasyTheme.primary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: RentEasyTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground),
      ),
    );
  }
}
