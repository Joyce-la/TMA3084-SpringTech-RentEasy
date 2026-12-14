import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:src/providers/assistant_provider.dart';
import 'package:src/providers/deposit_provider.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/invoice_provider.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/providers/report_provider.dart';

import '../../models/chat_message.dart';
import '../../theme/rent_easy_theme.dart';
import '../fleet/vehicle_details_screen.dart';
import '../payments/deposit_screen.dart';
import '../payments/invoice_detail_screen.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  /// Call this from any screen's AI icon.
  static Future<void> open(BuildContext context) {
    return Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const AiAssistantScreen()),
    );
  }

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  static final SpeechToText _speech = SpeechToText();
  static Future<bool>? _speechInitialization;
  static _AiAssistantScreenState? _activeScreen;

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  String _textBeforeListening = '';
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _receivedSpeechResult = false;
  bool _speechErrorOccurred = false;
  bool _composerExpanded = false;

  @override
  void dispose() {
    if (identical(_activeScreen, this)) _activeScreen = null;
    if (_isListening) unawaited(_speech.stop());
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _activeScreen = this;
    unawaited(_initializeSpeech());
  }

  Future<bool> _initializeSpeech() async {
    try {
      _speechInitialization ??= _speech.initialize(
        onStatus: (status) => _activeScreen?._handleSpeechStatus(status),
        onError: (error) => _activeScreen?._handleSpeechError(error),
      );
      final available = await _speechInitialization!;
      if (mounted) setState(() => _speechAvailable = available);
      return available;
    } catch (_) {
      if (mounted) setState(() => _speechAvailable = false);
      return false;
    }
  }

  void _handleSpeechStatus(String status) {
    if (!mounted) return;
    setState(() => _isListening = status == 'listening');
    if (status == 'done' && !_receivedSpeechResult && !_speechErrorOccurred) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No words were recognized. Check the microphone and try again.',
          ),
        ),
      );
    }
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    _speechErrorOccurred = true;
    setState(() => _isListening = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Speech recognition failed (${error.errorMsg}). Check permissions and try again.',
        ),
      ),
    );
  }

  Future<void> _toggleVoiceInput() async {
    if (_speech.isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    if (!_speechAvailable && !await _initializeSpeech()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Speech recognition is unavailable on this device.'),
          ),
        );
      }
      return;
    }

    _textBeforeListening = _controller.text.trim();
    _receivedSpeechResult = false;
    _speechErrorOccurred = false;
    try {
      await _speech.listen(onResult: _onSpeechResult);
      if (mounted) setState(() => _isListening = _speech.isListening);
    } catch (_) {
      if (mounted) {
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start speech recognition.')),
        );
      }
    }
  }

  Future<void> _cancelVoiceInput() async {
    _speechErrorOccurred = true;
    await _speech.cancel();
    _controller.value = TextEditingValue(
      text: _textBeforeListening,
      selection: TextSelection.collapsed(offset: _textBeforeListening.length),
    );
    if (mounted) setState(() => _isListening = false);
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final recognizedText = result.recognizedWords.trim();
    if (recognizedText.isNotEmpty) _receivedSpeechResult = true;
    final text = recognizedText.isEmpty
        ? _textBeforeListening
        : _textBeforeListening.isEmpty
        ? recognizedText
        : '$_textBeforeListening $recognizedText';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (mounted) setState(() => _isListening = !result.finalResult);
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _controller.clear();

    final assistant = context.read<AssistantProvider>();
    final vehicles = context.read<FleetProvider>().vehicles;
    final invoices = context.read<InvoiceProvider>().invoices;
    final deposits = context.read<DepositProvider>().deposits;
    final maintenance = context.read<MaintenanceProvider>();
    final reportDashboard = context.read<ReportProvider>().dashboard;
    final future = assistant.ask(
      text,
      vehicles,
      invoices: invoices,
      deposits: deposits,
      maintenanceRecords: maintenance.records,
      maintenanceStatusFor: maintenance.statusFor,
      reportDashboard: reportDashboard,
    );
    _scrollToEnd();
    await future;
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  bool _textUsesMultipleLines(double width) {
    final text = _controller.text;
    if (text.isEmpty) return false;

    final painter = TextPainter(
      text: TextSpan(text: text, style: Theme.of(context).textTheme.bodyMedium),
      textDirection: Directionality.of(context),
    )..layout(maxWidth: width);
    return painter.computeLineMetrics().length > 1;
  }

  @override
  Widget build(BuildContext context) {
    final assistant = context.watch<AssistantProvider>();

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(assistant),
            _buildSuggestions(),
            Expanded(
              child: ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                itemCount:
                    assistant.messages.length + (assistant.thinking ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  if (index == assistant.messages.length) {
                    return _buildBubble(
                      const ChatMessage.ai(
                        'Thinking...',
                        showDisclaimer: false,
                      ),
                    );
                  }
                  return _buildBubble(assistant.messages[index]);
                },
              ),
            ),
            if (assistant.messages.length > 1) _buildDisclaimer(),
            _buildInputBar(assistant),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AssistantProvider assistant) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            style: IconButton.styleFrom(
              backgroundColor: RentEasyTheme.neutralContainer,
              foregroundColor: RentEasyTheme.ink,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'AI Assistant',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
          _buildNewChatButton(assistant),
        ],
      ),
    );
  }

  Widget _buildNewChatButton(AssistantProvider assistant) {
    final canReset = assistant.messages.length > 1 || assistant.thinking;

    return Tooltip(
      message: 'New chat',
      child: IconButton(
        onPressed: canReset
            ? () => context.read<AssistantProvider>().newChat()
            : null,
        style: IconButton.styleFrom(
          backgroundColor: RentEasyTheme.neutralContainer,
          foregroundColor: RentEasyTheme.ink,
          disabledForegroundColor: RentEasyTheme.muted,
        ),
        icon: const Icon(Icons.add_comment_outlined),
      ),
    );
  }

  Widget _buildSuggestions() {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _suggestion(
            Icons.directions_car_outlined,
            'Available vehicles today',
          ),
          _suggestion(Icons.warning_amber_rounded, 'Overdue rentals'),
          _suggestion(Icons.history, 'QAA 1234 history'),
          _suggestion(Icons.shield_outlined, 'Insurance alerts'),
          _suggestion(Icons.bar_chart_outlined, 'Financial summaries'),
          _suggestion(Icons.receipt_long_outlined, 'Show unpaid invoices'),
          _suggestion(Icons.payments_outlined, 'Outstanding payments'),
          _suggestion(Icons.account_balance_wallet_outlined, 'Deposit refunds'),
        ],
      ),
    );
  }

  Widget _suggestion(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: RentEasyTheme.neutralContainer,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: () => _send(label),
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(icon, size: 18, color: RentEasyTheme.neutralInk),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: RentEasyTheme.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBubble(ChatMessage message) {
    if (message.fromUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.7,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: RentEasyTheme.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: RentEasyTheme.onPrimary),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: RentEasyTheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'AI',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: RentEasyTheme.onPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: RentEasyTheme.surface,
              border: Border.all(color: RentEasyTheme.outline),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.text,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: RentEasyTheme.ink),
                ),
                if (message.layout case final layout?) ...[
                  const SizedBox(height: 12),
                  _buildStructuredReply(layout),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDisclaimer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            const Icon(
              Icons.info_outline,
              size: 14,
              color: RentEasyTheme.muted,
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 72,
              ),
              child: Text(
                'AI responses may be inaccurate. Verify important details.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: RentEasyTheme.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStructuredReply(AssistantReplyLayout layout) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(layout.icon, size: 17, color: RentEasyTheme.primary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                layout.title,
                style: textTheme.titleSmall?.copyWith(
                  color: RentEasyTheme.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (layout.intro case final intro?) ...[
          const SizedBox(height: 4),
          Text(
            intro,
            style: textTheme.bodySmall?.copyWith(color: RentEasyTheme.muted),
          ),
        ],
        const SizedBox(height: 10),
        if (layout.cards.isEmpty)
          Text(
            'No matching records found.',
            style: textTheme.bodySmall?.copyWith(color: RentEasyTheme.muted),
          )
        else
          ...layout.cards.map(_buildReplyCard),
      ],
    );
  }

  Widget _buildReplyCard(AssistantReplyCard card) {
    final textTheme = Theme.of(context).textTheme;
    final onTap = _replyCardAction(card);
    final detail = card.detail?.trim();
    final trailingValue = card.trailing?.trim();
    final statusDetail = detail?.replaceFirst(
      RegExp(r'^status\s*:\s*', caseSensitive: false),
      '',
    );
    final hasDuplicateStatus =
        detail != null &&
        trailingValue != null &&
        RegExp(r'^status\s*:', caseSensitive: false).hasMatch(detail) &&
        statusDetail!.toLowerCase() == trailingValue.toLowerCase();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: RentEasyTheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: RentEasyTheme.outline),
          borderRadius: BorderRadius.circular(13),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.title,
                        style: textTheme.bodySmall?.copyWith(
                          color: RentEasyTheme.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (card.subtitle case final subtitle?) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: textTheme.labelSmall?.copyWith(
                            color: RentEasyTheme.neutralInk,
                          ),
                        ),
                      ],
                      if (detail != null && !hasDuplicateStatus) ...[
                        const SizedBox(height: 3),
                        Text(
                          detail,
                          style: textTheme.labelSmall?.copyWith(
                            color: RentEasyTheme.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingValue != null || onTap != null) ...[
                  const SizedBox(width: 8),
                  if (trailingValue != null)
                    Text(
                      trailingValue,
                      textAlign: TextAlign.end,
                      style: textTheme.labelSmall?.copyWith(
                        color: card.trailingColor ?? RentEasyTheme.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (onTap != null)
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: RentEasyTheme.muted,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  VoidCallback? _replyCardAction(AssistantReplyCard card) {
    final key = _normalizedEntityKey(card.entityKey);
    if (key.isEmpty) return null;

    switch (card.entityType) {
      case 'vehicle':
        for (final vehicle in context.read<FleetProvider>().vehicles) {
          if (_normalizedEntityKey(vehicle.plateNumber) != key) continue;
          return () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => VehicleDetailsScreen(vehicle: vehicle),
            ),
          );
        }
        break;
      case 'invoice':
      case 'payment':
        for (final invoice in context.read<InvoiceProvider>().invoices) {
          if (_normalizedEntityKey(invoice.invoiceNumber) != key) continue;
          return () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => InvoiceDetailScreen(invoice: invoice),
            ),
          );
        }
        break;
      case 'deposit':
        for (final deposit in context.read<DepositProvider>().deposits) {
          if (_normalizedEntityKey(deposit.invoiceNumber) != key) continue;
          return () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  DepositScreen(initialInvoiceNumber: deposit.invoiceNumber),
            ),
          );
        }
        break;
    }
    return null;
  }

  String _normalizedEntityKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  Widget _buildInputBar(AssistantProvider assistant) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isListening) ...[
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.graphic_eq,
                    size: 16,
                    color: RentEasyTheme.error,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Listening... Tap X to stop.',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: RentEasyTheme.error),
                  ),
                ],
              ),
            ),
          ],
          Container(
            decoration: BoxDecoration(
              color: RentEasyTheme.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: RentEasyTheme.outline),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10000000),
                  blurRadius: 14,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final reservedWidth = _isListening ? 184 : 136;
                final textWidth = (constraints.maxWidth - reservedWidth)
                    .clamp(1, constraints.maxWidth)
                    .toDouble();
                final showExpandButton =
                    _composerExpanded || _textUsesMultipleLines(textWidth);

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_isListening)
                      IconButton(
                        tooltip: 'Cancel voice input',
                        style: IconButton.styleFrom(
                          backgroundColor: RentEasyTheme.neutralContainer,
                          foregroundColor: RentEasyTheme.neutralInk,
                        ),
                        icon: const Icon(Icons.close),
                        onPressed: _cancelVoiceInput,
                      ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: _composerExpanded ? 8 : 2,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          filled: false,
                          hintText: 'Ask a question...',
                          hintStyle: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: RentEasyTheme.muted),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    if (showExpandButton)
                      IconButton(
                        tooltip: _composerExpanded
                            ? 'Collapse message field'
                            : 'Expand message field',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(
                          () => _composerExpanded = !_composerExpanded,
                        ),
                        icon: Icon(
                          _composerExpanded
                              ? Icons.close_fullscreen
                              : Icons.open_in_full,
                          size: 20,
                          color: RentEasyTheme.muted,
                        ),
                      ),
                    IconButton(
                      tooltip: _isListening
                          ? 'Stop voice input and keep text'
                          : 'Start voice input',
                      style: IconButton.styleFrom(
                        backgroundColor: _isListening
                            ? RentEasyTheme.errorContainer
                            : Colors.transparent,
                        foregroundColor: _isListening
                            ? RentEasyTheme.error
                            : RentEasyTheme.muted,
                      ),
                      icon: Icon(
                        _isListening
                            ? Icons.stop_circle
                            : Icons.mic_none_outlined,
                      ),
                      onPressed: _toggleVoiceInput,
                    ),
                    IconButton(
                      tooltip: 'Send',
                      style: IconButton.styleFrom(
                        backgroundColor: RentEasyTheme.primary,
                        foregroundColor: RentEasyTheme.onPrimary,
                        disabledBackgroundColor: RentEasyTheme.neutralContainer,
                        disabledForegroundColor: RentEasyTheme.muted,
                      ),
                      icon: const Icon(Icons.arrow_upward),
                      onPressed: assistant.thinking
                          ? null
                          : () => _send(_controller.text),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
