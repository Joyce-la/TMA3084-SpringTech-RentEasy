import 'package:backend/core/auth/auth_middleware.dart';
import 'package:backend/features/payments/payments_service.dart';
import 'package:backend/features/payments/payments_scheduler.dart';
import 'package:dart_frog/dart_frog.dart';

const _corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
};

Handler middleware(Handler handler) {
  PaymentsScheduler.start();
  final authenticated = handler.use(
    provider<PaymentsService>((_) => const PaymentsService()),
  );
  return (context) async {
    if (context.request.method == HttpMethod.options) {
      return Response(statusCode: 204, headers: _corsHeaders);
    }
    final response = await authMiddleware(authenticated)(context);
    return response.copyWith(headers: {...response.headers, ..._corsHeaders});
  };
}
