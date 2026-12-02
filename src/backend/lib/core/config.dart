import 'dart:io';

/// Stores configuration values for the backend application.
class AppConfig {
  /// Gemini API key provided through the environment.
  static String get geminiApiKey =>
      Platform.environment['GEMINI_API_KEY'] ?? '';

  /// Gemini model used by the AI Assistant.
  static String get geminiModel =>
      Platform.environment['GEMINI_MODEL'] ?? 'gemini-3.8-flash';

  /// Firebase project ID used for token verification.
  static String get firebaseProjectId =>
      Platform.environment['FIREBASE_PROJECT_ID'] ?? '';

  /// Maximum number of AI requests allowed per user per day.
  static int get aiDailyLimit =>
      int.tryParse(Platform.environment['AI_DAILY_LIMIT'] ?? '') ?? 50;

  /// Enables authentication bypass for local development only.
  static bool get skipAuth =>
      Platform.environment['SKIP_AUTH']?.toLowerCase() == 'true';
}
