import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/report_data.dart';
import '../../providers/report_provider.dart';
import '../../theme/rent_easy_theme.dart';

/// Displays the business details for a payment opened from a report row.
/// The source payment is resolved internally by its primary key and that key
/// is never rendered.
class PaymentDetailScreen extends StatelessWidget {
  const PaymentDetailScreen({super.key, required this.record});

  final ReportRecordDetail record;

  static const _navy = RentEasyTheme.primary;
  static const _surface = RentEasyTheme.surface;

  @override
  Widget build(BuildContext context) {
    final payment = context.read<ReportProvider>().findUnderlyingRecord(record);
    final receiptNumber =
        payment?['receiptNumber']?.toString() ??
        _fieldValue('Receipt number', fallback: record.reference);
    final customer = _fieldValue('Customer', fallback: 'Customer unavailable');

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      appBar: AppBar(
        backgroundColor: RentEasyTheme.canvas,
        surfaceTintColor: RentEasyTheme.canvas,
        title: const Text(
          'Payment Details',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: payment == null
          ? const Center(child: Text('The payment record could not be found.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Text(
                  customer,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.vehiclePlate} - ${record.vehicleModel} - '
                  '${record.vehicleCategory}',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: RentEasyTheme.muted),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: RentEasyTheme.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Receipt number',
                        style: TextStyle(
                          color: RentEasyTheme.muted,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      SelectableText(
                        receiptNumber,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Transaction information',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                for (final label in const [
                  'Payment date',
                  'Payment method',
                  'Payment type',
                  'Payment amount',
                  'Refundable deposit excluded from revenue',
                  'Revenue included in this report',
                ])
                  if (_field(label) case final field?)
                    _InformationRow(label: label, value: field.value),
              ],
            ),
    );
  }

  ReportRecordField? _field(String label) =>
      record.fields.where((field) => field.label == label).firstOrNull;

  String _fieldValue(String label, {String fallback = ''}) =>
      _field(label)?.value ?? fallback;
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: RentEasyTheme.muted),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
