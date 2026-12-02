import 'package:backend/database/database.dart';
import 'package:backend/database/db_version_checker.dart';
import 'package:dart_frog/dart_frog.dart';

Handler middleware(Handler handler) {
  return handler.use(
    provider<DbVersionChecker>(
      (_) => const DbVersionChecker(DatabaseConnection.testConnection),
    ),
  );
}
