import 'dart:io';

import 'package:backend/features/maintenance/maintenance_repository.dart';
import 'package:backend/features/maintenance/maintenance_request.dart';
import 'package:dart_frog/dart_frog.dart';

Response _error(int status, String message) => Response.json(
  statusCode: status,
  body: {'success': false, 'message': message},
);

/// Handles collection requests at `/maintenances`.
Future<Response> onRequest(RequestContext context) async {
  return switch (context.request.method) {
    HttpMethod.get => _getAll(context),
    HttpMethod.post => _create(context),
    _ => Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      headers: {'Allow': 'GET, POST'},
      body: {'success': false, 'message': 'Method not allowed.'},
    ),
  };
}

Future<Response> _getAll(RequestContext context) async {
  try {
    final records = await context.read<MaintenanceStore>().getAll();
    return Response.json(body: {'success': true, 'data': records});
  } catch (error, stackTrace) {
    stderr.writeln('GET /maintenances failed: $error\n$stackTrace');
    return _error(500, 'Unable to retrieve maintenance records.');
  }
}

Future<Response> _create(RequestContext context) async {
  final Object? body;
  try {
    body = await context.request.json();
  } on FormatException {
    return _error(400, 'Invalid JSON request body.');
  }
  final record = parseMaintenanceRequest(body);
  if (record == null) {
    return _error(
      400,
      'Provide a valid vehicle, category, service type, dates, status, cost, '
      'and workshop.',
    );
  }

  try {
    final repository = context.read<MaintenanceStore>();
    final vehicleId = record['vehicle_id']! as int;
    if (!await repository.vehicleExists(vehicleId)) {
      return _error(422, 'The selected vehicle does not exist.');
    }
    final id = await repository.create(record);
    final created = await repository.getById(id);
    if (created == null) {
      return _error(
        500,
        'The maintenance record was created but could not be retrieved.',
      );
    }
    return Response.json(
      statusCode: HttpStatus.created,
      body: {'success': true, 'data': created},
    );
  } catch (error, stackTrace) {
    stderr.writeln('POST /maintenances failed: $error\n$stackTrace');
    return _error(500, 'Unable to create the maintenance record.');
  }
}
