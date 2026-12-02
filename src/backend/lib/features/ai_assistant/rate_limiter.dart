/// Limits how many AI requests each user can make per day.
///
/// Counts are kept in memory, so they reset when the server restarts. That is
/// acceptable for the prototype; store them in the database to make the cap
/// permanent.
class RateLimiter {
  /// Creates a limiter that allows [limit] requests per user per UTC day.
  ///
  /// [now] can be replaced in tests to simulate a new day.
  RateLimiter({required this.limit, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Maximum requests per user per day.
  final int limit;

  final DateTime Function() _now;
  final Map<String, int> _counts = {};
  String _day = '';

  /// Returns false when [uid] has used up today's quota.
  ///
  /// A request that is allowed is counted straight away.
  bool allow(String uid) {
    _resetIfNewDay();

    final used = _counts[uid] ?? 0;
    if (used >= limit) return false;

    _counts[uid] = used + 1;
    return true;
  }

  /// How many requests [uid] has left today.
  int remaining(String uid) {
    _resetIfNewDay();
    final left = limit - (_counts[uid] ?? 0);
    return left < 0 ? 0 : left;
  }

  void _resetIfNewDay() {
    final today = _now().toUtc().toIso8601String().substring(0, 10);
    if (today != _day) {
      _day = today;
      _counts.clear();
    }
  }
}
