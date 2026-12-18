import 'package:backend/features/payments/invoice_number.dart';
import 'package:test/test.dart';

void main() {
  test(
    'formats invoice numbers with a yearly sequence and six-digit minimum',
    () {
      expect(formatInvoiceNumber(2026, 1), 'INV-2026-000001');
      expect(formatInvoiceNumber(2026, 15), 'INV-2026-000015');
      expect(formatInvoiceNumber(2026, 1000000), 'INV-2026-1000000');
    },
  );

  test('rejects invalid years and sequence values', () {
    expect(() => formatInvoiceNumber(999, 1), throwsArgumentError);
    expect(() => formatInvoiceNumber(2026, 0), throwsArgumentError);
  });
}
