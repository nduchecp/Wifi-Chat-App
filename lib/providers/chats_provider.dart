import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models.dart';
import '../data/repositories/chat_repository.dart';
import '../services/p2p_network_service.dart';
import 'settings_provider.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return InMemoryChatRepository();
});

class ChatsNotifier extends StateNotifier<List<Chat>> {
  final ChatRepository _repo;
  StreamSubscription? _msgSub;

  ChatsNotifier(this._repo) : super([]) {
    _refresh();
    _msgSub = P2PNetworkService.instance.onMessageReceived.listen((msg) {
      _repo.receiveRemoteMessage(msg);
      _refresh();
    });
  }

  void _refresh() {
    state = _repo.getChats();
  }

  Chat getOrCreatePrivateChat(User user) {
    final chat = _repo.getOrCreatePrivateChat(user);
    _refresh();
    return chat;
  }

  void refreshChats() {
    _refresh();
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    super.dispose();
  }
}

final chatsProvider = StateNotifierProvider<ChatsNotifier, List<Chat>>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatsNotifier(repo);
});

class MessagesNotifier extends StateNotifier<List<Message>> {
  final ChatRepository _repo;
  final String chatId;
  final Ref _ref;
  StreamSubscription? _msgSub;

  MessagesNotifier(this._repo, this.chatId, this._ref) : super([]) {
    _load();
    _msgSub = P2PNetworkService.instance.onMessageReceived.listen((msg) {
      if (msg.chatId == chatId) {
        _load();
      }
    });
  }

  void _load() {
    state = _repo.getMessages(chatId);
  }

  Future<void> sendTextMessage({
    required String text,
    Message? replyTo,
  }) async {
    final settings = _ref.read(settingsProvider);
    final senderName = settings.displayName.isNotEmpty ? settings.displayName : 'Me';
    final p2p = P2PNetworkService.instance;
    final myUserId = p2p.selfUserId ?? (p2p.isHosting ? 'host' : 'self');
    final isHost = p2p.isHosting || settings.selectedRole == UserRole.copier;
    final senderRole = isHost ? 'Host' : 'Paster';

    // Detect link
    final isLink = text.trim().startsWith('http://') ||
        text.trim().startsWith('https://') ||
        text.trim().startsWith('www.');

    final message = await _repo.sendMessage(
      chatId: chatId,
      senderId: myUserId,
      senderName: senderName,
      senderRole: senderRole,
      content: text,
      type: isLink ? MessageType.link : MessageType.text,
      replyTo: replyTo,
    );

    // Broadcast across local network
    await p2p.sendChatMessage(message);

    // Mark as delivered (double tick)
    _repo.updateMessageStatus(message.id, DeliveryStatus.delivered);

    _load();
    _ref.read(chatsProvider.notifier).refreshChats();
  }

  Future<void> sendFileMessage({
    required String fileName,
    required int sizeBytes,
    String? localPath,
  }) async {
    final settings = _ref.read(settingsProvider);
    final senderName = settings.displayName.isNotEmpty ? settings.displayName : 'Me';
    final p2p = P2PNetworkService.instance;
    final myUserId = p2p.selfUserId ?? (p2p.isHosting ? 'host' : 'self');
    final isHost = p2p.isHosting || settings.selectedRole == UserRole.copier;
    final senderRole = isHost ? 'Host' : 'Paster';

    final attachment = FileAttachment(
      name: fileName,
      sizeBytes: sizeBytes,
      localPath: localPath,
      transferProgress: 1.0,
      isTransferring: false,
    );

    final message = await _repo.sendMessage(
      chatId: chatId,
      senderId: myUserId,
      senderName: senderName,
      senderRole: senderRole,
      content: fileName,
      type: MessageType.file,
      file: attachment,
    );

    // Broadcast across local network
    await p2p.sendChatMessage(message);

    // Mark as delivered (double tick)
    _repo.updateMessageStatus(message.id, DeliveryStatus.delivered);

    _load();
    _ref.read(chatsProvider.notifier).refreshChats();
  }

  Future<void> deleteMessage(String messageId) async {
    await _repo.deleteMessage(messageId);
    _load();
    _ref.read(chatsProvider.notifier).refreshChats();
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    super.dispose();
  }
}

final messagesFamilyProvider =
    StateNotifierProvider.family<MessagesNotifier, List<Message>, String>((ref, chatId) {
  final repo = ref.watch(chatRepositoryProvider);
  return MessagesNotifier(repo, chatId, ref);
});
