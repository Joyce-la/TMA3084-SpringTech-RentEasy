import 'package:backend/features/payments/payments_controller.dart';
import 'package:backend/features/payments/payments_service.dart';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context, String reminderId) =>
    PaymentsController(
      context.read<PaymentsService>(),
    ).markReminderRead(context, reminderId);
