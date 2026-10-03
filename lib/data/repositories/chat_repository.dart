import 'dart:async';
import '../models.dart';

abstract class ChatRepository {
  List<Chat> getChats();
  List<Message> getMessages(String chatId);
  Future<Message> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    String? senderRole,
    required String content,
    MessageType type = MessageType.text,
    Message? replyTo,
    FileAttachment? file,
  });
  void updateMessageStatus(String messageId, DeliveryStatus status);
  Future<void> deleteMessage(String messageId);
  Chat getOrCreatePrivateChat(User user);
  void receiveRemoteMessage(Message message);
}

class InMemoryChatRepository implements ChatRepository {
  final Map<String, List<Message>> _messagesByChat = {
    'everyone': [],
  };

  final Map<String, Chat> _chats = {
    'everyone': Chat(
      id: 'everyone',
      title: 'Everyone',
      isGroup: true,
      updatedAt: DateTime.now(),
    ),
  };

  @override
  List<Chat> getChats() {
    final list = _chats.values.toList();
    list.sort((a, b) {
      if (a.id == 'everyone') return -1;
      if (b.id == 'everyone') return 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  @override
  List<Message> getMessages(String chatId) {
    return List.unmodifiable(_messagesByChat[chatId] ?? []);
  }

  @override
  Future<Message> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    String? senderRole,
    required String content,
    MessageType type = MessageType.text,
    Message? replyTo,
    FileAttachment? file,
  }) async {
    final message = Message(
      id: 'msg_${DateTime.now().microsecondsSinceEpoch}',
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      type: type,
      content: content,
      timestamp: DateTime.now(),
      status: DeliveryStatus.delivered, // Double tick for sent messages delivered to room
      replyTo: replyTo,
      file: file,
    );

    if (!_messagesByChat.containsKey(chatId)) {
      _messagesByChat[chatId] = [];
    }
    _messagesByChat[chatId]!.add(message);

    final currentChat = _chats[chatId];
    if (currentChat != null) {
      _chats[chatId] = currentChat.copyWith(
        lastMessage: message,
        updatedAt: DateTime.now(),
      );
    }

    return message;
  }

  @override
  void updateMessageStatus(String messageId, DeliveryStatus status) {
    for (final entry in _messagesByChat.entries) {
      final index = entry.value.indexWhere((m) => m.id == messageId);
      if (index != -1) {
        final old = entry.value[index];
        entry.value[index] = old.copyWith(status: status);
        break;
      }
    }
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    for (final entry in _messagesByChat.entries) {
      final index = entry.value.indexWhere((m) => m.id == messageId);
      if (index != -1) {
        final old = entry.value[index];
        entry.value[index] = old.copyWith(
          isDeleted: true,
          content: 'Message deleted',
          type: MessageType.deleted,
        );
        break;
      }
    }
  }

  @override
  Chat getOrCreatePrivateChat(User user) {
    if (_chats.containsKey(user.id)) {
      return _chats[user.id]!;
    }
    final chat = Chat(
      id: user.id,
      title: user.name,
      isGroup: false,
      peer: user,
      updatedAt: DateTime.now(),
    );
    _chats[user.id] = chat;
    _messagesByChat[user.id] = [];
    return chat;
  }

  @override
  void receiveRemoteMessage(Message message) {
    final chatId = message.chatId;
    if (!_messagesByChat.containsKey(chatId)) {
      _messagesByChat[chatId] = [];
    }
    // Avoid duplicates
    if (_messagesByChat[chatId]!.any((m) => m.id == message.id)) {
      return;
    }
    _messagesByChat[chatId]!.add(message.copyWith(status: DeliveryStatus.delivered));

    final currentChat = _chats[chatId];
    if (currentChat != null) {
      _chats[chatId] = currentChat.copyWith(
        lastMessage: message,
        unreadCount: currentChat.unreadCount + 1,
        updatedAt: DateTime.now(),
      );
    }
  }
}
