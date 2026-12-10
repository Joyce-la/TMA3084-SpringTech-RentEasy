/// Converts MySQL driver values to JSON-safe values.
Map<String, Object?> serializeDatabaseRow(Map<String, dynamic> row) => {
  for (final entry in row.entries)
    entry.key: switch (entry.value) {
      final DateTime value => value.toIso8601String(),
      final BigInt value => value.toInt(),
      _ => entry.value,
    },
};
