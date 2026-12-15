import 'package:material_ui/material_ui.dart';

/// The bottom summary showing Rental Period, Deposit Required, and
/// Total Rental Fee.
class RentalSummaryChip extends StatelessWidget {
  const RentalSummaryChip({
    super.key,
    required this.rentalDays,
    required this.deposit,
    required this.totalFee,
  });

  final int rentalDays;
  final double deposit;
  final double totalFee;

  static String _amount(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(fontSize: 12, color: Colors.black87);
    const valueStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFE4E4E9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: 'Rental Period: ',
                    style: labelStyle,
                    children: [
                      TextSpan(
                        text: '$rentalDays ${rentalDays == 1 ? 'Day' : 'Days'}',
                        style: valueStyle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    text: 'Deposit Required: ',
                    style: labelStyle,
                    children: [
                      TextSpan(
                        text: 'RM${_amount(deposit)}',
                        style: valueStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Total Rental Fee',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                'RM${totalFee.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
