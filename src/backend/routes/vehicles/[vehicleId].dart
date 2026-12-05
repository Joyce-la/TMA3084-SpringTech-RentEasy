import 'dart:io';

import 'package:backend/features/fleet/vehicle_repository.dart';
import 'package:backend/features/fleet/vehicle_request.dart';
import 'package:dart_frog/dart_frog.dart';

const _repository = VehicleRepository();

Future<Response> onRequest(RequestContext context, String vehicleId) async {
  final id = int.tryParse(vehicleId);
  if (id == null || id <= 0) {
    return Response.json(
      statusCode: HttpStatus.badRequest,
      body: {
        'success': false,
        'message': 'Vehicle id must be a positive integer.',
      },
    );
  }

  return switch (context.request.method) {
    HttpMethod.get => _getOne(id),
    HttpMethod.put => _update(context, id),
    HttpMethod.delete => _delete(id),
    _ => Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      headers: {'Allow': 'GET, PUT, DELETE'},
      body: {'success': false, 'message': 'Method not allowed.'},
    ),
  };
}

Future<Response> _getOne(int id) async {
  try {
    final vehicle = await _repository.getById(id);
    if (vehicle == null) return _notFound();
    return Response.json(body: {'success': true, 'data': vehicle});
  } catch (error, stackTrace) {
    stderr.writeln('GET /vehicles/$id failed: $error\n$stackTrace');
    return _serverError();
  }
}

Future<Response> _update(RequestContext context, int id) async {
  final Object? body;
  try {
    body = await context.request.json();
  } on FormatException {
    return _badRequest();
  }

  final vehicle = parseVehicleRequest(body);
  if (vehicle == null) return _badRequest();

  try {
    if (await _repository.getById(id) == null) return _notFound();
    if (await _repository.plateExists(
      vehicle['plate_no']! as String,
      exceptId: id,
    )) {
      return Response.json(
        statusCode: HttpStatus.conflict,
        body: {'success': false, 'message': 'Plate number already exists.'},
      );
    }

    await _repository.update(id, vehicle);
    final updated = await _repository.getById(id);
    return Response.json(body: {'success': true, 'data': updated});
  } catch (error, stackTrace) {
    stderr.writeln('PUT /vehicles/$id failed: $error\n$stackTrace');
    return _serverError();
  }
}

Future<Response> _delete(int id) async {
  try {
    final deleted = await _repository.delete(id);
    if (!deleted) return _notFound();
    return Response.json(
      body: {
        'success': true,
        'data': {'vehicle_id': id},
      },
    );
  } catch (error, stackTrace) {
    stderr.writeln('DELETE /vehicles/$id failed: $error\n$stackTrace');
    return _serverError();
  }
}

Response _badRequest() => Response.json(
  statusCode: HttpStatus.badRequest,
  body: {
    'success': false,
    'message':
        'Provide plate_no, model, category, a valid status, and '
        'valid optional dates.',
  },
);

Response _notFound() => Response.json(
  statusCode: HttpStatus.notFound,
  body: {'success': false, 'message': 'Vehicle not found.'},
);

Response _serverError() => Response.json(
  statusCode: HttpStatus.internalServerError,
  body: {'success': false, 'message': 'Unable to process vehicle request.'},
);
