import 'package:backend/core/auth/auth_middleware.dart';
import 'package:backend/core/config.dart';
import 'package:backend/features/ai_assistant/gemini_client.dart';
import 'package:backend/features/ai_assistant/rate_limiter.dart';
import 'package:dart_frog/dart_frog.dart';

final RateLimiter _rateLimiter = RateLimiter(
  limit: AppConfig.aiDailyLimit,
);

/// Provides authentication and AI Assistant dependencies.
Handler middleware(Handler handler) {
  final aiHandler = handler
      .use(provider<RateLimiter>((_) => _rateLimiter))
      .use(provider<GeminiClient>((_) => GeminiClient()));

  return authMiddleware(aiHandler);
}
