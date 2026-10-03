enum DeviceType {
  phone,
  desktop,
}

enum DeliveryStatus {
  pending,
  sent,
  delivered,
}

enum MessageType {
  text,
  link,
  file,
  deleted,
}

enum UserRole {
  copier,
  paster,
}

class User {
  final String id;
  final String name;
  final bool isOwner;
  final bool isOnline;
  final DeviceType deviceType;
  final UserRole role;
  final DateTime joinedAt;

  const User({
    required this.id,
    required this.name,
    this.isOwner = false,
    this.isOnline = true,
    required this.deviceType,
    this.role = UserRole.copier,
    required this.joinedAt,
  });

  String get initials {
    if (name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  User copyWith({
    String? id,
    String? name,
    bool? isOwner,
    bool? isOnline,
    DeviceType? deviceType,
    UserRole? role,
    DateTime? joinedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      isOwner: isOwner ?? this.isOwner,
      isOnline: isOnline ?? this.isOnline,
      deviceType: deviceType ?? this.deviceType,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'isOwner': isOwner,
    'isOnline': isOnline,
    'deviceType': deviceType.name,
    'role': role.name,
    'joinedAt': joinedAt.toIso8601String(),
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] ?? '',
    name: json['name'] ?? '',
    isOwner: json['isOwner'] ?? false,
    isOnline: json['isOnline'] ?? true,
    deviceType: json['deviceType'] == 'desktop' ? DeviceType.desktop : DeviceType.phone,
    role: json['role'] == 'paster' ? UserRole.paster : UserRole.copier,
    joinedAt: json['joinedAt'] != null ? (DateTime.tryParse(json['joinedAt']) ?? DateTime.now()) : DateTime.now(),
  );
}


class FileAttachment {
  final String name;
  final int sizeBytes;
  final String? localPath;
  final double transferProgress;
  final bool isTransferring;
  final bool isCancelled;

  const FileAttachment({
    required this.name,
    required this.sizeBytes,
    this.localPath,
    this.transferProgress = 1.0,
    this.isTransferring = false,
    this.isCancelled = false,
  });

  bool get isSmall => sizeBytes <= 1024 * 1024; // 1 MB or less

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  FileAttachment copyWith({
    String? name,
    int? sizeBytes,
    String? localPath,
    double? transferProgress,
    bool? isTransferring,
    bool? isCancelled,
  }) {
    return FileAttachment(
      name: name ?? this.name,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      localPath: localPath ?? this.localPath,
      transferProgress: transferProgress ?? this.transferProgress,
      isTransferring: isTransferring ?? this.isTransferring,
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'sizeBytes': sizeBytes,
    'localPath': localPath,
    'transferProgress': transferProgress,
    'isTransferring': isTransferring,
    'isCancelled': isCancelled,
  };

  factory FileAttachment.fromJson(Map<String, dynamic> json) => FileAttachment(
    name: json['name'] ?? '',
    sizeBytes: json['sizeBytes'] ?? 0,
    localPath: json['localPath'],
    transferProgress: (json['transferProgress'] as num?)?.toDouble() ?? 1.0,
    isTransferring: json['isTransferring'] ?? false,
    isCancelled: json['isCancelled'] ?? false,
  );
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String? senderRole;
  final MessageType type;
  final String content;
  final DateTime timestamp;
  final DeliveryStatus status;
  final Message? replyTo;
  final FileAttachment? file;
  final bool isDeleted;

  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    this.senderRole,
    required this.type,
    required this.content,
    required this.timestamp,
    required this.status,
    this.replyTo,
    this.file,
    this.isDeleted = false,
  });

  Message copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? senderRole,
    MessageType? type,
    String? content,
    DateTime? timestamp,
    DeliveryStatus? status,
    Message? replyTo,
    FileAttachment? file,
    bool? isDeleted,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      type: type ?? this.type,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      replyTo: replyTo ?? this.replyTo,
      file: file ?? this.file,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'chatId': chatId,
    'senderId': senderId,
    'senderName': senderName,
    'senderRole': senderRole,
    'type': type.name,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'status': status.name,
    'replyTo': replyTo?.toJson(),
    'file': file?.toJson(),
    'isDeleted': isDeleted,
  };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
    id: json['id'] ?? '',
    chatId: json['chatId'] ?? 'everyone',
    senderId: json['senderId'] ?? '',
    senderName: json['senderName'] ?? '',
    senderRole: json['senderRole'],
    type: MessageType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => MessageType.text,
    ),
    content: json['content'] ?? '',
    timestamp: json['timestamp'] != null ? (DateTime.tryParse(json['timestamp']) ?? DateTime.now()) : DateTime.now(),
    status: DeliveryStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => DeliveryStatus.delivered,
    ),
    replyTo: json['replyTo'] != null ? Message.fromJson(json['replyTo']) : null,
    file: json['file'] != null ? FileAttachment.fromJson(json['file']) : null,
    isDeleted: json['isDeleted'] ?? false,
  );
}

class Chat {
  final String id;
  final String title;
  final bool isGroup;
  final User? peer;
  final Message? lastMessage;
  final int unreadCount;
  final DateTime updatedAt;

  const Chat({
    required this.id,
    required this.title,
    this.isGroup = false,
    this.peer,
    this.lastMessage,
    this.unreadCount = 0,
    required this.updatedAt,
  });

  Chat copyWith({
    String? id,
    String? title,
    bool? isGroup,
    User? peer,
    Message? lastMessage,
    int? unreadCount,
    DateTime? updatedAt,
  }) {
    return Chat(
      id: id ?? this.id,
      title: title ?? this.title,
      isGroup: isGroup ?? this.isGroup,
      peer: peer ?? this.peer,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Room {
  final String id;
  final String pin;
  final String ownerId;
  final int deviceCount;
  final DateTime createdAt;
  final DateTime? endedAt;
  final int messageCount;

  const Room({
    required this.id,
    required this.pin,
    required this.ownerId,
    this.deviceCount = 1,
    required this.createdAt,
    this.endedAt,
    this.messageCount = 0,
  });

  bool get isActive => endedAt == null;

  Room copyWith({
    String? id,
    String? pin,
    String? ownerId,
    int? deviceCount,
    DateTime? createdAt,
    DateTime? endedAt,
    int? messageCount,
  }) {
    return Room(
      id: id ?? this.id,
      pin: pin ?? this.pin,
      ownerId: ownerId ?? this.ownerId,
      deviceCount: deviceCount ?? this.deviceCount,
      createdAt: createdAt ?? this.createdAt,
      endedAt: endedAt ?? this.endedAt,
      messageCount: messageCount ?? this.messageCount,
    );
  }
}
