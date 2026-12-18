import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../mock_data/invoices.dart';
import '../../models/deposit.dart';
import '../../providers/deposit_provider.dart';
import '../../services/invoice_pdf_export_service.dart';
import '../../theme/rent_easy_theme.dart';
import '../../theme/rent_easy_typography.dart';
import '../../widgets/action_button_bar.dart';
import '../../widgets/receipt_divider.dart';
import '../../widgets/app_top_bar.dart';

class InvoicePdfPreviewScreen extends StatelessWidget {
  const InvoicePdfPreviewScreen({super.key, required this.invoice});

  final InvoiceData invoice;
  static const _pdfExportService = InvoicePdfExportService();

  void _showMessage(BuildContext context, String action) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$action is not available yet.')));
  }

  @override
  Widget build(BuildContext context) {
    final deposit = context
        .watch<DepositProvider>()
        .deposits
        .where((item) => item.invoiceNumber == invoice.invoiceNumber)
        .firstOrNull;
    final depositSummary = deposit == null
        ? 'Deposit status unavailable.'
        : '${deposit.status.label} · ${deposit.statusDetail}';
    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: AppTopBar(
                      title: 'Invoice PDF',
                      onAssistantTap: () =>
                          _showMessage(context, 'AI assistant'),
                      onProfileTap: () => _showMessage(context, 'Profile'),
                    ),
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
                        color: RentEasyTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    'PDF',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: RentEasyTheme.muted),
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
                  color: RentEasyTheme.neutralContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: _InvoiceDocument(
                        invoice: invoice,
                        depositSummary: depositSummary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ActionButtonBar(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              secondaryFlex: 1,
              primaryFlex: 1,
              gap: 10,
              secondaryLabel: 'Print',
              primaryLabel: 'Share',
              onSecondaryPressed: () =>
                  _printInvoice(context, invoice, depositSummary),
              onPrimaryPressed: () =>
                  _shareInvoice(context, invoice, depositSummary),
              primaryIcon: const Icon(Icons.ios_share, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareInvoice(
    BuildContext context,
    InvoiceData invoice,
    String depositSummary,
  ) async {
    final fileName = '${invoice.invoiceNumber}.pdf';
    try {
      final bytes = await _pdfExportService.build(
        invoice,
        depositSummary: depositSummary,
      );
      await SharePlus.instance.share(
        ShareParams(
          title: 'Invoice ${invoice.invoiceNumber}',
          files: [
            XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName),
          ],
          fileNameOverrides: [fileName],
          downloadFallbackEnabled: true,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to share invoice PDF: $error')),
      );
    }
  }

  Future<void> _printInvoice(
    BuildContext context,
    InvoiceData invoice,
    String depositSummary,
  ) async {
    final fileName = '${invoice.invoiceNumber}.pdf';
    try {
      final bytes = await _pdfExportService.build(
        invoice,
        depositSummary: depositSummary,
      );
      await Printing.layoutPdf(name: fileName, onLayout: (_) async => bytes);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to print invoice PDF: $error')),
      );
    }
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
        color: RentEasyTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: RentEasyTheme.outline),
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
                          ?.copyWith(color: RentEasyTheme.primary),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Car rental',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: RentEasyTheme.muted),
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
                      color: RentEasyTheme.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    invoice.date,
                    style: RentEasyTypography.tabularNumbers.copyWith(
                      color: RentEasyTheme.muted,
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
                    color: RentEasyTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Amount (RM)',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: RentEasyTheme.muted,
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
                  color: RentEasyTheme.primary,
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
                ?.copyWith(color: RentEasyTheme.muted),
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
              ?.copyWith(color: RentEasyTheme.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style:
              valueStyle ??
              Theme.of(context).textTheme.bodySmall?.copyWith(
                color: RentEasyTheme.ink,
                fontWeight: FontWeight.w600,
              ),
        ),
        if (label == 'Vehicle') ...[
          const SizedBox(height: 3),
          Text(
            invoice.plateNumber,
            style: RentEasyTypography.code.copyWith(
              color: RentEasyTheme.muted,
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
