import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../mock_data/invoices.dart';
import '../../models/deposit.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/deposit_provider.dart';
import '../../theme/rent_easy_theme.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/deposit_status_tag.dart';
import '../../widgets/invoice_status_tag.dart';
import '../../widgets/receipt_divider.dart';
import '../../theme/rent_easy_typography.dart';
import 'add_payment_screen.dart';
import 'invoice_pdf_preview_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  const InvoiceDetailScreen({super.key, required this.invoice});

  final InvoiceData invoice;

  static const _primary = RentEasyTheme.primary;
  static const _surface = RentEasyTheme.surface;

  static const double _labelSize = 13; // grey labels

  static const double _valueSize = 13; // values / amounts

  @override
  Widget build(BuildContext context) {
    final invoice = context.watch<InvoiceProvider>().invoices.firstWhere(
      (item) => item.invoiceNumber == this.invoice.invoiceNumber,
      orElse: () => this.invoice,
    );
    final deposit = context
        .watch<DepositProvider>()
        .deposits
        .where((item) => item.invoiceNumber == invoice.invoiceNumber)
        .firstOrNull;
    final progress = invoice.totalAmount == 0
        ? 0.0
        : (invoice.paidAmount / invoice.totalAmount).clamp(0.0, 1.0).toDouble();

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
                      title: 'Invoice Detail',
                      onAssistantTap: () =>
                          _showMessage(context, 'AI assistant'),
                      onProfileTap: () => _showMessage(context, 'Profile'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ScrollConfiguration(
                behavior: const MaterialScrollBehavior().copyWith(
                  overscroll: false,
                ),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invoice.invoiceNumber,
                              style: RentEasyTypography.code.copyWith(
                                color: _primary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          InvoiceStatusTag(status: invoice.status),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      InvoicePdfPreviewScreen(invoice: invoice),
                                ),
                              ),
                              child: const Text('PDF'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(context, 'Customer & Vehicle'),
                      const SizedBox(height: 10),
                      _panelCard(
                        child: Column(
                          children: [
                            _labelValue('Full name', invoice.customerName),
                            _labelValue('Car type', invoice.carType),
                            _labelValue(
                              'Plate no.',
                              invoice.plateNumber,
                              valueStyle: RentEasyTypography.code.copyWith(
                                fontSize: _valueSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            _labelValue(
                              'Pickup → Return',
                              '${invoice.pickupDate} → ${invoice.returnDate}',
                              valueStyle: RentEasyTypography.tabularNumbers
                                  .copyWith(
                                    fontSize: _valueSize,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _sectionTitle(context, 'Invoice Summary'),
                      const SizedBox(height: 10),
                      _CollapsibleSummaryCard(
                        header: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: _labelSize,
                                    color: RentEasyTheme.muted,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _money(invoice.totalAmount),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: RentEasyTypography.heroAmount
                                        .copyWith(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                          color: _primary,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                color: _primary,
                                backgroundColor: RentEasyTheme.neutralContainer,
                              ),
                            ),
                          ],
                        ),
                        details: Column(
                          children: [
                            _summaryRow('Rental', invoice.rental),
                            _summaryRow('Delivery', invoice.delivery),
                            _summaryRow('Outstation', invoice.outstation),
                            _summaryRow('Deposit', invoice.deposit),
                            _summaryRow('Add-ons', invoice.addOns),
                            _summaryRow(
                              'Discount',
                              invoice.discount,
                              negative: true,
                            ),
                          ],
                        ),
                        footer: Row(
                          children: [
                            Expanded(
                              child: _amountStat('Paid', invoice.paidAmount),
                            ),
                            Expanded(
                              child: _amountStat(
                                'Balance',
                                invoice.balance,
                                alignEnd: true,
                                highlight: invoice.balance > 0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _sectionTitle(context, 'Deposit'),
                      const SizedBox(height: 10),
                      _depositCard(invoice, deposit),
                      const SizedBox(height: 20),
                      _sectionTitle(context, 'Payment History'),
                      const SizedBox(height: 10),
                      _panelCard(
                        child: invoice.payments.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(
                                    'No payments yet',
                                    style: TextStyle(
                                      fontSize: _labelSize,
                                      color: RentEasyTheme.muted,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (
                                    var index = 0;
                                    index < invoice.payments.length;
                                    index++
                                  ) ...[
                                    if (index > 0)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        child: ReceiptDivider(),
                                      ),
                                    _paymentRow(invoice.payments[index]),
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (invoice.balance > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AddPaymentScreen(invoice: invoice),
                      ),
                    ),
                    child: const Text(
                      'Add payment',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _depositCard(InvoiceData invoice, DepositData? deposit) {
    final statusDetail = deposit?.statusDetail ?? 'Deposit status unavailable.';

    return _panelCard(
      child: Column(
        children: [
          _labelValue(
            'Amount',
            _money(invoice.deposit),
            valueStyle: RentEasyTypography.heroAmount.copyWith(
              fontSize: _valueSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          _labelValueWidget(
            'Status',
            deposit == null
                ? _noDepositTag()
                : DepositStatusTag(status: deposit.status),
          ),
          _labelValueWidget(
            'Note',
            Text(
              statusDetail,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: _labelSize,
                color: RentEasyTheme.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentRow(InvoicePaymentData payment) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${payment.date} · ${payment.method}',
                  style: RentEasyTypography.tabularNumbers.copyWith(
                    fontSize: _valueSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  payment.description,
                  style: TextStyle(
                    fontSize: _labelSize,
                    color: RentEasyTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _money(payment.amount),
            style: RentEasyTypography.tabularNumbers.copyWith(
              fontSize: _valueSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _labelValue(String label, String value, {TextStyle? valueStyle}) {
    return _labelValueWidget(
      label,
      Text(
        value,
        textAlign: TextAlign.right,
        style:
            valueStyle ??
            const TextStyle(fontSize: _valueSize, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _labelValueWidget(String label, Widget value) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: constraints.maxWidth * 0.40,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: _labelSize,
                      color: RentEasyTheme.muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(alignment: Alignment.topRight, child: value),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _noDepositTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: RentEasyTheme.neutralContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'No deposit record',
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: RentEasyTheme.neutralInk,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _summaryRow(String label, double amount, {bool negative = false}) {
    final isZero = amount == 0;
    final amountText = '${negative && !isZero ? '− ' : ''}${_money(amount)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: _labelSize,
                  color: RentEasyTheme.muted,
                ),
              ),
            ),
          ),
          Text(
            amountText,
            style: RentEasyTypography.heroAmount.copyWith(
              fontSize: _valueSize,
              fontWeight: FontWeight.bold,
              color: isZero ? RentEasyTheme.muted : RentEasyTheme.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountStat(
    String label,
    double amount, {
    bool alignEnd = false,
    bool highlight = false,
  }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: _labelSize,
            color: RentEasyTheme.muted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _money(amount),
          style: RentEasyTypography.heroAmount.copyWith(
            fontSize: _valueSize,
            fontWeight: FontWeight.bold,
            color: highlight ? RentEasyTheme.error : _primary,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Text(
    title,
    style: Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontWeight: FontWeight.w700, color: RentEasyTheme.ink),
  );

  Widget _panelCard({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: RentEasyTheme.outline),
    ),
    child: child,
  );

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CollapsibleSummaryCard extends StatefulWidget {
  const _CollapsibleSummaryCard({
    required this.header,
    required this.details,
    required this.footer,
  });

  final Widget header; // Total + progress bar
  final Widget details; // collapsible breakdown
  final Widget footer; // Paid / Balance

  @override
  State<_CollapsibleSummaryCard> createState() =>
      _CollapsibleSummaryCardState();
}

class _CollapsibleSummaryCardState extends State<_CollapsibleSummaryCard> {
  late bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    const primary = InvoiceDetailScreen._primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: InvoiceDetailScreen._surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RentEasyTheme.outline),
      ),
      child: Column(
        children: [
          widget.header,
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _expanded ? 'Hide breakdown' : 'View breakdown',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: ReceiptDivider(),
                      ),
                      widget.details,
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: ReceiptDivider(),
          ),
          widget.footer,
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
