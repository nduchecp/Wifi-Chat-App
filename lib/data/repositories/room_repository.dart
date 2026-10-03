import 'dart:math';
import '../models.dart';

abstract class RoomRepository {
  Future<Room?> discoverRoom();
  Future<Room> createRoom({required String ownerId, required String ownerName});
  Future<Room?> joinRoom({required String pin, required String userId, required String userName});
  Future<void> leaveRoom();
  Future<void> endRoom();
  Future<List<Room>> getPastRooms();
}

class InMemoryRoomRepository implements RoomRepository {
  Room? _currentRoom;
  final List<Room> _pastRooms = [];

  Room? get currentRoom => _currentRoom;

  @override
  Future<Room?> discoverRoom() async {
    // Starts with no room found
    return _currentRoom;
  }

  @override
  Future<Room> createRoom({required String ownerId, required String ownerName}) async {
    final randomPin = (1000 + Random().nextInt(9000)).toString();
    final newRoom = Room(
      id: 'room_${DateTime.now().millisecondsSinceEpoch}',
      pin: randomPin,
      ownerId: ownerId,
      deviceCount: 1,
      createdAt: DateTime.now(),
    );
    _currentRoom = newRoom;
    return newRoom;
  }

  @override
  Future<Room?> joinRoom({
    required String pin,
    required String userId,
    required String userName,
  }) async {
    if (_currentRoom != null && _currentRoom!.pin == pin) {
      _currentRoom = Room(
        id: _currentRoom!.id,
        pin: _currentRoom!.pin,
        ownerId: _currentRoom!.ownerId,
        deviceCount: _currentRoom!.deviceCount + 1,
        createdAt: _currentRoom!.createdAt,
        messageCount: _currentRoom!.messageCount,
      );
      return _currentRoom;
    }
    return null;
  }

  @override
  Future<void> leaveRoom() async {
    if (_currentRoom != null) {
      _currentRoom = null;
    }
  }

  @override
  Future<void> endRoom() async {
    if (_currentRoom != null) {
      final ended = Room(
        id: _currentRoom!.id,
        pin: _currentRoom!.pin,
        ownerId: _currentRoom!.ownerId,
        deviceCount: _currentRoom!.deviceCount,
        createdAt: _currentRoom!.createdAt,
        endedAt: DateTime.now(),
        messageCount: _currentRoom!.messageCount,
      );
      _pastRooms.insert(0, ended);
      _currentRoom = null;
    }
  }

  @override
  Future<List<Room>> getPastRooms() async {
    return List.unmodifiable(_pastRooms);
  }
}
