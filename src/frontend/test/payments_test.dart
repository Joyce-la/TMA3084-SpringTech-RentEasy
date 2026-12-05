import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:src/main.dart';
import 'package:src/screens/home_screen.dart';
import 'package:src/screens/payments/add_payment_screen.dart';
import 'package:src/screens/payments/deposit_screen.dart';
import 'package:src/screens/payments/invoice_detail_screen.dart';
import 'package:src/screens/payments/invoice_pdf_preview_screen.dart';
import 'package:src/screens/payments/invoice_screen.dart';
import 'package:src/screens/payments/refund_deposit_screen.dart';
import 'package:src/theme/rent_easy_typography.dart';
import 'package:src/widgets/deposit_card.dart';
import 'package:src/widgets/invoice_card.dart';
import 'package:src/widgets/invoice_status_tag.dart';
import 'package:src/widgets/status_filter_chip.dart';
import 'package:src/models/deposit.dart';
import 'package:src/models/invoice.dart';
import 'package:src/providers/deposit_provider.dart';
import 'package:src/providers/invoice_provider.dart';

void main() {
  testWidgets('StatusFilterChip responds to selection', (tester) async {
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => StatusFilterChip(
              label: 'Unpaid',
              count: 2,
              selected: selected,
              onSelected: () => setState(() => selected = !selected),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(ChoiceChip));
    await tester.pumpAndSettle();

    expect(tester.widget<ChoiceChip>(find.byType(ChoiceChip)).selected, isTrue);
  });

  testWidgets('RentEasy theme applies shared font styles', (tester) async {
    await tester.pumpWidget(const RentEasyApp());
    final theme = Theme.of(tester.element(find.byType(HomeScreen)));

    expect(
      theme.textTheme.headlineLarge?.fontFamily,
      RentEasyTypography.headingFontFamily,
    );
    expect(
      theme.textTheme.bodyMedium?.fontFamily,
      RentEasyTypography.bodyFontFamily,
    );
    expect(
      RentEasyTypography.code.fontFamily,
      RentEasyTypography.codeFontFamily,
    );
    expect(
      RentEasyTypography.tabularNumbers.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  test('InvoiceProvider exposes an unmodifiable invoice list', () {
    final provider = InvoiceProvider(initialInvoices: [_invoice()]);
    addTearDown(provider.dispose);

    expect(
      () => provider.invoices.add(_invoice(invoiceNumber: 'ANOTHER')),
      throwsUnsupportedError,
    );
  });

  testWidgets('InvoiceCard renders its status and calculated balance', (
    tester,
  ) async {
    final invoice = _invoice(
      status: InvoicePaymentStatus.partiallyPaid,
      paidAmount: 125,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvoiceCard(
            invoiceNumber: invoice.invoiceNumber,
            customerName: invoice.customerName,
            plateNumber: invoice.plateNumber,
            date: invoice.date,
            paidAmount: invoice.paidAmount,
            totalAmount: invoice.totalAmount,
            status: invoice.status,
          ),
        ),
      ),
    );

    expect(find.byType(InvoiceStatusTag), findsOneWidget);
    expect(find.text('Partially paid'), findsOneWidget);
    expect(find.text('Balance RM 375.00'), findsOneWidget);
  });

  testWidgets('DepositCard invokes its primary action when available', (
    tester,
  ) async {
    var actionTapped = false;
    final deposit = _deposit(status: DepositStatus.eligibleToRefund);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DepositCard(
            invoiceNumber: deposit.invoiceNumber,
            customerName: deposit.customerName,
            plateNumber: deposit.plateNumber,
            status: deposit.status,
            collectedAmount: deposit.collectedAmount,
            statusDetail: deposit.statusDetail,
            onPrimaryAction: () => actionTapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Refund'));
    expect(actionTapped, isTrue);
  });

  testWidgets('Invoice screen searches and filters invoices', (tester) async {
    await tester.pumpWidget(const RentEasyApp());

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Operational Overview'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    await tester.tap(find.text('Payment'));
    await tester.pumpAndSettle();

    expect(find.byType(InvoiceScreen), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('INV-20261110-001'), findsOneWidget);

    await tester.tap(find.byKey(const Key('invoice-filter-unpaid')));
    await tester.pumpAndSettle();
    expect(find.text('Grace Ling'), findsOneWidget);
    expect(find.text('Kevin Lim'), findsNothing);

    await tester.enterText(find.byKey(const Key('invoice-search')), 'INV-2026');
    await tester.pumpAndSettle();
    expect(find.text('Grace Ling'), findsOneWidget);
  });

  testWidgets('Invoice list filters and searches injected invoices', (
    tester,
  ) async {
    final unpaid = _invoice(
      invoiceNumber: 'TEST-UNPAID',
      plateNumber: 'TEST-PLATE-UNPAID',
    );
    final partial = _invoice(
      invoiceNumber: 'TEST-PARTIAL',
      plateNumber: 'TEST-PLATE-PARTIAL',
      status: InvoicePaymentStatus.partiallyPaid,
      paidAmount: 125,
      payments: [_payment(amount: 125)],
    );
    final paid = _invoice(
      invoiceNumber: 'TEST-PAID',
      plateNumber: 'TEST-PLATE-PAID',
      status: InvoicePaymentStatus.paid,
      paidAmount: 400,
      payments: [_payment(amount: 400)],
    );
    final invoiceProvider = InvoiceProvider(
      initialInvoices: [unpaid, partial, paid],
    );
    final depositProvider = DepositProvider();
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);

    expect(_invoiceCard(unpaid), findsOneWidget);
    expect(_invoiceCard(partial), findsOneWidget);
    expect(_invoiceCard(paid), findsOneWidget);

    await tester.tap(find.byKey(const Key('invoice-filter-partiallyPaid')));
    await tester.pumpAndSettle();
    expect(_invoiceCard(partial), findsOneWidget);
    expect(_invoiceCard(unpaid), findsNothing);
    expect(_invoiceCard(paid), findsNothing);

    await tester.enterText(
      find.byKey(const Key('invoice-search')),
      partial.plateNumber,
    );
    await tester.pumpAndSettle();
    expect(_invoiceCard(partial), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('invoice-search')),
      'no matching test record',
    );
    await tester.pumpAndSettle();
    expect(find.text('No invoices found'), findsOneWidget);
  });

  testWidgets('Invoice opens its detail and PDF preview screens', (
    tester,
  ) async {
    final invoice = _invoice();
    final invoiceProvider = InvoiceProvider(initialInvoices: [invoice]);
    final depositProvider = DepositProvider(
      initialDeposits: [_deposit(invoiceNumber: invoice.invoiceNumber)],
    );
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openInvoice(tester, invoice);

    expect(find.byType(InvoiceDetailScreen), findsOneWidget);
    expect(find.byType(InvoiceStatusTag), findsOneWidget);
    expectClampedScrollWithoutOverscroll(tester);

    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();
    expect(find.byType(InvoicePdfPreviewScreen), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Invoice PDF')).style?.fontFamily,
      RentEasyTypography.headingFontFamily,
    );
    expect(
      tester
          .widget<Text>(find.text('${invoice.invoiceNumber}.pdf'))
          .style
          ?.fontFamily,
      RentEasyTypography.codeFontFamily,
    );
    expect(
      tester.widget<Text>(find.text(invoice.date)).style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('Invoice screens render at a narrow phone width', (tester) async {
    tester.view.physicalSize = const Size(344, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final invoice = _invoice();
    final invoiceProvider = InvoiceProvider(initialInvoices: [invoice]);
    final depositProvider = DepositProvider();
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    expect(tester.takeException(), isNull);

    await _openInvoice(tester, invoice);
    expect(find.byType(InvoiceDetailScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Recording payment updates invoice balance and status', (
    tester,
  ) async {
    final invoice = _invoice(deposit: 0);
    final invoiceProvider = InvoiceProvider(initialInvoices: [invoice]);
    final depositProvider = DepositProvider();
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openInvoice(tester, invoice);
    await _openAddPayment(tester);

    expect(find.byType(AddPaymentScreen), findsOneWidget);
    expectClampedScrollWithoutOverscroll(tester);
    expect(
      tester.widget<Text>(find.text('Record payment')).style?.fontFamily,
      RentEasyTypography.headingFontFamily,
    );
    expect(
      tester.widget<Text>(find.text(invoice.invoiceNumber)).style?.fontFamily,
      RentEasyTypography.codeFontFamily,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('payment-total')))
          .style
          ?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );

    await tester.enterText(find.byKey(const Key('payment-total')), '100');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('payment-rental')), '100');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pumpAndSettle();

    final updatedInvoice = invoiceProvider.invoices.single;
    expect(updatedInvoice.paidAmount, 100);
    expect(updatedInvoice.status, InvoicePaymentStatus.partiallyPaid);
    expect(updatedInvoice.payments, hasLength(1));
    expect(updatedInvoice.payments.single.amount, 100);
    expect(find.byType(InvoiceDetailScreen), findsOneWidget);
  });

  testWidgets('Payment exceeding the balance cannot be saved', (tester) async {
    final invoice = _invoice(rental: 100, deposit: 0);
    final invoiceProvider = InvoiceProvider(initialInvoices: [invoice]);
    final depositProvider = DepositProvider();
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openInvoice(tester, invoice);
    await _openAddPayment(tester);

    await tester.enterText(find.byKey(const Key('payment-total')), '101');
    await tester.pumpAndSettle();

    expect(find.text('Amount exceeds the balance'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(find.byKey(const Key('save-payment')))
          .onPressed,
      isNull,
    );
    expect(invoiceProvider.invoices.single.paidAmount, 0);
  });

  testWidgets('Deposit allocation updates invoice and deposit state', (
    tester,
  ) async {
    final invoice = _invoice(rental: 250, deposit: 100);
    final deposit = _deposit(
      invoiceNumber: invoice.invoiceNumber,
      status: DepositStatus.pending,
      collectedAmount: 0,
    );
    final invoiceProvider = InvoiceProvider(initialInvoices: [invoice]);
    final depositProvider = DepositProvider(initialDeposits: [deposit]);
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openInvoice(tester, invoice);
    await _openAddPayment(tester);

    await tester.enterText(find.byKey(const Key('payment-total')), '100');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('payment-rental')), '0');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('payment-deposit')), '100');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pumpAndSettle();

    expect(invoiceProvider.invoices.single.paidAmount, 100);
    expect(
      invoiceProvider.invoices.single.status,
      InvoicePaymentStatus.partiallyPaid,
    );
    expect(depositProvider.deposits.single.collectedAmount, 100);
    expect(depositProvider.deposits.single.status, DepositStatus.holding);
  });

  testWidgets('Deposit allocation is read-only when no balance is due', (
    tester,
  ) async {
    final invoice = _invoice(deposit: 0);
    final invoiceProvider = InvoiceProvider(initialInvoices: [invoice]);
    final depositProvider = DepositProvider();
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openInvoice(tester, invoice);
    await _openAddPayment(tester);

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('payment-deposit')))
          .readOnly,
      isTrue,
    );
  });

  testWidgets('Deposit tab filters injected deposits and switches sections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final eligible = _deposit(
      invoiceNumber: 'TEST-ELIGIBLE',
      status: DepositStatus.eligibleToRefund,
    );
    final checking = _deposit(
      invoiceNumber: 'TEST-CHECKING',
      status: DepositStatus.checking,
    );
    final holding = _deposit(
      invoiceNumber: 'TEST-HOLDING',
      status: DepositStatus.holding,
    );
    final invoiceProvider = InvoiceProvider(initialInvoices: [_invoice()]);
    final depositProvider = DepositProvider(
      initialDeposits: [eligible, checking, holding],
    );
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openDeposits(tester);

    expect(find.byType(DepositScreen), findsOneWidget);
    expect(_depositCard(eligible), findsOneWidget);
    expect(_depositCard(checking), findsOneWidget);
    expect(_depositCard(holding), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deposit-filter-checking')));
    await tester.pumpAndSettle();
    expect(_depositCard(checking), findsOneWidget);
    expect(_depositCard(eligible), findsNothing);
    expect(_depositCard(holding), findsNothing);

    await tester.tap(find.text('Invoice'));
    await tester.pumpAndSettle();
    expect(find.byType(InvoiceScreen), findsOneWidget);
  });

  testWidgets('Full refund updates the selected deposit', (tester) async {
    final deposit = _deposit(status: DepositStatus.eligibleToRefund);
    final invoiceProvider = InvoiceProvider();
    final depositProvider = DepositProvider(initialDeposits: [deposit]);
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openDeposits(tester);
    await tester.ensureVisible(find.text('Refund'));
    await tester.tap(find.text('Refund'));
    await tester.pumpAndSettle();

    expect(find.byType(RefundDepositScreen), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(deposit.invoiceNumber)).style?.fontFamily,
      RentEasyTypography.codeFontFamily,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('refund-amount')))
          .style
          ?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    await tester.tap(find.byKey(const Key('confirm-refund')));
    await tester.pumpAndSettle();

    expect(depositProvider.deposits.single.status, DepositStatus.refunded);
    expect(
      depositProvider.deposits.single.refundedAmount,
      deposit.collectedAmount,
    );
  });

  testWidgets('Checking deposit needs a partial refund and description', (
    tester,
  ) async {
    final deposit = _deposit(status: DepositStatus.checking);
    final invoiceProvider = InvoiceProvider();
    final depositProvider = DepositProvider(initialDeposits: [deposit]);
    addTearDown(invoiceProvider.dispose);
    addTearDown(depositProvider.dispose);

    await _pumpPaymentApp(
      tester,
      invoiceProvider: invoiceProvider,
      depositProvider: depositProvider,
    );
    await _openPayments(tester);
    await _openDeposits(tester);
    await tester.ensureVisible(find.text('Record Incident'));
    await tester.tap(find.text('Record Incident'));
    await tester.pumpAndSettle();

    final confirmButton = find.byKey(const Key('confirm-refund'));
    expect(tester.widget<ElevatedButton>(confirmButton).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('refund-amount')), '70');
    await tester.enterText(
      find.byKey(const Key('refund-description')),
      'Test incident',
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(confirmButton).onPressed, isNotNull);

    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(
      depositProvider.deposits.single.status,
      DepositStatus.partiallyRefunded,
    );
    expect(depositProvider.deposits.single.refundedAmount, 70);
    expect(
      depositProvider.deposits.single.statusDetail,
      contains('Test incident'),
    );
  });

  testWidgets('Refunded deposits do not offer another card action', (
    tester,
  ) async {
    for (final status in [
      DepositStatus.partiallyRefunded,
      DepositStatus.refunded,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DepositCard(
              invoiceNumber: 'TEST-TERMINAL',
              customerName: 'Test renter',
              plateNumber: 'TEST-PLATE',
              status: status,
              collectedAmount: 100,
              statusDetail: 'Test status',
              onPrimaryAction: () {},
            ),
          ),
        ),
      );

      expect(find.text('Refund'), findsNothing);
      expect(find.text('Record Incident'), findsNothing);
    }
  });
}

