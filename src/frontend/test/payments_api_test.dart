import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:src/services/api_client.dart';
import 'package:src/services/payments_api.dart';

void main() {
  test('posts only the rental id and returns the backend invoice', () async {
    final api = _paymentsApi((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/payments/invoices');
      expect(jsonDecode(request.body), {'rental_id': 3});
      return _ok({
        'invoice_id': 8,
        'invoice_no': 'INV-2026-000001',
      }, statusCode: 201);
    });

    final invoice = await api.createInvoice(rentalId: 3);

    expect(invoice['invoice_id'], 8);
    expect(invoice['invoice_no'], 'INV-2026-000001');
  });

  test(
    'loads invoices with linked payment history and backend statuses',
    () async {
      final api = _paymentsApi((request) async {
        final data = switch (request.url.path) {
          '/payments/invoices' => [
            {
              'invoice_id': 7,
              'invoice_no': 'INV-7',
              'customer_name': 'Test customer',
              'category': 'SUV',
              'model': 'Test model',
              'plate_no': 'ABC123',
              'issue_date': '2026-12-01 10:00:00',
              'start_datetime': '2026-12-02 10:00:00',
              'end_datetime': '2026-12-03 10:00:00',
              'rental_total': 250,
              'deposit_amount': 50,
              'paid_amount': 100,
              'payment_status': 'partially_paid',
            },
          ],
          '/payments/records' => [
            {
              'invoice_id': 7,
              'payment_type': 'rental',
              'payment_amount': 100,
              'payment_method': 'bank_transfer',
              'payment_date_time': '2026-12-01 11:00:00',
            },
          ],
          _ => throw StateError('Unexpected path: ${request.url.path}'),
        };
        return _ok(data);
      });

      final invoices = await api.getInvoices();

      expect(invoices, hasLength(1));
      expect(invoices.single.invoiceId, 7);
      expect(invoices.single.totalAmount, 300);
      expect(invoices.single.status.name, 'partiallyPaid');
      expect(invoices.single.payments.single.method, 'Bank transfer');
      expect(invoices.single.payments.single.amount, 100);
    },
  );

  test('loads deposit ids, amounts and API status values', () async {
    final api = _paymentsApi((request) async {
      expect(request.url.path, '/payments/deposits');
      return _ok([
        {
          'deposit_id': 4,
          'rental_id': 2,
          'invoice_no': 'INV-2',
          'customer_name': 'Test customer',
          'category': 'SUV',
          'model': 'Test model',
          'plate_no': 'ABC123',
          'status': 'checking',
          'deposit_amount': 100,
          'collected_amount': 100,
          'deducted_amount': 15,
          'refunded_amount': 0,
          'description': 'Scratch on door',
          'end_datetime': '2026-12-03 10:00:00',
        },
      ]);
    });

    final deposits = await api.getDeposits();

    expect(deposits.single.depositId, 4);
    expect(deposits.single.status.name, 'checking');
    expect(deposits.single.collectedAmount, 100);
    expect(deposits.single.statusDetail, contains('RM 15.00'));
  });

  test(
    'records an allocated payment using the backend transaction contract',
    () async {
      final api = _paymentsApi((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/payments/records');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['total_amount'], 100);
        expect(body['payment_method'], 'bank_transfer');
        expect(body['payment_date_time'], '2026-12-10 12:00:00');
        expect(body['allocations'], [
          {'invoice_id': 7, 'payment_type': 'rental', 'payment_amount': 60},
          {
            'invoice_id': 7,
            'deposit_id': 4,
            'payment_type': 'deposit',
            'payment_amount': 40,
          },
        ]);
        expect(body['receipt_number'], startsWith('RCT-'));
        return _ok(<String, Object?>{}, statusCode: 201);
      });

      await api.recordPayment(
        invoiceId: 7,
        depositId: 4,
        totalAmount: 100,
        rentalAmount: 60,
        depositAmount: 40,
        method: 'Bank transfer',
        reference: '  REF-7 ',
        date: DateTime(2026, 12, 10),
      );
    },
  );

  test(
    'records checking-period deductions before the refund receipt',
    () async {
      var requestCount = 0;
      final api = _paymentsApi((request) async {
        requestCount++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path == '/payments/deposits/4/deductions') {
          expect(body['reason'], 'Deposit deduction');
          expect(body['amount'], 15);
          expect(body['description'], 'Door scratch');
        } else {
          expect(request.url.path, '/payments/records');
          expect(body['total_amount'], 85);
          expect(body['payment_method'], 'cash');
          expect(body['allocations'], [
            {
              'invoice_id': 7,
              'deposit_id': 4,
              'payment_type': 'refund',
              'payment_amount': 85,
            },
          ]);
        }
        return _ok(<String, Object?>{}, statusCode: 201);
      });

      await api.recordDepositRefund(
        depositId: 4,
        invoiceId: 7,
        refundAmount: 85,
        deductionAmount: 15,
        method: 'Cash',
        reference: '',
        description: 'Door scratch',
      );

      expect(requestCount, 2);
    },
  );
}

typedef _RequestHandler = Future<http.Response> Function(http.Request request);

PaymentsApi _paymentsApi(_RequestHandler handler) => PaymentsApi(
  apiClient: ApiClient(
    baseUrl: 'http://payments.test',
    client: MockClient((request) async => handler(request)),
  ),
);

http.Response _ok(Object? data, {int statusCode = 200}) =>
    http.Response(jsonEncode({'success': true, 'data': data}), statusCode);
