import 'dart:convert';
import 'dart:io';

import 'package:backend/features/maintenance/maintenance_repository.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../routes/maintenances/[maintenanceId].dart' as detail_route;
import '../../routes/maintenances/index.dart' as list_route;

class _MockRequestContext extends Mock implements RequestContext {}

class _MemoryMaintenanceStore implements MaintenanceStore {
  final Map<int, Map<String, Object?>> records = {};
  final Set<int> vehicles = {201};
  int nextId = 1;

  @override
  Future<List<Map<String, Object?>>> getAll() async =>
      records.values.map(Map<String, Object?>.from).toList();

  @override
  Future<Map<String, Object?>?> getById(int id) async {
    final record = records[id];
    return record == null ? null : Map<String, Object?>.from(record);
  }

  @override
  Future<bool> vehicleExists(int vehicleId) async =>
      vehicles.contains(vehicleId);

  @override
  Future<int> create(Map<String, Object?> maintenance) async {
    final id = nextId++;
    records[id] = {'maintenance_id': id, ...maintenance};
    return id;
  }

  @override
  Future<void> update(int id, Map<String, Object?> maintenance) async {
    records[id] = {'maintenance_id': id, ...maintenance};
  }

  @override
  Future<bool> delete(int id) async => records.remove(id) != null;
}

void main() {
  late _MockRequestContext context;
  late _MemoryMaintenanceStore store;

  setUp(() {
    context = _MockRequestContext();
    store = _MemoryMaintenanceStore();
    when(() => context.read<MaintenanceStore>()).thenReturn(store);
    registerFallbackValue(<String, Object?>{});
  });

  Request request(String method, {Map<String, Object?>? body}) => Request(
    method,
    Uri.parse('http://localhost/maintenances'),
    headers: {'content-type': 'application/json'},
    body: body == null ? '' : jsonEncode(body),
  );

  Map<String, Object?> validBody({int vehicleId = 201}) => {
    'vehicle_id': vehicleId,
    'service_category': 'repair',
    'service_type': 'Brake inspection',
    'start_date': '2026-12-10',
    'end_date': '2026-12-12',
    'completed_date': null,
    'service_status': 'scheduled',
    'cost': 250.0,
    'workshop_name': 'Central Auto Service',
    'description': '',
  };

  group('Maintenance routes', () {
    test('creates, lists, retrieves, updates, and deletes records', () async {
      when(
        () => context.request,
      ).thenReturn(request('POST', body: validBody()));
      final created = await list_route.onRequest(context);
      expect(created.statusCode, HttpStatus.created);
      final createdBody = await created.json() as Map<String, dynamic>;
      final id = (createdBody['data'] as Map)['maintenance_id'] as int;

      when(() => context.request).thenReturn(request('GET'));
      final listed = await list_route.onRequest(context);
      expect(listed.statusCode, HttpStatus.ok);
      final listedBody = await listed.json() as Map<String, dynamic>;
      expect(listedBody['data'], hasLength(1));

      when(() => context.request).thenReturn(request('GET'));
      final retrieved = await detail_route.onRequest(context, '$id');
      expect(retrieved.statusCode, HttpStatus.ok);

      final updateBody = validBody()..['service_type'] = 'Engine repair';
      when(
        () => context.request,
      ).thenReturn(request('PUT', body: updateBody));
      final updated = await detail_route.onRequest(context, '$id');
      final updatedBody = await updated.json() as Map<String, dynamic>;
      final updatedData = updatedBody['data'] as Map<String, dynamic>;
      expect(updatedData['service_type'], 'Engine repair');

      when(() => context.request).thenReturn(request('DELETE'));
      final deleted = await detail_route.onRequest(context, '$id');
      expect(deleted.statusCode, HttpStatus.ok);
      expect(store.records, isEmpty);
    });

    test(
      'rejects invalid IDs, malformed records, and unknown vehicles',
      () async {
        expect(
          (await detail_route.onRequest(context, '0')).statusCode,
          HttpStatus.badRequest,
        );

        when(
          () => context.request,
        ).thenReturn(request('POST', body: validBody(vehicleId: 999)));
        expect(
          (await list_route.onRequest(context)).statusCode,
          HttpStatus.unprocessableEntity,
        );

        when(() => context.request).thenReturn(request('POST', body: {}));
        expect(
          (await list_route.onRequest(context)).statusCode,
          HttpStatus.badRequest,
        );

        when(() => context.request).thenReturn(request('GET'));
        expect(
          (await detail_route.onRequest(context, '123')).statusCode,
          HttpStatus.notFound,
        );
      },
    );
  });
}
