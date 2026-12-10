import 'package:backend/features/payments/payment_request.dart';
import 'package:backend/features/payments/payments_repository.dart';

/// Coordinates Payments domain validation and persistence operations.
class PaymentsService {
  const PaymentsService([this.repository = const PaymentsRepository()]);
  final PaymentsRepository repository;

  Future<List<Map<String, Object?>>> invoices() => repository.invoices();
  Future<Map<String, Object?>?> invoice(int id) => repository.invoice(id);
  Future<int> createInvoice(InvoiceRequest request) =>
      repository.createInvoice(request.values);
  Future<void> updateInvoice(int id, InvoiceRequest request) =>
      repository.updateInvoice(id, request.values);
  Future<bool> deleteInvoice(int id) => repository.deleteInvoice(id);

  Future<List<Map<String, Object?>>> payments() => repository.payments();
  Future<Map<String, Object?>?> payment(int id) => repository.payment(id);
  Future<int> createPayment(PaymentRequest request) =>
      repository.createPayment(request.values);
  Future<int> createPaymentTransaction(PaymentTransactionRequest request) =>
      repository.createPaymentTransaction(request.values, request.allocations);
  Future<Map<String, Object?>?> paymentTransaction(int id) =>
      repository.paymentTransaction(id);
  Future<void> updatePayment(int id, PaymentRequest request) =>
      repository.updatePayment(id, request.values);
  Future<bool> deletePayment(int id) => repository.deletePayment(id);

  Future<List<Map<String, Object?>>> deposits() => repository.deposits();
  Future<Map<String, Object?>?> deposit(int id) => repository.deposit(id);
  Future<int> createDeposit(DepositRequest request) =>
      repository.createDeposit(request.values);
  Future<void> updateDeposit(int id, DepositRequest request) =>
      repository.updateDeposit(id, request.values);
  Future<bool> deleteDeposit(int id) => repository.deleteDeposit(id);
  Future<int> createDeduction(int id, DeductionRequest request) =>
      repository.createDeduction(id, request.values);
  Future<bool> deleteDeduction(int depositId, int deductionId) =>
      repository.deleteDeduction(depositId, deductionId);

  Future<int> processDueDeposits() => repository.processDueDeposits();
  Future<List<Map<String, Object?>>> reminders() => repository.reminders();
  Future<bool> markReminderRead(int id) => repository.markReminderRead(id);
}
