import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/deposit.dart';
import '../mock_data/deposits.dart';
import '../services/api_client.dart';
import '../services/payments_api.dart';

class DepositProvider extends ChangeNotifier {
  DepositProvider({
    List<DepositData>? initialDeposits,
    PaymentsApi? api,
    bool loadFromApi = false,
  }) : _api = api,
       _deposits = List<DepositData>.from(
         initialDeposits ?? (api == null ? mockDeposits : const []),
       ),
       _isLoading = loadFromApi && api != null {
    if (_isLoading) unawaited(refresh());
  }

  final PaymentsApi? _api;
  final List<DepositData> _deposits;
  DepositStatus? _selectedStatus;
  bool _isLoading;
  String? _errorMessage;

  List<DepositData> get deposits => List.unmodifiable(_deposits);
  DepositStatus? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> refresh() async {
    final api = _api;
    if (api == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final deposits = await api.getDeposits();
      _deposits
        ..clear()
        ..addAll(deposits);
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<DepositData> get visibleDeposits {
    if (_selectedStatus == null) return deposits;
    return _deposits.where((deposit) {
      if (_selectedStatus == DepositStatus.pending) {
        return deposit.status == DepositStatus.pending ||
            deposit.status == DepositStatus.holding ||
            deposit.status == DepositStatus.partiallyRefunded;
      }
      return deposit.status == _selectedStatus;
    }).toList();
  }

  void setSelectedStatus(DepositStatus? status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    notifyListeners();
  }

  int countFor(DepositStatus? status) {
    if (status == null) return _deposits.length;
    if (status == DepositStatus.pending) {
      return _deposits.where((deposit) {
        return deposit.status == DepositStatus.pending ||
            deposit.status == DepositStatus.holding ||
            deposit.status == DepositStatus.partiallyRefunded;
      }).length;
    }
    return _deposits.where((deposit) => deposit.status == status).length;
  }

  void addDeposit(DepositData deposit) {
    _deposits.add(deposit);
    notifyListeners();
  }

  void updateDeposit(DepositData deposit) {
    final index = _deposits.indexWhere(
      (item) => item.invoiceNumber == deposit.invoiceNumber,
    );
    if (index == -1) return;
    if (identical(_deposits[index], deposit)) return;
    _deposits[index] = deposit;
    notifyListeners();
  }

  void removeDeposit(String invoiceNumber) {
    final exists = _deposits.any(
      (deposit) => deposit.invoiceNumber == invoiceNumber,
    );
    if (!exists) return;
    _deposits.removeWhere((deposit) => deposit.invoiceNumber == invoiceNumber);
    notifyListeners();
  }

  void recordRefund({
    required String invoiceNumber,
    required double refundAmount,
    required String description,
  }) {
    final index = _deposits.indexWhere(
      (item) => item.invoiceNumber == invoiceNumber,
    );
    if (index == -1) return;

    final deposit = _deposits[index];
    final deduction = (deposit.collectedAmount - refundAmount)
        .clamp(0.0, deposit.collectedAmount)
        .toDouble();
    final status = deposit.status == DepositStatus.checking
        ? DepositStatus.partiallyRefunded
        : (deduction == 0
              ? DepositStatus.refunded
              : DepositStatus.partiallyRefunded);
    final detail = deduction > 0
        ? 'Deducted RM ${deduction.toStringAsFixed(2)}'
        : 'Refund completed';

    _deposits[index] = deposit.copyWith(
      status: status,
      statusDetail: description.trim().isEmpty
          ? detail
          : '$detail · ${description.trim()}',
      refundedAmount: refundAmount,
    );
    notifyListeners();
  }

  Future<void> submitRefund({
    required DepositData deposit,
    required double refundAmount,
    required String description,
    required String method,
    required String reference,
    int? invoiceId,
  }) async {
    final api = _api;
    if (api == null) {
      recordRefund(
        invoiceNumber: deposit.invoiceNumber,
        refundAmount: refundAmount,
        description: description,
      );
      return;
    }

    final depositId = deposit.depositId;
    if (depositId == null) {
      throw const ApiException(
        'This deposit has no database ID and cannot be refunded.',
      );
    }
    final remainingDeduction =
        (deposit.totalDepositAmount -
                refundAmount -
                (deposit.refundedAmount ?? 0) -
                deposit.deductedAmount)
            .clamp(0.0, deposit.totalDepositAmount)
            .toDouble();
    try {
      await api.recordDepositRefund(
        depositId: depositId,
        invoiceId: invoiceId,
        refundAmount: refundAmount,
        deductionAmount: remainingDeduction,
        method: method,
        reference: reference,
        description: description,
      );
    } catch (_) {
      await refresh();
      rethrow;
    }
    await refresh();
  }
}
