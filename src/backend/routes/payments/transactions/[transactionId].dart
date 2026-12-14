import 'package:backend/features/payments/payments_controller.dart';
import 'package:backend/features/payments/payments_service.dart';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context, String transactionId) =>
    PaymentsController(
      context.read<PaymentsService>(),
    ).paymentTransaction(context, transactionId);
