import 'dart:io';

import 'package:backend/features/payments/payment_request.dart';
import 'package:backend/features/payments/payments_repository.dart';
import 'package:backend/features/payments/payments_scheduler.dart';
import 'package:backend/features/payments/payments_service.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql_dart/exception.dart';

/// HTTP handlers shared by the Payments route tree.
class PaymentsController {
  const PaymentsController(this.service, {this.processDueDeposits});
  final PaymentsService service;
  final Future<int> Function()? processDueDeposits;

  Future<Response> invoices(RequestContext context) async => _collection(
    context,
    allow: 'GET, POST',
    get: () async => _ok(await service.invoices()),
    post: (body) async {
      final request = InvoiceRequest.tryParse(body);
      if (request == null) return _bad('Invalid invoice fields.');
      final id = await service.createInvoice(request);
      return _created(await service.invoice(id));
    },
  );

  Future<Response> invoice(RequestContext context, String rawId) async {
    final id = _id(rawId);
    if (id == null) return _bad('Invoice id must be a positive integer.');
    return _item(
      context,
      allow: 'GET, PUT, DELETE',
      get: () => service.invoice(id),
      put: (body) async {
        final request = InvoiceRequest.tryParse(body, update: true);
        if (request == null) return _bad('Invalid invoice fields.');
        await service.updateInvoice(id, request);
        return service.invoice(id);
      },
      delete: () => service.deleteInvoice(id),
      label: 'Invoice',
    );
  }

  Future<Response> payments(RequestContext context) async => _collection(
    context,
    allow: 'GET, POST',
    get: () async => _ok(await service.payments()),
    post: (body) async {
      final transaction = PaymentTransactionRequest.tryParse(body);
      if (transaction != null) {
        final transactionId = await service.createPaymentTransaction(
          transaction,
        );
        return _created(await service.paymentTransaction(transactionId));
      }
      final request = PaymentRequest.tryParse(body);
      if (request == null) {
        return _bad('Invalid payment fields or payment links.');
      }
      final id = await service.createPayment(request);
      return _created(await service.payment(id));
    },
  );

  Future<Response> payment(RequestContext context, String rawId) async {
    final id = _id(rawId);
    if (id == null) return _bad('Payment id must be a positive integer.');
    return _item(
      context,
      allow: 'GET, PUT, DELETE',
      get: () => service.payment(id),
      put: (body) async {
        final request = PaymentRequest.tryParse(body);
        if (request == null) {
          return _bad('Invalid payment fields or payment links.');
        }
        await service.updatePayment(id, request);
        return service.payment(id);
      },
      delete: () => service.deletePayment(id),
      label: 'Payment',
    );
  }

  Future<Response> paymentTransaction(
    RequestContext context,
    String rawId,
  ) async {
    final id = _id(rawId);
    if (id == null) {
      return _bad('Payment transaction id must be a positive integer.');
    }
    if (context.request.method != HttpMethod.get) {
      return _methodNotAllowed('GET');
    }
    return _guard(
      () async => _resource(await service.paymentTransaction(id), 'Receipt'),
    );
  }

  Future<Response> reminders(RequestContext context) async {
    if (context.request.method != HttpMethod.get) {
      return _methodNotAllowed('GET');
    }
    return _guard(() async {
      await (processDueDeposits?.call() ?? PaymentsScheduler.processDueNow());
      return _ok(await service.reminders());
    });
  }

  Future<Response> markReminderRead(
    RequestContext context,
    String rawId,
  ) async {
    if (context.request.method != HttpMethod.post) {
      return _methodNotAllowed('POST');
    }
    final id = _id(rawId);
    if (id == null) return _bad('Reminder id must be a positive integer.');
    return _guard(() async {
      if (!await service.markReminderRead(id)) return _notFound('Reminder');
      return _ok({'reminder_id': id, 'read': true});
    });
  }

  Future<Response> deposits(RequestContext context) async => _collection(
    context,
    allow: 'GET, POST',
    get: () async => _ok(await service.deposits()),
    post: (body) async {
      final request = DepositRequest.tryParse(body);
      if (request == null) return _bad('Invalid deposit fields.');
      final id = await service.createDeposit(request);
      return _created(await service.deposit(id));
    },
  );

  Future<Response> deposit(RequestContext context, String rawId) async {
    final id = _id(rawId);
    if (id == null) return _bad('Deposit id must be a positive integer.');
    return _item(
      context,
      allow: 'GET, PUT, DELETE',
      get: () => service.deposit(id),
      put: (body) async {
        final request = DepositRequest.tryParse(body, update: true);
        if (request == null) return _bad('Invalid deposit fields.');
        await service.updateDeposit(id, request);
        return service.deposit(id);
      },
      delete: () => service.deleteDeposit(id),
      label: 'Deposit',
    );
  }

