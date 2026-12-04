import 'package:backend/core/config.dart';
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

    final host = AppConfig.mysqlHost;
    final port = int.tryParse(AppConfig.mysqlPort);
    final username = AppConfig.mysqlUser;
    final password = AppConfig.mysqlPassword;
    final database = AppConfig.mysqlDatabase;

    if (host.isEmpty ||
        port == null ||
        username.isEmpty ||
        password.isEmpty ||
        database.isEmpty) {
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
