import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' as app_ui;
import 'package:provider/provider.dart';
import 'package:src/main.dart';
import 'package:src/mock_data/deposits.dart';
import 'package:src/mock_data/invoices.dart';
import 'package:src/mock_data/vehicles.dart';
import 'package:src/providers/assistant_provider.dart';
import 'package:src/providers/deposit_provider.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/invoice_provider.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/providers/report_provider.dart';
import 'package:src/screens/ai_assistant/ai_assistant_screen.dart';
import 'package:src/screens/payments/deposit_screen.dart';
import 'package:src/screens/payments/invoice_detail_screen.dart';
import 'package:src/screens/fleet/vehicle_details_screen.dart';
import 'package:src/services/assistant_api_client.dart';
import 'package:src/theme/rent_easy_theme.dart';

void main() {
  test('Assistant lists available vehicles', () async {
    final provider = AssistantProvider(replyDelay: Duration.zero);

    await provider.ask('Available vehicles today', mockVehicles);

    expect(provider.messages.length, 3);
    expect(provider.messages.last.fromUser, isFalse);
    expect(
      provider.messages.last.text,
      contains(mockVehicles.first.plateNumber),
    );
    final firstAvailable = mockVehicles.firstWhere(
      (vehicle) => vehicle.status.name == 'available',
    );
    expect(
      provider.messages.last.layout?.cards.first.title,
      firstAvailable.plateNumber,
    );
  });

  test('Assistant shows maintenance history for a plate', () async {
    final provider = AssistantProvider(replyDelay: Duration.zero);

    await provider.ask('QAA 1234 history', mockVehicles);

    expect(provider.messages.last.text, contains('Maintenance history'));
  });

  test('Assistant ignores empty questions and answers unknown ones', () async {
    final provider = AssistantProvider(replyDelay: Duration.zero);

    await provider.ask('   ', mockVehicles);
    expect(provider.messages.length, 1);

    await provider.ask('What is the weather?', mockVehicles);
    expect(provider.messages.last.text, contains('Sorry'));
  });

  test('Assistant keeps the disclaimer outside message history', () async {
    final provider = AssistantProvider(replyDelay: Duration.zero);

    await provider.ask('Available vehicles today', mockVehicles);
    await provider.ask('Overdue rentals', mockVehicles);

    expect(
      provider.messages.where((message) => message.showDisclaimer).length,
      0,
    );
    expect(provider.messages.last.layout, isNotNull);

    provider.newChat();
    await provider.ask('Available vehicles today', mockVehicles);
    expect(
      provider.messages.where((message) => message.showDisclaimer).length,
      0,
    );
  });

  testWidgets('AI icon opens the assistant and a chip gets a reply', (
    tester,
  ) async {
    await tester.pumpWidget(const RentEasyApp());
    await tester.tap(find.text('Fleet'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('AI assistant'));
    await tester.pumpAndSettle();
    expect(find.byType(AiAssistantScreen), findsOneWidget);
    expect(find.textContaining('AI responses may be inaccurate'), findsNothing);

    await tester.tap(find.text('Available vehicles today'));
    await tester.pump();
    expect(find.text('Thinking...'), findsOneWidget);
    expect(
      find.textContaining('AI responses may be inaccurate'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Available vehicles'), findsOneWidget);
    expect(find.text('Available'), findsWidgets);
    final disclaimer = tester.widget<Text>(
      find.text('AI responses may be inaccurate. Verify important details.'),
    );
    expect(disclaimer.textAlign, TextAlign.center);

    await tester.tap(find.text('Overdue rentals'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('AI responses may be inaccurate'),
      findsOneWidget,
    );
  });

  testWidgets('Tapping a vehicle card opens its Fleet details', (tester) async {
    await tester.pumpWidget(const RentEasyApp());
    await tester.tap(find.text('Fleet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('AI assistant'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Available vehicles today'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final available = mockVehicles.firstWhere(
      (vehicle) => vehicle.status.name == 'available',
    );
    await tester.tap(find.text(available.plateNumber));
    await tester.pumpAndSettle();

    expect(find.text('Vehicle Info'), findsOneWidget);
    expect(find.text(available.plateNumber), findsWidgets);
  });

  testWidgets('Payment cards open the matching invoice details', (
    tester,
  ) async {
    final invoice = mockInvoices.first;
    await _pumpAssistantWithCard(
      tester,
      suggestion: 'Outstanding payments',
      entityType: 'payment',
      entityKey: invoice.invoiceNumber,
      cardTitle: invoice.invoiceNumber,
      cardSubtitle: invoice.plateNumber,
    );
    await tester.tap(find.text(invoice.invoiceNumber));
    await tester.pumpAndSettle();

    expect(find.byType(InvoiceDetailScreen), findsOneWidget);
    expect(find.byType(VehicleDetailsScreen), findsNothing);
  });

  testWidgets('Deposit cards open the deposit module focused on that invoice', (
    tester,
  ) async {
    final deposit = mockDeposits.first;
    await _pumpAssistantWithCard(
      tester,
      suggestion: 'Deposit refunds',
      entityType: 'deposit',
      entityKey: deposit.invoiceNumber,
      cardTitle: deposit.invoiceNumber,
      cardSubtitle: deposit.plateNumber,
    );
    await tester.tap(find.text(deposit.invoiceNumber));
    await tester.pumpAndSettle();

    expect(find.byType(DepositScreen), findsOneWidget);
    expect(find.byKey(ValueKey(deposit.invoiceNumber)), findsOneWidget);
    expect(find.byType(VehicleDetailsScreen), findsNothing);
  });

  testWidgets('New chat icon resets the conversation', (tester) async {
    await tester.pumpWidget(const RentEasyApp());
    await tester.tap(find.text('Fleet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('AI assistant'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Overdue rentals'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('past their return time'), findsWidgets);

    await tester.tap(find.byTooltip('New chat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('past their return time'), findsNothing);
  });
}

Future<void> _pumpAssistantWithCard(
  WidgetTester tester, {
  required String suggestion,
  required String entityType,
  required String entityKey,
  required String cardTitle,
  required String cardSubtitle,
}) async {
  final client = AssistantApiClient(
    client: MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'reply': 'Here is the matching record.',
            'layout': {
              'title': 'Matching records',
              'cards': [
                {
                  'title': cardTitle,
                  'subtitle': cardSubtitle,
                  'detail': '',
                  'trailing': 'Unpaid',
                  'tone': 'warning',
                  'is_money': false,
                  'money_amount': 0,
                  'entity_type': entityType,
                  'entity_key': entityKey,
                },
              ],
            },
          },
        }),
        200,
      );
    }),
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AssistantProvider(apiClient: client),
        ),
        ChangeNotifierProvider(create: (_) => FleetProvider()),
        ChangeNotifierProvider(create: (_) => InvoiceProvider()),
        ChangeNotifierProvider(create: (_) => DepositProvider()),
        ChangeNotifierProvider(
          create: (context) =>
              MaintenanceProvider(fleetProvider: context.read<FleetProvider>()),
        ),
        ChangeNotifierProvider(
          create: (context) => ReportProvider(
            fleetProvider: context.read<FleetProvider>(),
            invoiceProvider: context.read<InvoiceProvider>(),
            maintenanceProvider: context.read<MaintenanceProvider>(),
          ),
        ),
      ],
      child: app_ui.MaterialApp(
        theme: RentEasyTheme.light,
        home: const AiAssistantScreen(),
      ),
    ),
  );

  final context = tester.element(find.byType(AiAssistantScreen));
  final maintenance = context.read<MaintenanceProvider>();
  await context.read<AssistantProvider>().ask(
    suggestion,
    context.read<FleetProvider>().vehicles,
    invoices: context.read<InvoiceProvider>().invoices,
    deposits: context.read<DepositProvider>().deposits,
    maintenanceRecords: maintenance.records,
    maintenanceStatusFor: maintenance.statusFor,
    reportDashboard: context.read<ReportProvider>().dashboard,
  );
  await tester.pumpAndSettle();
}
