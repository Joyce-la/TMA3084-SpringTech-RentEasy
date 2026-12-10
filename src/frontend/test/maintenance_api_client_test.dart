import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:src/models/maintenance_record.dart';
import 'package:src/services/maintenance_api_client.dart';

Map<String, Object?> _jsonRecord({int id = 41, String status = 'scheduled'}) =>
    {
      'maintenance_id': id,
      'vehicle_id': 201,
      'service_category': 'preventiveUpkeep',
      'service_type': 'Scheduled service',
      'start_date': '2026-12-10',
      'end_date': '2026-12-12',
      'completed_date': null,
      'service_status': status,
      'cost': 250.00,
      'workshop_name': 'Central Auto Service',
      'description': 'Routine check',
      'created_at': '2026-12-09T10:00:00.000Z',
      'updated_at': '2026-12-09T10:00:00.000Z',
    };

void main() {
  group('MaintenanceApiClient', () {
    test('decodes list and dates from the backend response', () async {
      final client = MaintenanceApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/maintenances');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [_jsonRecord()],
            }),
            200,
          );
        }),
      );

      final records = await client.getAll();

      expect(records, hasLength(1));
      expect(records.single.maintenanceId, 41);
      expect(records.single.vehicleId, 201);
      expect(records.single.category, MaintenanceCategory.preventiveUpkeep);
      expect(records.single.startDate, DateTime(2026, 12, 10));
      expect(records.single.status, MaintenanceRecordStatus.scheduled);
    });

    test(
      'accepts human-readable maintenance categories from legacy rows',
      () async {
        final client = MaintenanceApiClient(
          baseUrl: 'http://localhost:8080',
          client: MockClient((request) async {
            final record = _jsonRecord()
              ..['service_category'] = 'Preventive upkeep';
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [record],
              }),
              200,
            );
          }),
        );

        final records = await client.getAll();

        expect(records.single.category, MaintenanceCategory.preventiveUpkeep);
      },
    );

    test('creates without sending an ID and parses the generated ID', () async {
      late Map<String, dynamic> body;
      final client = MaintenanceApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((request) async {
          expect(request.method, 'POST');
          body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({'success': true, 'data': _jsonRecord(id: 71)}),
            201,
          );
        }),
      );

      final created = await client.create(
        _record(0),
        serviceStatus: 'Scheduled',
      );

      expect(body.containsKey('maintenance_id'), isFalse);
      expect(body['vehicle_id'], 201);
      expect(body['service_category'], 'preventiveUpkeep');
      expect(body['service_status'], 'scheduled');
      expect(created.maintenanceId, 71);
    });

    test('updates and deletes using the existing database ID', () async {
      final client = MaintenanceApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((request) async {
          if (request.method == 'PUT') {
            expect(request.url.path, '/maintenances/41');
            return http.Response(
              jsonEncode({'success': true, 'data': _jsonRecord()}),
              200,
            );
          }
          expect(request.method, 'DELETE');
          expect(request.url.path, '/maintenances/41');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'maintenance_id': 41},
            }),
            200,
          );
        }),
      );

      final updated = await client.update(
        _record(41),
        serviceStatus: 'Scheduled',
      );
      await client.delete(updated.maintenanceId);

      expect(updated.maintenanceId, 41);
    });

    test(
      'sends the Firebase token and maps errors to safe API exceptions',
      () async {
        final client = MaintenanceApiClient(
          baseUrl: 'http://localhost:8080',
          idTokenProvider: () async => 'sample-id-token',
          client: MockClient((request) async {
            expect(request.headers['Authorization'], 'Bearer sample-id-token');
            return http.Response(
              jsonEncode({'success': false, 'message': 'Record not found.'}),
              404,
            );
          }),
        );

        await expectLater(
          client.getById(999),
          throwsA(
            isA<MaintenanceApiException>()
                .having((error) => error.statusCode, 'status', 404)
                .having(
                  (error) => error.message,
                  'message',
                  'Record not found.',
                ),
          ),
        );
      },
    );
  });
}

MaintenanceRecord _record(int id) => MaintenanceRecord(
  maintenanceId: id,
  vehicleId: 201,
  category: MaintenanceCategory.preventiveUpkeep,
  serviceType: 'Scheduled service',
  startDate: DateTime(2026, 12, 10),
  endDate: DateTime(2026, 12, 12),
  completedDate: null,
  cost: 250,
  description: 'Routine check',
  workshop: 'Central Auto Service',
  status: MaintenanceRecordStatus.scheduled,
);
