import 'package:backend/features/ai_assistant/gemini_client.dart';

/// A validated chat request. Anything unexpected is dropped, not trusted.
class ChatRequest {
  /// Creates a request that has already been validated.
  const ChatRequest({
    required this.message,
    required this.history,
    required this.vehicles,
  });

  /// Longest question or history message accepted, in characters.
  static const maxMessageLength = 1000;

  /// Number of earlier messages kept as conversation history.
  static const maxHistory = 10;

  /// Number of vehicles kept as context.
  static const maxVehicles = 100;

  /// Number of maintenance records kept per vehicle.
  static const maxMaintenance = 20;

  /// The user's question, trimmed.
  final String message;

  /// The most recent earlier messages, oldest first.
  final List<ChatTurn> history;

  /// Vehicle data limited to the fields the assistant needs.
  final List<Map<String, Object?>> vehicles;

  /// Returns null when [json] is not a valid chat request.
  static ChatRequest? tryParse(Object? json) {
    if (json is! Map) return null;

    final message = json['message'];
    if (message is! String) return null;

    final text = message.trim();
    if (text.isEmpty || text.length > maxMessageLength) return null;

    return ChatRequest(
      message: text,
      history: _parseHistory(json['history']),
      vehicles: _parseVehicles(json['context']),
    );
  }

  /// Keeps only well-formed messages, cut to the last [maxHistory].
  static List<ChatTurn> _parseHistory(Object? raw) {
    if (raw is! List) return const [];

    final turns = <ChatTurn>[];
    for (final item in raw) {
      if (item is! Map) continue;

      final role = item['role'];
      final text = item['text'];
      if (role is! String || text is! String) continue;
      if (role != 'user' && role != 'assistant') continue;
      if (text.trim().isEmpty) continue;

      turns.add(
        ChatTurn(
          role: role,
          text: text.length > maxMessageLength
              ? text.substring(0, maxMessageLength)
              : text,
        ),
      );
    }

    return turns.length <= maxHistory
        ? turns
        : turns.sublist(turns.length - maxHistory);
  }

  /// Keeps only the fields the assistant needs. Insurance numbers and any
  /// customer data are dropped even if the app sent them, so the server does
  /// not depend on the app being well behaved.
  static List<Map<String, Object?>> _parseVehicles(Object? raw) {
    final list = raw is Map ? raw['vehicles'] : null;
    if (list is! List) return const [];

    return [
      for (final vehicle in list.take(maxVehicles))
        if (vehicle is Map)
          {
            'plate': vehicle['plate'],
            'name': vehicle['name'],
            'type': vehicle['type'],
            'status': vehicle['status'],
            'maintenance': _parseMaintenance(vehicle['maintenance']),
          },
    ];
  }

  static List<Map<String, Object?>> _parseMaintenance(Object? raw) {
    if (raw is! List) return const [];

    return [
      for (final record in raw.take(maxMaintenance))
        if (record is Map)
          {
            'service': record['service'],
            'date': record['date'],
            'cost': record['cost'],
            'workshop': record['workshop'],
          },
    ];
  }
}