InvoiceData _invoice({
  String invoiceNumber = 'TEST-INVOICE',
  String plateNumber = 'TEST-PLATE',
  InvoicePaymentStatus status = InvoicePaymentStatus.unpaid,
  double rental = 400,
  double deposit = 100,
  double paidAmount = 0,
  List<InvoicePaymentData> payments = const [],
}) {
  return InvoiceData(
    invoiceNumber: invoiceNumber,
    customerName: 'Test renter',
    carType: 'Test vehicle',
    plateNumber: plateNumber,
    date: '1 Jan 2027',
    pickupDate: '1 Jan 2027',
    returnDate: '2 Jan 2027',
    rental: rental,
    delivery: 0,
    outstation: 0,
    deposit: deposit,
    addOns: 0,
    discount: 0,
    paidAmount: paidAmount,
    status: status,
    payments: payments,
  );
}

InvoicePaymentData _payment({required double amount}) {
  return InvoicePaymentData(
    date: '1 Jan 2027',
    method: 'Cash',
    description: 'Rental charges',
    amount: amount,
  );
}

DepositData _deposit({
  String invoiceNumber = 'TEST-INVOICE',
  DepositStatus status = DepositStatus.eligibleToRefund,
  double collectedAmount = 100,
}) {
  return DepositData(
    invoiceNumber: invoiceNumber,
    customerName: 'Test renter',
    plateNumber: 'TEST-PLATE',
    carType: 'Test vehicle',
    status: status,
    collectedAmount: collectedAmount,
    statusDetail: 'Test status detail',
  );
}

