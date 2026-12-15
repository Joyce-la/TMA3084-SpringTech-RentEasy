import 'dart:convert';

/// A validated assistant response returned to the Flutter client.
class AssistantReply {
  /// Creates a reply with its optional validated presentation layout.
  const AssistantReply({required this.reply, this.layout});

  final String reply;
  final AssistantReplyLayout? layout;

  /// Parses Gemini JSON, using readable plain text if it is malformed.
  factory AssistantReply.fromModelOutput(String output) {
    final Object? decoded;
    try {
      decoded = _decodeJson(output);
    } on FormatException {
      return AssistantReply(reply: output.trim());
    }

    if (decoded is! Map<Object?, Object?>) {
      return AssistantReply(reply: output.trim());
    }
    final replyText = _formatRinggit(
      _safeText(decoded['reply'], maxLength: 2000),
    );
    if (replyText.isEmpty) return AssistantReply(reply: output.trim());

    final layoutValue = decoded['layout'];
    final layout = layoutValue is Map<Object?, Object?>
        ? AssistantReplyLayout.tryParse(layoutValue)
        : null;
    return AssistantReply(reply: replyText, layout: layout);
  }

  /// Serializes the reply for the Flutter API response.
  Map<String, Object?> toJson() => {
    'reply': reply,
    'layout': layout?.toJson(),
  };
}

/// A card-based presentation for an assistant reply.
class AssistantReplyLayout {
  /// Creates a card layout for a response.
  const AssistantReplyLayout({
    required this.title,
    required this.intro,
    required this.icon,
    required this.cards,
  });

  final String title;
  final String intro;
  final String icon;
  final List<AssistantReplyCard> cards;

  /// Builds a layout from untrusted model output, or returns null.
  static AssistantReplyLayout? tryParse(Map<Object?, Object?> value) {
    final title = _safeText(value['title'], maxLength: 100);
    final rawCards = value['cards'];
    if (title.isEmpty || rawCards is! List) return null;

    final cards = rawCards
        .whereType<Map<Object?, Object?>>()
        .take(8)
        .map(AssistantReplyCard.tryParse)
        .whereType<AssistantReplyCard>()
        .toList(growable: false);
    const allowedIcons = {
      'sparkles',
      'car',
      'maintenance',
      'insurance',
      'warning',
      'finance',
      'report',
    };
    final iconValue = _safeText(value['icon'], maxLength: 20);
    return AssistantReplyLayout(
      title: title,
      intro: _formatRinggit(_safeText(value['intro'], maxLength: 180)),
      icon: allowedIcons.contains(iconValue) ? iconValue : 'sparkles',
      cards: cards,
    );
  }

  /// Serializes the validated layout.
  Map<String, Object?> toJson() => {
    'title': title,
    'intro': intro,
    'icon': icon,
    'cards': [for (final card in cards) card.toJson()],
  };
}

/// A single validated card in an assistant response.
class AssistantReplyCard {
  /// Creates one card item.
  const AssistantReplyCard({
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.trailing,
    required this.tone,
    required this.isMoney,
    required this.moneyAmount,
    this.entityType = 'none',
    this.entityKey = '',
  });

  final String title;
  final String subtitle;
  final String detail;
  final String trailing;
  final String tone;
  final bool isMoney;
  final double? moneyAmount;
  final String entityType;
  final String entityKey;

  /// Builds a card from untrusted model output, or returns null.
  static AssistantReplyCard? tryParse(Map<Object?, Object?> value) {
    final title = _safeText(value['title'], maxLength: 120);
    if (title.isEmpty) return null;

    const allowedTones = {'neutral', 'info', 'success', 'warning', 'error'};
    const allowedEntityTypes = {
      'none',
      'vehicle',
      'invoice',
      'payment',
      'deposit',
    };
    final toneValue = _safeText(value['tone'], maxLength: 20);
    final entityTypeValue = _safeText(value['entity_type'], maxLength: 20);
    final amountValue = value['money_amount'];
    final amount = amountValue is num && amountValue.isFinite
        ? amountValue.toDouble()
        : null;
    final isMoney = value['is_money'] == true && amount != null;
    return AssistantReplyCard(
      title: _formatRinggit(title),
      subtitle: _formatRinggit(_safeText(value['subtitle'], maxLength: 180)),
      detail: _formatRinggit(_safeText(value['detail'], maxLength: 240)),
      trailing: _formatRinggit(_safeText(value['trailing'], maxLength: 80)),
      tone: allowedTones.contains(toneValue) ? toneValue : 'neutral',
      isMoney: isMoney,
      moneyAmount: isMoney ? amount : null,
      entityType: allowedEntityTypes.contains(entityTypeValue)
          ? entityTypeValue
          : 'none',
      entityKey: _safeText(value['entity_key'], maxLength: 40),
    );
  }

  /// Serializes the validated card.
  Map<String, Object?> toJson() => {
    'title': title,
    'subtitle': subtitle,
    'detail': detail,
    'trailing': trailing,
    'tone': tone,
    'is_money': isMoney,
    'money_amount': moneyAmount ?? 0,
    'entity_type': entityType,
    'entity_key': entityKey,
  };
}

Object? _decodeJson(String text) {
  // Tolerate a model wrapping its JSON in a Markdown fence.
  final cleaned = text.trim().replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
  final unfenced = cleaned.replaceFirst(RegExp(r'\s*```$'), '');
  return jsonDecode(unfenced);
}

String _safeText(Object? value, {required int maxLength}) {
  if (value is! String) return '';
  final text = value.trim();
  return text.length <= maxLength ? text : text.substring(0, maxLength);
}

String _formatRinggit(String text) => text.replaceAllMapped(
  RegExp(r'\bRM\s*([+-]?[\d,]+(?:\.\d+)?)', caseSensitive: false),
  (match) {
    final amount = double.tryParse(match[1]!.replaceAll(',', ''));
    if (amount == null) return match[0]!;
    final fixed = amount.toStringAsFixed(2).split('.');
    final groupedInteger = fixed.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return 'RM$groupedInteger.${fixed.last}';
  },
);
