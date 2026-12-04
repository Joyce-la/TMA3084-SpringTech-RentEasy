import 'package:backend/database/db_version_checker.dart';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context) async {
  try {
    final checkVersion = context.read<DbVersionChecker>();
    final version = await checkVersion();

    return Response.json(
      body: {
        'status': 'success',
        'message': 'MySQL connected successfully!',
        'mysql_version': version,
      },
    );
  } catch (error) {
    return Response.json(
      statusCode: 500,
      body: {
        'status': 'error',
        'message': error.toString(),
      },
    );
  }
}
