import 'dart:io';

import 'package:backend/features/payments/payments_controller.dart';
import 'package:backend/features/payments/payment_request.dart';
import 'package:backend/features/payments/payments_service.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockRequestContext extends Mock implements RequestContext {}

class _MockRequest extends Mock implements Request {}

class _MockPaymentsService extends Mock implements PaymentsService {}

class _FakeInvoiceRequest extends Fake implements InvoiceRequest {
  @override
  Map<String, Object?> get values => const {};
}

class _FakePaymentRequest extends Fake implements PaymentRequest {
  @override
  Map<String, Object?> get values => const {};
}

class _FakePaymentTransactionRequest extends Fake
    implements PaymentTransactionRequest {
  @override
  Map<String, Object?> get values => const {};
  @override
  List<Map<String, Object?>> get allocations => const [];
}

class _FakeDepositRequest extends Fake implements DepositRequest {
  @override
  Map<String, Object?> get values => const {};
}

void main() {
  registerFallbackValue(_FakeInvoiceRequest());
  registerFallbackValue(_FakePaymentRequest());
  registerFallbackValue(_FakePaymentTransactionRequest());
  registerFallbackValue(_FakeDepositRequest());
  late PaymentsController controller;
  late _MockRequestContext context;
  late _MockRequest request;
  late _MockPaymentsService service;

  setUp(() {
    service = _MockPaymentsService();
    controller = PaymentsController(
      service,
      processDueDeposits: () => service.processDueDeposits(),
    );
    context = _MockRequestContext();
    request = _MockRequest();
    when(() => context.request).thenReturn(request);
    when(() => request.method).thenReturn(HttpMethod.patch);
  });

  test('all collection endpoints reject unsupported methods', () async {
    final responses = await Future.wait([
      controller.invoices(context),
      controller.payments(context),
      controller.deposits(context),
    ]);
    expect(
      responses.map((response) => response.statusCode),
      everyElement(HttpStatus.methodNotAllowed),
    );
  });

  test('all item endpoints validate ids before accessing storage', () async {
    final responses = await Future.wait([
      controller.invoice(context, '0'),
      controller.payment(context, 'not-an-id'),
      controller.deposit(context, '-2'),
    ]);
    expect(
      responses.map((response) => response.statusCode),
      everyElement(HttpStatus.badRequest),
    );

    when(() => request.method).thenReturn(HttpMethod.post);
    expect(
      (await controller.createDeduction(context, '0')).statusCode,
      HttpStatus.badRequest,
    );
    when(() => request.method).thenReturn(HttpMethod.delete);
    expect(
      (await controller.deleteDeduction(context, '1', '0')).statusCode,
      HttpStatus.badRequest,
    );
  });

  test('valid nested deduction id rejects the wrong HTTP method', () async {
    final response = await controller.deleteDeduction(context, '2', '3');
    expect(response.statusCode, HttpStatus.methodNotAllowed);
    expect(response.headers['Allow'], 'DELETE');
  });

  test('item GET returns 404 when storage has no matching record', () async {
    when(() => request.method).thenReturn(HttpMethod.get);
    when(() => service.invoice(8)).thenAnswer((_) async => null);
    expect(
      (await controller.invoice(context, '8')).statusCode,
      HttpStatus.notFound,
    );
  });

  test(
    'receipt GET validates id and returns the grouped transaction',
    () async {
      when(() => request.method).thenReturn(HttpMethod.get);
      when(() => service.paymentTransaction(12)).thenAnswer(
        (_) async => {
          'payment_transaction_id': 12,
          'receipt_number': 'RCT-12',
          'allocations': [
            {'payment_id': 1},
            {'payment_id': 2},
          ],
        },
      );
      expect(
        (await controller.paymentTransaction(context, '0')).statusCode,
        HttpStatus.badRequest,
      );
      final response = await controller.paymentTransaction(context, '12');
      expect(response.statusCode, HttpStatus.ok);
      expect((await response.json())['data']['allocations'], hasLength(2));
    },
  );

  test('in-app reminder endpoints list reminders and mark one read', () async {
    when(() => request.method).thenReturn(HttpMethod.get);
    when(() => service.processDueDeposits()).thenAnswer((_) async => 0);
    when(() => service.reminders()).thenAnswer(
      (_) async => [
        {'reminder_id': 3, 'read_at': null},
      ],
    );
    var response = await controller.reminders(context);
    expect(response.statusCode, HttpStatus.ok);
    expect((await response.json())['data'], hasLength(1));

    when(() => request.method).thenReturn(HttpMethod.post);
    when(() => service.markReminderRead(3)).thenAnswer((_) async => true);
    response = await controller.markReminderRead(context, '3');
    expect(response.statusCode, HttpStatus.ok);
    expect((await response.json())['data']['read'], isTrue);

    response = await controller.markReminderRead(context, 'bad');
    expect(response.statusCode, HttpStatus.badRequest);
  });

  test('collection POST rejects invalid invoice payloads', () async {
    when(() => request.method).thenReturn(HttpMethod.post);
    when(
      () => request.json(),
    ).thenAnswer((_) async => {'invoice_no': 'missing-rental'});
    expect(
      (await controller.invoices(context)).statusCode,
      HttpStatus.badRequest,
    );
  });

  test('invoice collection GET and POST return API envelopes', () async {
    when(() => request.method).thenReturn(HttpMethod.get);
    when(() => service.invoices()).thenAnswer(
      (_) async => [
        {'invoice_id': 9},
      ],
    );
    var response = await controller.invoices(context);
    expect(response.statusCode, HttpStatus.ok);
    expect((await response.json())['data'], [
      {'invoice_id': 9},
    ]);

    when(() => request.method).thenReturn(HttpMethod.post);
    when(() => request.json()).thenAnswer(
      (_) async => {
        'rental_id': 3,
        'invoice_no': 'INV-3',
      },
    );
    when(() => service.createInvoice(any())).thenAnswer((_) async => 9);
    when(() => service.invoice(9)).thenAnswer((_) async => {'invoice_id': 9});
    response = await controller.invoices(context);
    expect(response.statusCode, HttpStatus.created);
  });

  test(
    'Payment and Deposit collection endpoints accept valid creates',
    () async {
      when(() => request.method).thenReturn(HttpMethod.post);
      when(() => request.json()).thenAnswer(
        (_) async => {
          'invoice_id': 7,
          'payment_type': 'rental',
          'payment_amount': 25,
          'payment_method': 'cash',
          'receipt_number': 'R-7',
        },
      );
      when(() => service.createPayment(any())).thenAnswer((_) async => 4);
      when(() => service.payment(4)).thenAnswer((_) async => {'payment_id': 4});
      var response = await controller.payments(context);
      expect(response.statusCode, HttpStatus.created);

      when(() => request.json()).thenAnswer(
        (_) async => {
          'rental_id': 8,
          'deposit_amount': 100,
        },
      );
      when(() => service.createDeposit(any())).thenAnswer((_) async => 5);
      when(() => service.deposit(5)).thenAnswer((_) async => {'deposit_id': 5});
      response = await controller.deposits(context);
      expect(response.statusCode, HttpStatus.created);
    },
  );

  test(
    'payment collection creates one receipt with multiple allocations',
    () async {
      when(() => request.method).thenReturn(HttpMethod.post);
      when(() => request.json()).thenAnswer(
        (_) async => {
          'receipt_number': 'RCT-MIXED',
          'total_amount': 150,
          'payment_method': 'bank_transfer',
          'allocations': [
            {'invoice_id': 7, 'payment_type': 'rental', 'payment_amount': 100},
            {
              'invoice_id': 7,
              'deposit_id': 3,
              'payment_type': 'deposit',
              'payment_amount': 50,
            },
          ],
        },
      );
      when(
        () => service.createPaymentTransaction(any()),
      ).thenAnswer((_) async => 12);
      when(() => service.paymentTransaction(12)).thenAnswer(
        (_) async => {
          'payment_transaction_id': 12,
          'receipt_number': 'RCT-MIXED',
          'allocations': [
            {'payment_id': 1},
            {'payment_id': 2},
          ],
        },
      );

      final response = await controller.payments(context);
      expect(response.statusCode, HttpStatus.created);
      final data = (await response.json())['data'] as Map;
      expect(data['receipt_number'], 'RCT-MIXED');
      expect(data['allocations'], hasLength(2));
    },
  );

  test('invoice item GET, PUT, DELETE handle successful CRUD', () async {
    when(() => request.method).thenReturn(HttpMethod.get);
    when(() => service.invoice(6)).thenAnswer((_) async => {'invoice_id': 6});
    expect((await controller.invoice(context, '6')).statusCode, HttpStatus.ok);

    when(() => request.method).thenReturn(HttpMethod.put);
    when(() => request.json()).thenAnswer((_) async => {'invoice_no': 'INV-6'});
    when(() => service.updateInvoice(6, any())).thenAnswer((_) async {});
    expect((await controller.invoice(context, '6')).statusCode, HttpStatus.ok);

    when(() => request.method).thenReturn(HttpMethod.delete);
    when(() => service.deleteInvoice(6)).thenAnswer((_) async => true);
    expect((await controller.invoice(context, '6')).statusCode, HttpStatus.ok);
  });

  test('payment and deposit item endpoints handle successful CRUD', () async {
    when(() => request.method).thenReturn(HttpMethod.get);
    when(() => service.payment(4)).thenAnswer((_) async => {'payment_id': 4});
    when(() => service.deposit(5)).thenAnswer((_) async => {'deposit_id': 5});
    expect((await controller.payment(context, '4')).statusCode, HttpStatus.ok);
    expect((await controller.deposit(context, '5')).statusCode, HttpStatus.ok);

    when(() => request.method).thenReturn(HttpMethod.put);
    when(() => request.json()).thenAnswer(
      (_) async => {
        'invoice_id': 4,
        'payment_type': 'rental',
        'payment_amount': 20,
        'payment_method': 'cash',
        'receipt_number': 'RCT-4',
      },
    );
    when(() => service.updatePayment(4, any())).thenAnswer((_) async {});
    expect((await controller.payment(context, '4')).statusCode, HttpStatus.ok);

    when(() => request.json()).thenAnswer(
      (_) async => {
        'deposit_amount': 80,
      },
    );
    when(() => service.updateDeposit(5, any())).thenAnswer((_) async {});
    expect((await controller.deposit(context, '5')).statusCode, HttpStatus.ok);

    when(() => request.method).thenReturn(HttpMethod.delete);
    when(() => service.deletePayment(4)).thenAnswer((_) async => true);
    when(() => service.deleteDeposit(5)).thenAnswer((_) async => true);
    expect((await controller.payment(context, '4')).statusCode, HttpStatus.ok);
    expect((await controller.deposit(context, '5')).statusCode, HttpStatus.ok);
  });
}
