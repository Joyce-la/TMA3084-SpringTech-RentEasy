import 'package:backend/features/payments/payment_request.dart';
import 'package:test/test.dart';

void main() {
  group('InvoiceRequest', () {
    test(
      'requires a rental; the server generates invoice numbers and totals',
      () {
        expect(
          InvoiceRequest.tryParse({'rental_id': 4})?.values,
          {'rental_id': 4},
        );
        expect(InvoiceRequest.tryParse({'invoice_no': 'INV-4'}), isNull);
        expect(
          InvoiceRequest.tryParse({
            'rental_id': 4,
            'invoice_no': 'INV-4',
          }),
          isNull,
        );
        expect(
          InvoiceRequest.tryParse({
            'rental_id': 4,
            'rental_total': 100,
          }),
          isNull,
        );
      },
    );

    test('does not allow clients to update invoice numbers or totals', () {
      expect(
        InvoiceRequest.tryParse({'invoice_no': 'INV-5'}, update: true),
        isNull,
      );
      expect(
        InvoiceRequest.tryParse({'rental_id': 5}, update: true)?.values,
        {'rental_id': 5},
      );
      expect(
        InvoiceRequest.tryParse({'total_amount': 200}, update: true),
        isNull,
      );
    });
  });

  group('PaymentRequest', () {
    final valid = <String, Object?>{
      'invoice_id': 7,
      'payment_type': 'rental',
      'payment_amount': 20.5,
      'payment_method': 'cash',
      'receipt_number': 'RCT-7',
    };

    test('accepts a well-formed rental payment', () {
      expect(PaymentRequest.tryParse(valid)?.values['payment_amount'], 20.5);
    });

    test('rejects invalid type, method, amount, and missing invoice link', () {
      expect(
        PaymentRequest.tryParse({...valid, 'payment_type': 'charge'}),
        isNull,
      );
      expect(
        PaymentRequest.tryParse({...valid, 'payment_method': 'crypto'}),
        isNull,
      );
      expect(PaymentRequest.tryParse({...valid, 'payment_amount': 0}), isNull);
      expect(
        PaymentRequest.tryParse({...valid, 'payment_amount': 1.999}),
        isNull,
      );
      expect(PaymentRequest.tryParse({...valid, 'invoice_id': null}), isNull);
    });

    test('accepts a refund linked to a deposit and its invoice', () {
      expect(
        PaymentRequest.tryParse({
          'deposit_id': 3,
          'payment_type': 'refund',
          'payment_amount': 10,
          'payment_method': 'bank_transfer',
          'receipt_number': 'REF-3',
        }),
        isNotNull,
      );
      expect(
        PaymentRequest.tryParse({
          ...valid,
          'deposit_id': 3,
          'payment_type': 'refund',
        }),
        isNotNull,
      );
    });
  });

  group('PaymentTransactionRequest', () {
    final mixed = {
      'receipt_number': 'RCT-MIXED',
      'total_amount': 150,
      'payment_method': 'bank_transfer',
      'allocations': [
        {
          'invoice_id': 7,
          'payment_type': 'rental',
          'payment_amount': 100,
        },
        {
          'invoice_id': 7,
          'deposit_id': 3,
          'payment_type': 'deposit',
          'payment_amount': 50,
        },
      ],
    };

    test('accepts rental and deposit allocations with one receipt', () {
      final request = PaymentTransactionRequest.tryParse(mixed);
      expect(request?.allocations, hasLength(2));
      expect(request?.values['receipt_number'], 'RCT-MIXED');
    });

    test('rejects total mismatch and combined refunds', () {
      expect(
        PaymentTransactionRequest.tryParse({...mixed, 'total_amount': 149}),
        isNull,
      );
      expect(
        PaymentTransactionRequest.tryParse({
          ...mixed,
          'allocations': [
            {
              'deposit_id': 3,
              'payment_type': 'refund',
              'payment_amount': 100,
            },
            {
              'invoice_id': 7,
              'payment_type': 'rental',
              'payment_amount': 50,
            },
          ],
        }),
        isNull,
      );
    });
  });

  group('DepositRequest and DeductionRequest', () {
    test('validates schema statuses and positive deductions', () {
      expect(
        DepositRequest.tryParse({
          'rental_id': 3,
          'deposit_amount': 100,
        }),
        isNotNull,
      );
      expect(
        DepositRequest.tryParse({
          'rental_id': 3,
          'deposit_amount': 100,
          'status': 'eligibleToRefund',
        }),
        isNull,
      );
      expect(
        DeductionRequest.tryParse({'reason': 'Damage', 'amount': 25}),
        isNotNull,
      );
      expect(
        DeductionRequest.tryParse({'reason': 'Damage', 'amount': 0}),
        isNull,
      );
    });
  });
}
