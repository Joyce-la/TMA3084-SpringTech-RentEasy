import 'package:dotenv/dotenv.dart';

/// Stores configuration values for the backend application.
class AppConfig {
  /// Loads configuration from .env and platform environment variables.
  static final DotEnv _env = DotEnv(
    includePlatformEnvironment: true,
    quiet: true,
  )..load();

  /// Gemini API key provided through the environment.
  static String get geminiApiKey => _env['GEMINI_API_KEY'] ?? '';

  /// Gemini model used by the AI Assistant.
  static String get geminiModel =>
      _env['GEMINI_MODEL'] ?? 'gemini-3.5-flash-lite';

  /// Firebase project ID used for token verification.
  static String get firebaseProjectId => _env['FIREBASE_PROJECT_ID'] ?? '';

  /// MySQL database host.
  static String get mysqlHost => _env['MYSQL_HOST'] ?? '';

  /// MySQL database port.
  static String get mysqlPort => _env['MYSQL_PORT'] ?? '';

  /// MySQL database username.
  static String get mysqlUser => _env['MYSQL_USER'] ?? '';

  /// MySQL database password.
  static String get mysqlPassword => _env['MYSQL_PASSWORD'] ?? '';

  /// MySQL database name.
  static String get mysqlDatabase => _env['MYSQL_DATABASE'] ?? '';

  /// Firebase Admin service account file path.
  static String get googleApplicationCredentials =>
      _env['GOOGLE_APPLICATION_CREDENTIALS'] ?? '';

  /// Cloudinary product environment name.
  static String get cloudinaryCloudName => _env['CLOUDINARY_CLOUD_NAME'] ?? '';

  /// Cloudinary API key used for server-side image uploads.
  static String get cloudinaryApiKey => _env['CLOUDINARY_API_KEY'] ?? '';

  /// Cloudinary API secret; never expose this value to the Flutter client.
  static String get cloudinaryApiSecret =>
      _env['CLOUDINARY_API_SECRET'] ?? '';

  /// Maximum number of AI requests allowed per user per day.
  static int get aiDailyLimit =>
      int.tryParse(_env['AI_DAILY_LIMIT'] ?? '') ?? 50;

  /// Enables authentication bypass for local development only.
  static bool get skipAuth => shouldSkipAuth(
    appEnv: _env['APP_ENV'],
    skipAuth: _env['SKIP_AUTH'],
  );

  /// Checks whether authentication bypass is allowed.
  static bool shouldSkipAuth({
    required String? appEnv,
    required String? skipAuth,
  }) {
    return appEnv?.toLowerCase() == 'development' &&
        skipAuth?.toLowerCase() == 'true';
  }
}
