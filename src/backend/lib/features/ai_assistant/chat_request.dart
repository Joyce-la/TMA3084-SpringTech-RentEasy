import 'package:backend/features/ai_assistant/gemini_client.dart';

/// A validated chat request. Anything unexpected is dropped, not trusted.
class ChatRequest {
  /// Creates a request that has already been validated.
  const ChatRequest({
    required this.message,
    required this.history,
    required this.vehicles,
    this.reports = const {},
    this.payments = const [],
    this.deposits = const [],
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

  /// Report aggregates limited to the fields the assistant needs.
  final Map<String, Object?> reports;

  /// Invoice/payment context limited to display-safe fields.
  final List<Map<String, Object?>> payments;

  /// Deposit context limited to refund and amount fields.
  final List<Map<String, Object?>> deposits;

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
      reports: _parseReports(json['context']),
      payments: _parsePayments(json['context']),
      deposits: _parseDeposits(json['context']),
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

  static Map<String, Object?> _parseReports(Object? raw) {
    final context = raw is Map ? raw['reports'] : null;
    if (context is! Map) return const {};
    final summary = context['summary'];
    return {
      'period': _safeText(context['period'], 20),
      'summary': summary is Map
          ? {
              'total_rentals': summary['total_rentals'],
              'total_revenue': summary['total_revenue'],
              'outstanding_payments': summary['outstanding_payments'],
              'maintenance_cost': summary['maintenance_cost'],
            }
          : const {},
    };
  }

  static List<Map<String, Object?>> _parsePayments(Object? raw) {
    final list = raw is Map ? raw['payments'] : null;
    if (list is! List) return const [];
    return [
      for (final invoice in list.take(100))
        if (invoice is Map)
          {
            'invoice': _safeText(invoice['invoice'], 30),
            'plate': _safeText(invoice['plate'], 20),
            'date': _safeText(invoice['date'], 20),
            'status': _safeText(invoice['status'], 30),
            'total': invoice['total'],
            'paid': invoice['paid'],
            'balance': invoice['balance'],
          },
    ];
  }

  static List<Map<String, Object?>> _parseDeposits(Object? raw) {
    final list = raw is Map ? raw['deposits'] : null;
    if (list is! List) return const [];
    return [
      for (final deposit in list.take(100))
        if (deposit is Map)
          {
            'invoice': _safeText(deposit['invoice'], 30),
            'plate': _safeText(deposit['plate'], 20),
            'status': _safeText(deposit['status'], 30),
            'collected': deposit['collected'],
            'refund_due': _safeText(deposit['refund_due'], 20),
            'refunded': deposit['refunded'],
            'deducted': deposit['deducted'],
          },
    ];
  }

  static String _safeText(Object? value, int maxLength) {
    if (value is! String) return '';
    final text = value.trim();
    return text.length <= maxLength ? text : text.substring(0, maxLength);
  }
}
