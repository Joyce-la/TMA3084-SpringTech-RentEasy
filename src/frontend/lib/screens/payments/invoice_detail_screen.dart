import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../mock_data/invoices.dart';
import '../../models/deposit.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/deposit_provider.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/deposit_status_tag.dart';
import 'add_payment_screen.dart';
import 'invoice_pdf_preview_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  const InvoiceDetailScreen({super.key, required this.invoice});

  final InvoiceData invoice;

  static const _navy = Color(0xFF071957);
  static const _panel = Color(0xFFF1F1F5);

  // Font sizes: change here to adjust the whole screen
  static const double _titleSize = 16; // section headings
  static const double _labelSize = 13; // grey labels

  static const double _valueSize = 13; // values / amounts

  String _statusLabel(InvoiceData invoice) => switch (invoice.status) {
    InvoicePaymentStatus.unpaid => 'Unpaid',
    InvoicePaymentStatus.partiallyPaid => 'Partially paid',
    InvoicePaymentStatus.paid => 'Paid',
  };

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
      backgroundColor: Colors.white,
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
                    child: AppTopBar(
                      title: 'Invoice Details',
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
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invoice.invoiceNumber,
                              style: const TextStyle(
                                color: Colors.blue,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _invoiceStatus(invoice),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 34,
                            child: FilledButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      InvoicePdfPreviewScreen(invoice: invoice),
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _navy,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                minimumSize: const Size(0, 34),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text('PDF'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _sectionTitle('Customer & Vehicle'),
                      const SizedBox(height: 8),
                      _panelCard(
                        child: Column(
                          children: [
                            _labelValue('Full name', invoice.customerName),
                            _labelValue('Car type', invoice.carType),
                            _labelValue('Plate no.', invoice.plateNumber),
                            _labelValue(
                              'Pickup → Return',
                              '${invoice.pickupDate} → ${invoice.returnDate}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _sectionTitle('Invoice Summary'),
                      const SizedBox(height: 8),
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
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _money(invoice.totalAmount),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: _navy,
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
                                color: _navy,
                                backgroundColor: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _amountStat(
                                    'Paid',
                                    invoice.paidAmount,
                                  ),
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
                      ),
                      const SizedBox(height: 20),
                      _sectionTitle('Deposit'),
                      const SizedBox(height: 8),
                      _depositCard(invoice, deposit),
                      const SizedBox(height: 20),
                      _sectionTitle('Payment History'),
                      const SizedBox(height: 8),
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
                                      color: Colors.grey.shade700,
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
                                    if (index > 0) const Divider(height: 16),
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
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AddPaymentScreen(invoice: invoice),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _navy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Add payment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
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

  Widget _invoiceStatus(InvoiceData invoice) {
    final (Color fg, Color bg) = switch (invoice.status) {
      InvoicePaymentStatus.unpaid => (
        const Color(0xFFC62828),
        const Color(0xFFFDECEA),
      ),
      InvoicePaymentStatus.partiallyPaid => (
        const Color(0xFFB26A00),
        const Color(0xFFFFF3E0),
      ),
      InvoicePaymentStatus.paid => (
        const Color(0xFF2E7D32),
        const Color(0xFFE8F5E9),
      ),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 34),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        _statusLabel(invoice),
        style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _depositCard(InvoiceData invoice, DepositData? deposit) {
    final statusDetail = deposit?.statusDetail ?? 'Deposit status unavailable.';

    return _panelCard(
      child: Column(
        children: [
          _labelValue('Amount', _money(invoice.deposit)),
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
                color: Colors.grey.shade700,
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
                  style: const TextStyle(
                    fontSize: _valueSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  payment.description,
                  style: TextStyle(
                    fontSize: _labelSize,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _money(payment.amount),
            style: const TextStyle(
              fontSize: _valueSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _labelValue(String label, String value) {
    return _labelValueWidget(
      label,
      Text(
        value,
        textAlign: TextAlign.right,
        style: const TextStyle(
          fontSize: _valueSize,
          fontWeight: FontWeight.bold,
        ),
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
                      color: Colors.grey.shade700,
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
        color: const Color(0xFFC9C9CD),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'NO DEPOSIT RECORD',
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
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
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ),
          Text(
            amountText,
            style: TextStyle(
              fontSize: _valueSize,
              fontWeight: FontWeight.bold,
              color: isZero ? Colors.grey.shade500 : Colors.black,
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
          style: TextStyle(fontSize: _labelSize, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 2),
        Text(
          _money(amount),
          style: TextStyle(
            fontSize: _valueSize,
            fontWeight: FontWeight.bold,
            color: highlight ? const Color(0xFFC62828) : Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(fontSize: _titleSize, fontWeight: FontWeight.bold),
  );

  Widget _panelCard({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(20),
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
    this.initiallyExpanded = false,
  });

  final Widget header; // 始终显示：Total / 进度条 / Paid / Balance
  final Widget details; // 可折叠：各项明细
  final bool initiallyExpanded;

  @override
  State<_CollapsibleSummaryCard> createState() =>
      _CollapsibleSummaryCardState();
}

class _CollapsibleSummaryCardState extends State<_CollapsibleSummaryCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    const navy = InvoiceDetailScreen._navy;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: InvoiceDetailScreen._panel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          widget.header,
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _expanded ? 'Hide breakdown' : 'View breakdown',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: navy,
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
                ? Column(children: [const Divider(height: 16), widget.details])
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
