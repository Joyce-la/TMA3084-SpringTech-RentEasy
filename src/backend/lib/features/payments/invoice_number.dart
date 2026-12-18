/// Formats a server-generated invoice number for its year and sequence.
String formatInvoiceNumber(int year, int sequence) {
  if (year < 1000 || year > 9999) {
    throw ArgumentError.value(year, 'year', 'Must use YYYY format.');
  }
  if (sequence < 1) {
    throw ArgumentError.value(sequence, 'sequence', 'Must be positive.');
  }
  return 'INV-$year-${sequence.toString().padLeft(6, '0')}';
}
