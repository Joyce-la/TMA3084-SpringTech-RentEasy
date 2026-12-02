import 'dart:io';

import 'package:mysql_dart/mysql_dart.dart';

/// Manages the Railway MySQL database connection.
class DatabaseConnection {
  DatabaseConnection._();

  static MySQLConnectionPool? _pool;

  /// Returns the shared MySQL connection pool.
  static MySQLConnectionPool get pool {
    if (_pool != null) {
      return _pool!;
    }

    final environment = Platform.environment;

    final host = environment['MYSQL_HOST'];
    final port = int.tryParse(environment['MYSQL_PORT'] ?? '');
    final username = environment['MYSQL_USER'];
    final password = environment['MYSQL_PASSWORD'];
    final database = environment['MYSQL_DATABASE'];

    if (host == null ||
        port == null ||
        username == null ||
        password == null ||
        database == null) {
      throw StateError(
        'Missing required MySQL environment variables.',
      );
    }

    _pool = MySQLConnectionPool(
      host: host,
      port: port,
      userName: username,
      password: password,
      databaseName: database,
      maxConnections: 5,

      // Local connection is protected by the SSH tunnel.
      secure: false,
      allowPublicKeyRetrieval: true,
    );

    return _pool!;
  }

  /// Checks whether the database connection works.
  static Future<String> testConnection() async {
    final result = await pool.execute(
      'SELECT VERSION() AS version',
    );

    final version = result.rows.first.assoc()['version'];

    return version?.toString() ?? 'Unknown';
  }
}
