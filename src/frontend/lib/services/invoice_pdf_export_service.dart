import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:src/models/invoice.dart';

class InvoicePdfExportService {
  const InvoicePdfExportService();

  Future<Uint8List> build(
    InvoiceData invoice, {
    required String depositSummary,
  }) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/roboto-regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/roboto-bold.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Company Name',
                    style: pw.TextStyle(
                      color: PdfColor.fromInt(0xFF071957),
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Car rental',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'INVOICE',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(invoice.invoiceNumber),
                  pw.Text(invoice.date),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Divider(color: PdfColor.fromInt(0xFFD8DDE8)),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: _detail('Billed to', invoice.customerName)),
              pw.Expanded(
                child: _detail(
                  'Vehicle',
                  '${invoice.carType} (${invoice.plateNumber})',
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          _detail(
            'Rental period',
            '${invoice.pickupDate} to ${invoice.returnDate}',
          ),
          pw.SizedBox(height: 20),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'Description',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Text(
                'Amount (RM)',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.Divider(color: PdfColor.fromInt(0xFFD8DDE8)),
          _amountRow('Rental', invoice.rental),
          _amountRow('Delivery', invoice.delivery),
          _amountRow('Outstation', invoice.outstation),
          _amountRow('Deposit (refundable)', invoice.deposit),
          _amountRow('Add-ons', invoice.addOns),
          _amountRow('Discount', invoice.discount, negative: true),
          pw.Divider(color: PdfColor.fromInt(0xFFD8DDE8)),
          _amountRow('Total', invoice.totalAmount, bold: true),
          _amountRow('Paid', invoice.paidAmount),
          _amountRow('Balance', invoice.balance, bold: true),
          pw.SizedBox(height: 18),
          pw.Divider(color: PdfColor.fromInt(0xFFD8DDE8)),
          pw.Text(depositSummary, style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _detail(String label, String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        label,
        style: pw.TextStyle(color: PdfColor.fromInt(0xFF667085), fontSize: 9),
      ),
      pw.SizedBox(height: 3),
      pw.Text(value, style: const pw.TextStyle(fontSize: 11)),
    ],
  );

  pw.Widget _amountRow(
    String label,
    double amount, {
    bool negative = false,
    bool bold = false,
  }) {
    final style = pw.TextStyle(
      fontSize: 10,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.Text('${negative ? '- ' : ''}${_money(amount)}', style: style),
        ],
      ),
    );
  }

  String _money(double amount) => 'RM ${amount.toStringAsFixed(2)}';
}
