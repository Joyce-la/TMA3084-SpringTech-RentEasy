import 'dart:io';

import 'package:backend/features/maintenance/maintenance_repository.dart';
import 'package:backend/features/maintenance/maintenance_request.dart';
import 'package:dart_frog/dart_frog.dart';

Response _error(int status, String message) => Response.json(
  statusCode: status,
  body: {'success': false, 'message': message},
);

/// Handles requests for one record at `/maintenances/:maintenanceId`.
Future<Response> onRequest(
  RequestContext context,
  String maintenanceId,
) async {
  final id = int.tryParse(maintenanceId);
  if (id == null || id <= 0) {
    return _error(400, 'Maintenance id must be a positive integer.');
  }
  return switch (context.request.method) {
    HttpMethod.get => _getOne(context, id),
    HttpMethod.put || HttpMethod.patch => _update(context, id),
    HttpMethod.delete => _delete(context, id),
    _ => Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      headers: {'Allow': 'GET, PUT, PATCH, DELETE'},
      body: {'success': false, 'message': 'Method not allowed.'},
    ),
  };
}

Future<Response> _getOne(RequestContext context, int id) async {
  try {
    final record = await context.read<MaintenanceStore>().getById(id);
    if (record == null) return _error(404, 'Maintenance record not found.');
    return Response.json(body: {'success': true, 'data': record});
  } catch (error, stackTrace) {
    stderr.writeln('GET /maintenances/$id failed: $error\n$stackTrace');
    return _error(500, 'Unable to retrieve the maintenance record.');
  }
}

Future<Response> _update(RequestContext context, int id) async {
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
    if (await repository.getById(id) == null) {
      return _error(404, 'Maintenance record not found.');
    }
    final vehicleId = record['vehicle_id']! as int;
    if (!await repository.vehicleExists(vehicleId)) {
      return _error(422, 'The selected vehicle does not exist.');
    }
    await repository.update(id, record);
    final updated = await repository.getById(id);
    if (updated == null) return _error(404, 'Maintenance record not found.');
    return Response.json(body: {'success': true, 'data': updated});
  } catch (error, stackTrace) {
    stderr.writeln('PUT /maintenances/$id failed: $error\n$stackTrace');
    return _error(500, 'Unable to update the maintenance record.');
  }
}

Future<Response> _delete(RequestContext context, int id) async {
  try {
    final deleted = await context.read<MaintenanceStore>().delete(id);
    if (!deleted) return _error(404, 'Maintenance record not found.');
    return Response.json(
      body: {
        'success': true,
        'data': {'maintenance_id': id},
      },
    );
  } catch (error, stackTrace) {
    stderr.writeln('DELETE /maintenances/$id failed: $error\n$stackTrace');
    return _error(500, 'Unable to delete the maintenance record.');
  }
}