  Future<Response> createDeduction(RequestContext context, String rawId) async {
    if (context.request.method != HttpMethod.post) {
      return _methodNotAllowed('POST');
    }
    final id = _id(rawId);
    if (id == null) return _bad('Deposit id must be a positive integer.');
    final body = await _body(context);
    if (body is _BodyError) return body.response;
    final request = DeductionRequest.tryParse(body);
    if (request == null) {
      return _bad('Provide a reason and positive deduction amount.');
    }
    return _guard(() async {
      final deductionId = await service.createDeduction(id, request);
      return _created({'deduction_id': deductionId, ...request.values});
    });
  }

  Future<Response> deleteDeduction(
    RequestContext context,
    String rawDepositId,
    String rawDeductionId,
  ) async {
    if (context.request.method != HttpMethod.delete) {
      return _methodNotAllowed('DELETE');
    }
    final depositId = _id(rawDepositId);
    final deductionId = _id(rawDeductionId);
    if (depositId == null || deductionId == null) {
      return _bad('Ids must be positive integers.');
    }
    return _guard(() async {
      if (!await service.deleteDeduction(depositId, deductionId)) {
        return _notFound('Deduction');
      }
      return _ok({'deduction_id': deductionId});
    });
  }

  Future<Response> _collection(
    RequestContext context, {
    required String allow,
    required Future<Response> Function() get,
    required Future<Response> Function(Object?) post,
  }) async {
    if (context.request.method == HttpMethod.get) return _guard(get);
    if (context.request.method == HttpMethod.post) {
      final body = await _body(context);
      if (body is _BodyError) return body.response;
      return _guard(() => post(body));
    }
    return _methodNotAllowed(allow);
  }

  Future<Response> _item(
    RequestContext context, {
    required String allow,
    required Future<Map<String, Object?>?> Function() get,
    required Future<Object?> Function(Object?) put,
    required Future<bool> Function() delete,
    required String label,
  }) async {
    switch (context.request.method) {
      case HttpMethod.get:
        return _guard(() async => _resource(await get(), label));
      case HttpMethod.put:
        final body = await _body(context);
        if (body is _BodyError) return body.response;
        return _guard(() async {
          final updated = await put(body);
          if (updated is Response) return updated;
          return _resource(updated as Map<String, Object?>?, label);
        });
      case HttpMethod.delete:
        return _guard(
          () async =>
              await delete() ? _ok({'deleted': true}) : _notFound(label),
        );
      default:
        return _methodNotAllowed(allow);
    }
  }

  static Future<Object?> _body(RequestContext context) async {
    try {
      return await context.request.json();
    } on FormatException {
      return _BodyError(_bad('Invalid JSON request body.'));
    }
  }

  static Future<Response> _guard(Future<Response> Function() action) async {
    try {
      return await action();
    } on PaymentRuleException catch (error) {
      return Response.json(
        statusCode: HttpStatus.conflict,
        body: {'success': false, 'message': error.message},
      );
    } on MySQLServerException catch (error, stackTrace) {
      stderr.writeln('Payments database error: $error\n$stackTrace');
      if (error.errorCode == 1062 ||
          error.errorCode == 1451 ||
          error.errorCode == 1452) {
        return Response.json(
          statusCode: HttpStatus.conflict,
          body: {'success': false, 'message': 'Conflicting payments data.'},
        );
      }
      return Response.json(
        statusCode: HttpStatus.internalServerError,
        body: {
          'success': false,
          'message': 'Unable to process payments request.',
        },
      );
    } catch (error, stackTrace) {
      stderr.writeln('Payments request failed: $error\n$stackTrace');
      return Response.json(
        statusCode: HttpStatus.internalServerError,
        body: {
          'success': false,
          'message': 'Unable to process payments request.',
        },
      );
    }
  }

  static Response _resource(Map<String, Object?>? data, String label) =>
      data == null ? _notFound(label) : _ok(data);
  static Response _ok(Object? data) =>
      Response.json(body: {'success': true, 'data': data});
  static Response _created(Object? data) => Response.json(
    statusCode: HttpStatus.created,
    body: {'success': true, 'data': data},
  );
  static Response _bad(String message) => Response.json(
    statusCode: HttpStatus.badRequest,
    body: {'success': false, 'message': message},
  );
  static Response _notFound(String label) => Response.json(
    statusCode: HttpStatus.notFound,
    body: {'success': false, 'message': '$label not found.'},
  );
  static Response _methodNotAllowed(String allow) => Response.json(
    statusCode: HttpStatus.methodNotAllowed,
    headers: {'Allow': allow},
    body: {'success': false, 'message': 'Method not allowed.'},
  );
  static int? _id(String raw) {
    final id = int.tryParse(raw);
    return id != null && id > 0 ? id : null;
  }
}

class _BodyError {
  const _BodyError(this.response);
  final Response response;
}
