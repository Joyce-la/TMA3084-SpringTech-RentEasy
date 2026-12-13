import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../mock_data/invoices.dart';
import '../services/api_client.dart';
import '../services/payments_api.dart';

class InvoiceProvider extends ChangeNotifier {
  InvoiceProvider({
    List<InvoiceData>? initialInvoices,
    PaymentsApi? api,
    bool loadFromApi = false,
  }) : _api = api,
       _invoices = List<InvoiceData>.from(
         initialInvoices ?? (api == null ? mockInvoices : const []),
       ),
       _isLoading = loadFromApi && api != null {
    if (_isLoading) unawaited(refresh());
  }

  final PaymentsApi? _api;
  final List<InvoiceData> _invoices;
  String _searchQuery = '';
  InvoicePaymentStatus? _selectedStatus;
  bool _isLoading;
  String? _errorMessage;

  List<InvoiceData> get invoices =>
      UnmodifiableListView<InvoiceData>(_invoices);
  InvoicePaymentStatus? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isApiEnabled => _api != null;

  Future<void> refresh() async {
    final api = _api;
    if (api == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final invoices = await api.getInvoices();
      _invoices
        ..clear()
        ..addAll(invoices);
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> submitPayment({
    required InvoiceData invoice,
    required int? depositId,
    required double totalAmount,
    required double rentalAmount,
    required double depositAmount,
    required String method,
    required String reference,
    required DateTime date,
  }) async {
    final api = _api;
    if (api == null) {
      throw const ApiException(
        'Payment submission requires the Payments API.',
      );
    }
    final invoiceId = invoice.invoiceId;
    if (invoiceId == null) {
      throw const ApiException(
        'This invoice has no database ID and cannot accept a payment.',
      );
    }
    await api.recordPayment(
      invoiceId: invoiceId,
      depositId: depositId,
      totalAmount: totalAmount,
      rentalAmount: rentalAmount,
      depositAmount: depositAmount,
      method: method,
      reference: reference,
      date: date,
    );
    await refresh();
  }

  List<InvoiceData> get visibleInvoices {
    final query = _searchQuery.trim().toLowerCase();
    return _invoices.where((invoice) {
      final matchesStatus =
          _selectedStatus == null || invoice.status == _selectedStatus;
      final matchesSearch =
          query.isEmpty ||
          invoice.customerName.toLowerCase().contains(query) ||
          invoice.plateNumber.toLowerCase().contains(query) ||
          invoice.invoiceNumber.toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedStatus(InvoicePaymentStatus? status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    notifyListeners();
  }

  int countFor(InvoicePaymentStatus? status) {
    if (status == null) return _invoices.length;
    return _invoices.where((invoice) => invoice.status == status).length;
  }

  void updateInvoice(InvoiceData invoice) {
    final index = _invoices.indexWhere(
      (item) => item.invoiceNumber == invoice.invoiceNumber,
    );
    if (index == -1) return;
    if (identical(_invoices[index], invoice)) return;
    _invoices[index] = invoice;
    notifyListeners();
  }

  void addInvoice(InvoiceData invoice) {
    _invoices.add(invoice);
    notifyListeners();
  }

  void removeInvoice(String invoiceNumber) {
    final exists = _invoices.any(
      (invoice) => invoice.invoiceNumber == invoiceNumber,
    );
    if (!exists) return;
    _invoices.removeWhere((invoice) => invoice.invoiceNumber == invoiceNumber);
    notifyListeners();
  }
}
