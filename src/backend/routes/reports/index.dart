import 'dart:io';

import 'package:backend/features/reports/report_repository.dart';
import 'package:dart_frog/dart_frog.dart';

/// Returns the latest report source records from the configured MySQL database.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      headers: {'Allow': 'GET'},
      body: {'success': false, 'message': 'Method not allowed.'},
    );
  }
  try {
    final data = await context.read<ReportRepository>().snapshot();
    return Response.json(body: {'success': true, 'data': data});
  } catch (error, stackTrace) {
    stderr.writeln('GET /reports failed: $error\n$stackTrace');
    return Response.json(
      statusCode: HttpStatus.internalServerError,
      body: {'success': false, 'message': 'Unable to retrieve report data.'},
    );
  }
}
