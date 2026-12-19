import 'package:src/mock_data/database_records.dart';

/// Supplies explicit local fixtures to report tests; production has no fallback.
Map<String, List<Map<String, Object?>>> reportFixture() {
  final fixture = <String, List<Map<String, Object?>>>{
    for (final entry in mockDatabase.entries)
      entry.key: entry.value
          .map((row) => Map<String, Object?>.from(row))
          .toList(),
  };
  final userNames = {
    for (final user in fixture['User'] ?? const <Map<String, Object?>>[])
      user['userId']: user['name'],
  };
  fixture['Rental'] = (fixture['Rental'] ?? const [])
      .map(
        (rental) => {
          ...rental,
          'customerName': userNames[rental['userId']] ?? 'Test customer',
        },
      )
      .toList();
  return fixture;
}
