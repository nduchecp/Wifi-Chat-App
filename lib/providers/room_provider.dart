import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models.dart';
import '../data/repositories/room_repository.dart';
import '../services/p2p_network_service.dart';
import 'settings_provider.dart';
import 'users_provider.dart';

final roomRepositoryProvider = Provider<RoomRepository>((ref) {
  return InMemoryRoomRepository();
});

class RoomState {
  final Room? activeRoom;
  final Room? discoveredRoom;
  final bool isOwner;
  final bool isLoading;
  final String? errorMessage;
  final List<Room> pastRooms;
  final String? hostIp;

  const RoomState({
    this.activeRoom,
    this.discoveredRoom,
    this.isOwner = false,
    this.isLoading = false,
    this.errorMessage,
    this.pastRooms = const [],
    this.hostIp,
  });

  RoomState copyWith({
    Room? activeRoom,
    bool clearActiveRoom = false,
    Room? discoveredRoom,
    bool clearDiscoveredRoom = false,
    bool? isOwner,
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
    List<Room>? pastRooms,
    String? hostIp,
  }) {
    return RoomState(
      activeRoom: clearActiveRoom ? null : (activeRoom ?? this.activeRoom),
      discoveredRoom: clearDiscoveredRoom ? null : (discoveredRoom ?? this.discoveredRoom),
      isOwner: isOwner ?? this.isOwner,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      pastRooms: pastRooms ?? this.pastRooms,
      hostIp: hostIp ?? this.hostIp,
    );
  }
}

class RoomNotifier extends StateNotifier<RoomState> {
  final RoomRepository _repo;
  final Ref _ref;
  StreamSubscription? _usersSub;

  RoomNotifier(this._repo, this._ref) : super(const RoomState());

  Future<void> discover() async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    final room = await _repo.discoverRoom();
    final past = await _repo.getPastRooms();
    state = state.copyWith(
      discoveredRoom: room,
      clearDiscoveredRoom: room == null,
      pastRooms: past,
      isLoading: false,
    );
  }

  Future<Room?> createRoom() async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    final settings = _ref.read(settingsProvider);
    final ownerName = settings.displayName.isNotEmpty ? settings.displayName : 'Owner';

    final room = await _repo.createRoom(
      ownerId: 'self',
      ownerName: ownerName,
    );

    final hostIp = await P2PNetworkService.instance.getBestLocalIp();
    await P2PNetworkService.instance.startHost(
      pin: room.pin,
      ownerName: ownerName,
      ownerId: 'host',
    );

    _usersSub?.cancel();
    _usersSub = P2PNetworkService.instance.onUsersChanged.listen((users) {
      _ref.read(usersProvider.notifier).setUsers(users);
      if (state.activeRoom != null) {
        state = state.copyWith(
          activeRoom: state.activeRoom!.copyWith(deviceCount: users.length),
        );
      }
    });

    state = state.copyWith(
      activeRoom: room,
      isOwner: true,
      isLoading: false,
      hostIp: hostIp,
    );
    return room;
  }

  Future<bool> joinRoom(String pin, {String? hostIp}) async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    final cleanPin = pin.trim();
    final settings = _ref.read(settingsProvider);
    final userName = settings.displayName.isNotEmpty ? settings.displayName : 'Guest';
    final userId = 'paster_${DateTime.now().millisecondsSinceEpoch}';

    bool p2pConnected = false;

    // 1. If explicit host IP is provided, connect directly over TCP!
    if (hostIp != null && hostIp.trim().isNotEmpty) {
      final cleanHost = hostIp.trim();
      p2pConnected = await P2PNetworkService.instance.joinByHostAndPin(
        hostIp: cleanHost,
        port: P2PNetworkService.defaultPort,
        pin: cleanPin,
        userName: userName,
        userId: userId,
        role: settings.selectedRole,
      );
    } else {
      // 2. Run multi-tier discovery (UDP Broadcast + mDNS + Hotspot Gateway + Subnet Parallel Scan)
      p2pConnected = await P2PNetworkService.instance.discoverAndJoinByPin(
        pin: cleanPin,
        userName: userName,
        userId: userId,
        role: settings.selectedRole,
      );
    }

    if (p2pConnected) {
      final joinedRoom = Room(
        id: 'room_p2p_$cleanPin',
        pin: cleanPin,
        ownerId: 'host',
        deviceCount: 2,
        createdAt: DateTime.now(),
      );

      _usersSub?.cancel();
      _usersSub = P2PNetworkService.instance.onUsersChanged.listen((users) {
        _ref.read(usersProvider.notifier).setUsers(users);
        if (state.activeRoom != null) {
          state = state.copyWith(
            activeRoom: state.activeRoom!.copyWith(deviceCount: users.length),
          );
        }
      });

      state = state.copyWith(
        activeRoom: joinedRoom,
        isOwner: false,
        isLoading: false,
      );
      return true;
    }

    // 2. Fallback to repository (for same-device mock testing)
    final room = await _repo.joinRoom(
      pin: cleanPin,
      userId: 'self',
      userName: userName,
    );

    if (room != null) {
      state = state.copyWith(
        activeRoom: room,
        isOwner: false,
        isLoading: false,
      );
      return true;
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Room PIN not found or host not reachable on this Wi-Fi/Hotspot',
      );
      return false;
    }
  }



  Future<void> leaveRoom() async {
    _usersSub?.cancel();
    await P2PNetworkService.instance.stopAll();
    await _repo.leaveRoom();
    state = state.copyWith(clearActiveRoom: true, isOwner: false);
    await discover();
  }

  Future<void> endRoom() async {
    _usersSub?.cancel();
    await P2PNetworkService.instance.stopAll();
    await _repo.endRoom();
    final past = await _repo.getPastRooms();
    state = state.copyWith(
      clearActiveRoom: true,
      isOwner: false,
      pastRooms: past,
    );
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    super.dispose();
  }
}

final roomProvider = StateNotifierProvider<RoomNotifier, RoomState>((ref) {
  final repo = ref.watch(roomRepositoryProvider);
  return RoomNotifier(repo, ref);
});
