import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../mock_data/assistant_replies.dart';
import '../models/chat_message.dart';
import '../models/deposit.dart';
import '../models/invoice.dart';
import '../models/maintenance_record.dart';
import '../models/report_data.dart';
import '../models/vehicle.dart';
import '../services/assistant_api_client.dart';

class AssistantProvider extends ChangeNotifier {
  AssistantProvider({
    this.replyDelay = const Duration(milliseconds: 600),
    this.apiClient,
  });

  final Duration replyDelay;
  final AssistantApiClient? apiClient;
  final List<ChatMessage> _messages = [
    const ChatMessage.ai(assistantGreeting, showDisclaimer: false),
  ];
  bool _thinking = false;
  bool _disposed = false;
  int _chatId = 0;

  List<ChatMessage> get messages => UnmodifiableListView(_messages);
  bool get thinking => _thinking;

  Future<void> ask(
    String question,
    List<VehicleData> vehicles, {
    List<InvoiceData> invoices = const [],
    List<DepositData> deposits = const [],
    List<MaintenanceRecord> maintenanceRecords = const [],
    String Function(MaintenanceRecord record)? maintenanceStatusFor,
    ReportDashboardData? reportDashboard,
  }) async {
    final text = question.trim();
    if (text.isEmpty || _thinking) return;

    final chatId = _chatId;
    final history = [
      for (final message in _messages.skip(1))
        {'role': message.fromUser ? 'user' : 'assistant', 'text': message.text},
    ];
    _messages.add(ChatMessage.user(text));
    _thinking = true;
    notifyListeners();

    String reply;
    AssistantReplyLayout? layout;
    try {
      final client = apiClient;
      if (client != null) {
        final response = await client.sendMessage(
          message: text,
          vehicles: vehicles,
          maintenanceRecords: maintenanceRecords,
          maintenanceStatusFor:
              maintenanceStatusFor ?? (record) => record.status.name,
          invoices: invoices,
          deposits: deposits,
          reportDashboard: reportDashboard,
          history: history,
        );
        reply = response.text;
        layout = response.layout;
      } else {
        if (replyDelay > Duration.zero) await Future.delayed(replyDelay);
        reply = buildAssistantReply(text, vehicles, invoices: invoices);
        layout = buildAssistantReplyLayout(text, vehicles, invoices: invoices);
      }
    } on AssistantApiException catch (error) {
      reply = error.message;
    } catch (_) {
      reply = 'Unable to get a reply right now. Please try again.';
    }
    if (_disposed || chatId != _chatId) return; // chat was reset meanwhile

    _messages.add(ChatMessage.ai(reply, layout: layout, showDisclaimer: false));
    _thinking = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    apiClient?.close();
    super.dispose();
  }

  void newChat() {
    _chatId++;
    _messages
      ..clear()
      ..add(const ChatMessage.ai(assistantGreeting, showDisclaimer: false));
    _thinking = false;
    notifyListeners();
  }
}