Finder _invoiceCard(InvoiceData invoice) {
  return find.byKey(ValueKey<String>(invoice.invoiceNumber));
}

Finder _depositCard(DepositData deposit) {
  return find.byKey(ValueKey<String>(deposit.invoiceNumber));
}

Future<void> _pumpPaymentApp(
  WidgetTester tester, {
  required InvoiceProvider invoiceProvider,
  required DepositProvider depositProvider,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<InvoiceProvider>.value(value: invoiceProvider),
        ChangeNotifierProvider<DepositProvider>.value(value: depositProvider),
      ],
      child: MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF071957)),
          fontFamily: RentEasyTypography.bodyFontFamily,
          textTheme: RentEasyTypography.textTheme,
          useMaterial3: true,
        ),
        home: const BottomNav(),
      ),
    ),
  );
}

Future<void> _openPayments(WidgetTester tester) async {
  await tester.tap(find.text('Payment'));
  await tester.pumpAndSettle();
}

Future<void> _openDeposits(WidgetTester tester) async {
  await tester.tap(find.text('Deposits'));
  await tester.pumpAndSettle();
}

Future<void> _openInvoice(WidgetTester tester, InvoiceData invoice) async {
  final invoiceCard = _invoiceCard(invoice);
  await tester.ensureVisible(invoiceCard);
  await tester.tap(invoiceCard);
  await tester.pumpAndSettle();
}

Future<void> _openAddPayment(WidgetTester tester) async {
  final addPaymentButton = find.text('Add payment');
  await tester.ensureVisible(addPaymentButton);
  await tester.tap(addPaymentButton);
  await tester.pumpAndSettle();
}

void expectClampedScrollWithoutOverscroll(WidgetTester tester) {
  final scrollViewFinder = find.byType(SingleChildScrollView).last;
  final scrollView = tester.widget<SingleChildScrollView>(scrollViewFinder);
  expect(scrollView.physics, isA<ClampingScrollPhysics>());

  final context = tester.element(scrollViewFinder);
  expect(
    ScrollConfiguration.of(context).buildOverscrollIndicator(
      context,
      const SizedBox(),
      ScrollableDetails(direction: AxisDirection.down),
    ),
    isA<SizedBox>(),
  );
}
