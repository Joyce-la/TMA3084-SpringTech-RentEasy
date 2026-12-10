import 'package:backend/features/payments/payment_request.dart';
import 'package:test/test.dart';

void main() {
  group('InvoiceRequest', () {
    test('requires a rental and non-negative totals', () {
      expect(
        InvoiceRequest.tryParse({
          'rental_id': 4,
          'invoice_no': 'INV-4',
          'rental_total': 120,
          'deposit_amount': 50,
        })?.values['total_amount'],
        170.0,
      );
      expect(InvoiceRequest.tryParse({'invoice_no': 'INV-4'}), isNull);
      expect(
        InvoiceRequest.tryParse({
          'rental_id': 4,
          'invoice_no': 'INV-4',
          'rental_total': -1,
        }),
        isNull,
      );
    });

    test(
      'allows updating invoice totals without replacing its deposit amount',
      () {
        final request = InvoiceRequest.tryParse(
          {'rental_total': 200},
          update: true,
        );
        expect(request?.values['deposit_amount'], isNull);
        expect(request?.values['rental_id'], isNull);
      },
    );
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
      expect(PaymentRequest.tryParse({...valid, 'invoice_id': null}), isNull);
    });

    test('accepts deposit refunds but requires exactly one target', () {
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
          'status': 'eligible_to_refund',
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
