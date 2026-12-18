import 'package:flutter_test/flutter_test.dart';
import 'package:src/models/invoice.dart';
import 'package:src/services/invoice_pdf_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('builds a PDF containing the invoice data', () async {
    final bytes = await const InvoicePdfExportService().build(
      const InvoiceData(
        invoiceNumber: 'INV-2026-000001',
        customerName: 'Test customer',
        carType: 'SUV',
        plateNumber: 'ABC123',
        date: '14 Dec 2026',
        pickupDate: '15 Dec 2026',
        returnDate: '17 Dec 2026',
        rental: 200,
        delivery: 20,
        outstation: 0,
        deposit: 50,
        addOns: 10,
        discount: 5,
        paidAmount: 100,
        status: InvoicePaymentStatus.partiallyPaid,
        payments: [],
      ),
      depositSummary: 'Holding',
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
