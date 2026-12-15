import 'package:backend/features/maintenance/maintenance_request.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 12);

  Map<String, Object?> request({
    int vehicleId = 201,
    String category = 'repair',
    String start = '2026-12-10',
    String end = '2026-12-12',
    String? completed,
    String status = 'scheduled',
    Object cost = 250,
    String workshop = 'Central Auto Service',
    String description = 'Routine check',
  }) => {
    'vehicle_id': vehicleId,
    'service_category': category,
    'service_type': 'Brake inspection',
    'start_date': start,
    'end_date': end,
    'completed_date': completed,
    'service_status': status,
    'cost': cost,
    'workshop_name': workshop,
    'description': description,
  };

  group('parseMaintenanceRequest', () {
    test('normalizes a valid record and derives scheduled status', () {
      final parsed = parseMaintenanceRequest(request(), now: () => now);

      expect(parsed, isNotNull);
      expect(parsed!['service_status'], 'scheduled');
      expect(parsed['start_date'], '2026-12-10');
      expect(parsed['cost'], 250.0);
      expect(parsed['maintenance_id'], isNull);
    });

    test('derives overdue and in-progress statuses from dates', () {
      final overdue = parseMaintenanceRequest(
        request(start: '2026-12-01', end: '2026-12-08'),
        now: () => now,
      );
      final inProgress = parseMaintenanceRequest(
        request(start: '2026-12-08', end: '2026-12-10'),
        now: () => now,
      );

      expect(overdue?['service_status'], 'overdue');
      expect(inProgress?['service_status'], 'in_progress');
    });

    test('done records require a valid non-future completion date', () {
      expect(
        parseMaintenanceRequest(
          request(
            start: '2026-12-01',
            end: '2026-12-05',
            status: 'done',
          ),
          now: () => now,
        ),
        isNull,
      );
      expect(
        parseMaintenanceRequest(
          request(
            start: '2026-12-01',
            end: '2026-12-05',
            completed: '2026-12-08',
            status: 'done',
          ),
          now: () => now,
        )?['service_status'],
        'done',
      );
      expect(
        parseMaintenanceRequest(
          request(
            start: '2026-12-01',
            end: '2026-12-05',
            completed: '2026-12-10',
            status: 'done',
          ),
          now: () => now,
        ),
        isNull,
      );
    });

    test('insurance and road tax expiry must be after effective date', () {
      expect(
        parseMaintenanceRequest(
          request(category: 'insurance', end: '2026-12-10'),
          now: () => now,
        ),
        isNull,
      );
    });

    test('rejects unknown values, malformed dates, and missing fields', () {
      expect(
        parseMaintenanceRequest(
          request(category: 'inspection'),
          now: () => now,
        ),
        isNull,
      );
      expect(
        parseMaintenanceRequest(request(status: 'finished'), now: () => now),
        isNull,
      );
      expect(
        parseMaintenanceRequest(request(start: '2026-02-30'), now: () => now),
        isNull,
      );
      expect(
        parseMaintenanceRequest(request(vehicleId: 0), now: () => now),
        isNull,
      );
      expect(
        parseMaintenanceRequest(request(cost: -1), now: () => now),
        isNull,
      );
      expect(
        parseMaintenanceRequest(request(workshop: ''), now: () => now),
        isNull,
      );
      expect(parseMaintenanceRequest(null, now: () => now), isNull);
    });
  });
}
