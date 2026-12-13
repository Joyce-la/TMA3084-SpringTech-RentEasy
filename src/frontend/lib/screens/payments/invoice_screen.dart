import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/invoice_provider.dart';
import '../../theme/rent_easy_theme.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/invoice_card.dart';
import '../../widgets/status_filter_chip.dart';
import 'deposit_screen.dart';
import 'invoice_detail_screen.dart';
import 'payments_screen_components.dart';

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key, this.onDepositsSelected});

  final VoidCallback? onDepositsSelected;

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  @override
  Widget build(BuildContext context) {
    final invoiceProvider = context.watch<InvoiceProvider>();
    final visibleInvoices = invoiceProvider.visibleInvoices;

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: AppTopBar(
                title: 'Payments',
                titleSuffix: '${invoiceProvider.invoices.length} Invoices',
                onAssistantTap: () => _showMessage('AI assistant'),
                onProfileTap: () => _showMessage('Profile'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: buildPaymentsSectionTabs(
                depositsSelected: false,
                onInvoiceTap: () {},
                onDepositsTap: widget.onDepositsSelected ?? _openDepositScreen,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                height: 48,
                child: TextField(
                  key: const Key('invoice-search'),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 13, color: RentEasyTheme.ink),
                  decoration: InputDecoration(
                    hintText: 'Search customer, plate or invoice no.',
                    hintStyle: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontSize: 13, color: RentEasyTheme.muted),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: RentEasyTheme.muted,
                    ),
                    filled: true,
                    fillColor: RentEasyTheme.surface,
                    contentPadding: EdgeInsets.zero,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(
                        color: RentEasyTheme.outline,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(
                        color: RentEasyTheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: invoiceProvider.setSearchQuery,
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  StatusFilterChip(
                    key: const Key('invoice-filter-all'),
                    label: 'All',
                    count: invoiceProvider.countFor(null),
                    selected: invoiceProvider.selectedStatus == null,
                    onSelected: () => invoiceProvider.setSelectedStatus(null),
                  ),
                  StatusFilterChip(
                    key: const Key('invoice-filter-unpaid'),
                    label: 'Unpaid',
                    count: invoiceProvider.countFor(
                      InvoicePaymentStatus.unpaid,
                    ),
                    selected:
                        invoiceProvider.selectedStatus ==
                        InvoicePaymentStatus.unpaid,
                    onSelected: () => invoiceProvider.setSelectedStatus(
                      InvoicePaymentStatus.unpaid,
                    ),
                  ),
                  StatusFilterChip(
                    key: const Key('invoice-filter-partiallyPaid'),
                    label: 'Partial',
                    count: invoiceProvider.countFor(
                      InvoicePaymentStatus.partiallyPaid,
                    ),
                    selected:
                        invoiceProvider.selectedStatus ==
                        InvoicePaymentStatus.partiallyPaid,
                    onSelected: () => invoiceProvider.setSelectedStatus(
                      InvoicePaymentStatus.partiallyPaid,
                    ),
                  ),
                  StatusFilterChip(
                    key: const Key('invoice-filter-paid'),
                    label: 'Paid',
                    count: invoiceProvider.countFor(InvoicePaymentStatus.paid),
                    selected:
                        invoiceProvider.selectedStatus ==
                        InvoicePaymentStatus.paid,
                    onSelected: () => invoiceProvider.setSelectedStatus(
                      InvoicePaymentStatus.paid,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (invoiceProvider.errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Unable to load invoices: ${invoiceProvider.errorMessage}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: RentEasyTheme.error,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: invoiceProvider.refresh,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: invoiceProvider.isLoading && invoiceProvider.invoices.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : visibleInvoices.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_outlined,
                              size: 36,
                              color: RentEasyTheme.muted,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No invoices found',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: RentEasyTheme.ink),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Try a different search or filter.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: RentEasyTheme.muted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      itemCount: visibleInvoices.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final invoice = visibleInvoices[index];

                        return InvoiceCard(
                          key: ValueKey(invoice.invoiceNumber),
                          invoiceNumber: invoice.invoiceNumber,
                          customerName: invoice.customerName,
                          plateNumber: invoice.plateNumber,
                          vehicleDescription: invoice.carType,
                          date: invoice.date,
                          paidAmount: invoice.paidAmount,
                          totalAmount: invoice.totalAmount,
                          status: invoice.status,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  InvoiceDetailScreen(invoice: invoice),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showMessage('Create invoice'),
        backgroundColor: RentEasyTheme.primary,
        foregroundColor: RentEasyTheme.onPrimary,
        tooltip: 'Create invoice',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$message is not available yet.')));
  }

  void _openDepositScreen() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const DepositScreen()),
    );
  }
}
