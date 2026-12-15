import 'package:backend/core/auth/auth_middleware.dart';
import 'package:backend/features/maintenance/maintenance_repository.dart';
import 'package:dart_frog/dart_frog.dart';

const _corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
};

Handler middleware(Handler handler) {
  final authenticated = handler.use(
    provider<MaintenanceStore>((_) => const MaintenanceRepository()),
  );
  final authenticatedHandler = authMiddleware(authenticated);
  return (context) async {
    if (context.request.method == HttpMethod.options) {
      return Response(statusCode: 204, headers: _corsHeaders);
    }
    final response = await authenticatedHandler(context);
    return response.copyWith(headers: {...response.headers, ..._corsHeaders});
  };
}
