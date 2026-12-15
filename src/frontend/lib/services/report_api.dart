import 'api_client.dart';

/// Loads the source records used by report calculations from the backend.
class ReportApi {
  /// Creates a report API using the shared authenticated HTTP client.
  const ReportApi({required this.apiClient});

  final ApiClient apiClient;

  /// Fetches a fresh report snapshot from the backend's configured database.
  Future<Map<String, List<Map<String, Object?>>>> getSnapshot() async {
    final response = await apiClient.get('/reports');
    if (response is! Map) {
      throw const ApiException('The report data response is invalid.');
    }

    const tables = ['Vehicle', 'Rental', 'Invoice', 'Payment', 'Maintenance'];
    final snapshot = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      final rows = response[table];
      if (rows is! List) {
        throw ApiException('The report data is missing $table records.');
      }
      snapshot[table] = rows
          .map((row) {
            if (row is Map<String, Object?>) return row;
            if (row is Map) return Map<String, Object?>.from(row);
            throw ApiException(
              'The report data contains an invalid $table row.',
            );
          })
          .toList(growable: false);
    }
    return snapshot;
  }
}
