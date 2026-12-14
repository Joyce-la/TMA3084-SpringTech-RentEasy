import 'package:material_ui/material_ui.dart';

class AssistantReplyCard {
  const AssistantReplyCard({
    required this.title,
    this.subtitle,
    this.detail,
    this.trailing,
    this.trailingColor,
    this.entityType = 'none',
    this.entityKey = '',
  });

  final String title;
  final String? subtitle;
  final String? detail;
  final String? trailing;
  final Color? trailingColor;
  final String entityType;
  final String entityKey;
}

class AssistantReplyLayout {
  const AssistantReplyLayout({
    required this.title,
    required this.cards,
    this.intro,
    this.icon = Icons.auto_awesome_outlined,
  });

  final String title;
  final String? intro;
  final List<AssistantReplyCard> cards;
  final IconData icon;
}

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.fromUser,
    this.showDisclaimer = false,
    this.layout,
  });

  const ChatMessage.user(String text) : this(text: text, fromUser: true);

  const ChatMessage.ai(
    String text, {
    bool showDisclaimer = false,
    AssistantReplyLayout? layout,
  }) : this(
         text: text,
         fromUser: false,
         showDisclaimer: showDisclaimer,
         layout: layout,
       );

  final String text;
  final bool fromUser;
  final bool showDisclaimer;
  final AssistantReplyLayout? layout;
}
