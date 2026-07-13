import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/chat_api_service.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMe;
  final bool showSenderName; // for group chats
  final bool isConsecutive; // same sender as previous
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.showSenderName = false,
    this.isConsecutive = false,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    if (message.type == 'system') {
      return _SystemMessage(text: message.content);
    }

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 60 : 12,
        right: isMe ? 12 : 60,
        top: isConsecutive ? 2 : 8,
      ),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showSenderName && !isMe && !isConsecutive)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text(
                message.senderDisplayName ?? message.senderUsername ?? '',
                style: const TextStyle(
                  color: Color(0xFF0095F6),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          GestureDetector(
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: message.isDeleted
                    ? const Color(0xFF1A1A1A)
                    : isMe
                        ? const Color(0xFF0095F6)
                        : const Color(0xFF1C1C1C),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMe ? 18 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 18),
                ),
              ),
              child: message.isDeleted
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.block, size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 6),
                        Text(
                          'Message deleted',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      message.content,
                      style: TextStyle(
                        color: isMe ? Colors.white : const Color(0xFFF5F5F5),
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _formatTime(message.createdAt),
                style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 11),
              ),
              if (isMe && !message.isDeleted) ...[
                const SizedBox(width: 4),
                Icon(
                  message.readBy.length > 1
                      ? Icons.done_all
                      : Icons.done,
                  size: 14,
                  color: message.readBy.length > 1
                      ? const Color(0xFF0095F6)
                      : const Color(0xFF5C5C5C),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) => DateFormat('h:mm a').format(dt);
}

class _SystemMessage extends StatelessWidget {
  final String text;

  const _SystemMessage({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            text,
            style: const TextStyle(color: Color(0xFF5C5C5C), fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
