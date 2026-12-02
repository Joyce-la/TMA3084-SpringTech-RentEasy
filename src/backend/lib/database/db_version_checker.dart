/// Checks the current database version.
class DbVersionChecker {
  /// Creates a database version checker.
  const DbVersionChecker(this._check);

  /// Function used to retrieve the database version.
  final Future<String> Function() _check;

  /// Executes the database version check.
  Future<String> call() => _check();
}
