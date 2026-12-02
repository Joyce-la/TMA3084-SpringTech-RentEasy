import 'package:backend/database/database.dart';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context) async {
  try {
    final version = await DatabaseConnection.testConnection();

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
