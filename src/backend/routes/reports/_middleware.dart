import 'package:backend/core/auth/auth_middleware.dart';
import 'package:backend/features/reports/report_repository.dart';
import 'package:dart_frog/dart_frog.dart';

const _corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
};

Handler middleware(Handler handler) {
  final withRepository = handler.use(
    provider<ReportRepository>((_) => const ReportRepository()),
  );
  final authenticated = authMiddleware(withRepository);
  return (context) async {
    if (context.request.method == HttpMethod.options) {
      return Response(statusCode: 204, headers: _corsHeaders);
    }
    final response = await authenticated(context);
    return response.copyWith(headers: {...response.headers, ..._corsHeaders});
  };
}
