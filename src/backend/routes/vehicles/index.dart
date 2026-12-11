import 'dart:io';

import 'package:backend/features/fleet/vehicle_repository.dart';
import 'package:backend/features/fleet/vehicle_request.dart';
import 'package:dart_frog/dart_frog.dart';

const _repository = VehicleRepository();

Future<Response> onRequest(RequestContext context) async {
  return switch (context.request.method) {
    HttpMethod.get => _getAll(),
    HttpMethod.post => _create(context),
    _ => Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      headers: {'Allow': 'GET, POST'},
      body: {'success': false, 'message': 'Method not allowed.'},
    ),
  };
}

Future<Response> _getAll() async {
  try {
    final vehicles = await _repository.getAll();
    return Response.json(body: {'success': true, 'data': vehicles});
  } catch (error, stackTrace) {
    stderr.writeln('GET /vehicles failed: $error\n$stackTrace');
    return _serverError();
  }
}

Future<Response> _create(RequestContext context) async {
  final Object? body;
  try {
    body = await context.request.json();
  } on FormatException {
    return _badRequest();
  }

  final vehicle = parseVehicleRequest(body);
  if (vehicle == null) return _badRequest();

  try {
    if (await _repository.plateExists(vehicle['plate_no']! as String)) {
      return Response.json(
        statusCode: HttpStatus.conflict,
        body: {'success': false, 'message': 'Plate number already exists.'},
      );
    }

    final id = await _repository.create(vehicle);
    final created = await _repository.getById(id);
    return Response.json(
      statusCode: HttpStatus.created,
      body: {'success': true, 'data': created},
    );
  } catch (error, stackTrace) {
    stderr.writeln('POST /vehicles failed: $error\n$stackTrace');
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

Response _serverError() => Response.json(
  statusCode: HttpStatus.internalServerError,
  body: {'success': false, 'message': 'Unable to process vehicle request.'},
);
