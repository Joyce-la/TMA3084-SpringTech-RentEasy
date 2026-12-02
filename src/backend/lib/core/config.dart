// ignore_for_file: do_not_use_environment

/// Stores configuration values for the backend application.
class AppConfig {
  /// Gemini API key provided through the environment.
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
  );

  /// Gemini model used by the AI Assistant.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  /// Firebase project ID used for token verification.
  static const String firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );

  /// Maximum number of AI requests allowed per user per day.
  static const int aiDailyLimit = int.fromEnvironment(
    'AI_DAILY_LIMIT',
    defaultValue: 50,
  );

  /// Enables authentication bypass for local development only.
  static const bool skipAuth = bool.fromEnvironment(
    'SKIP_AUTH',
  );
}
