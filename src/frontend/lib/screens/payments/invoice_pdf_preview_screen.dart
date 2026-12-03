import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../mock_data/invoices.dart';
import '../../models/deposit.dart';
import '../../providers/deposit_provider.dart';
import '../../theme/rent_easy_typography.dart';
import '../../widgets/receipt_divider.dart';

class InvoicePdfPreviewScreen extends StatelessWidget {
  const InvoicePdfPreviewScreen({super.key, required this.invoice});

  final InvoiceData invoice;

  static const _primary = Color(0xFF004AC6);
  static const _outline = Color(0xFFE2E5EB);

  @override
  Widget build(BuildContext context) {
    final deposit = context
        .watch<DepositProvider>()
        .deposits
        .where((item) => item.invoiceNumber == invoice.invoiceNumber)
        .firstOrNull;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 24, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Invoice PDF',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  Row(
                    children: [
                      _headerAction(
                        icon: Icons.smart_toy_outlined,
                        tooltip: 'AI assistant',
                        onTap: () => _showMessage(context, 'AI assistant'),
                      ),
                      const SizedBox(width: 8),
                      _headerAction(
                        icon: Icons.person,
                        tooltip: 'Profile',
                        onTap: () => _showMessage(context, 'Profile'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${invoice.invoiceNumber}.pdf',
                      style: RentEasyTypography.code.copyWith(
                        color: const Color(0xFF666C7A),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    'PDF',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: const Color(0xFF666C7A)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: _InvoiceDocument(
                        invoice: invoice,
                        depositSummary: deposit == null
                            ? 'Deposit status unavailable.'
                            : '${deposit.status.label} · ${deposit.statusDetail}',
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showMessage(context, 'Print'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primary,
                        side: const BorderSide(color: _primary),
                        minimumSize: const Size.fromHeight(48),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                        ),
                      ),
                      child: Text(
                        'Print',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _showMessage(context, 'Share'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                        ),
                      ),
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: Text(
                        'Share',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFECEEF2),
        foregroundColor: const Color(0xFF374151),
      ),
      icon: Icon(icon, size: 20),
    );
  }

  void _showMessage(BuildContext context, String action) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$action is not available yet.')));
  }
}

class _InvoiceDocument extends StatelessWidget {
  const _InvoiceDocument({required this.invoice, required this.depositSummary});

  final InvoiceData invoice;
  final String depositSummary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: InvoicePdfPreviewScreen._outline),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Company Name',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: InvoicePdfPreviewScreen._primary),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Car rental',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: const Color(0xFF666C7A)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'INVOICE',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    invoice.invoiceNumber,
                    style: RentEasyTypography.code.copyWith(
                      color: const Color(0xFF111827),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    invoice.date,
                    style: RentEasyTypography.tabularNumbers.copyWith(
                      color: const Color(0xFF666C7A),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: ReceiptDivider(),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _documentField(
                  context,
                  'Billed to',
                  invoice.customerName,
                ),
              ),
              Expanded(
                child: _documentField(context, 'Vehicle', invoice.carType),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 14),
            child: _documentField(
              context,
              'Rental period',
              '${invoice.pickupDate} → ${invoice.returnDate}',
              valueStyle: RentEasyTypography.tabularNumbers,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Description',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF666C7A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Amount (RM)',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF666C7A),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: ReceiptDivider(),
          ),
          _amountRow(context, 'Rental', invoice.rental),
          _amountRow(context, 'Delivery', invoice.delivery),
          _amountRow(context, 'Outstation', invoice.outstation),
          _amountRow(context, 'Deposit (refundable)', invoice.deposit),
          _amountRow(context, 'Add-ons', invoice.addOns),
          _amountRow(context, 'Discount', invoice.discount, negative: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: ReceiptDivider(),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                _money(invoice.totalAmount),
                style: RentEasyTypography.heroAmount.copyWith(
                  color: InvoicePdfPreviewScreen._primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 16, bottom: 8),
            child: ReceiptDivider(),
          ),
          Text(
            depositSummary,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: const Color(0xFF666C7A)),
          ),
        ],
      ),
    );
  }

  Widget _documentField(
    BuildContext context,
    String label,
    String value, {
    TextStyle? valueStyle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: const Color(0xFF666C7A)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style:
              valueStyle ??
              Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w600,
              ),
        ),
        if (label == 'Vehicle') ...[
          const SizedBox(height: 3),
          Text(
            invoice.plateNumber,
            style: RentEasyTypography.code.copyWith(
              color: const Color(0xFF666C7A),
              fontSize: 10,
            ),
          ),
        ],
      ],
    );
  }

  Widget _amountRow(
    BuildContext context,
    String label,
    double amount, {
    bool negative = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Text(
            '${negative ? '− ' : ''}${amount.toStringAsFixed(2)}',
            style: RentEasyTypography.tabularNumbers.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';
}
