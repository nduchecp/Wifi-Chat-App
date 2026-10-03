import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../data/models.dart';

/// P2P Local Network Service using standard mDNS (Multicast DNS) for local discovery
/// and persistent WebSocket (TCP) for ALL note data, chat messages, and room synchronization.
class P2PNetworkService {
  static final P2PNetworkService instance = P2PNetworkService._internal();
  P2PNetworkService._internal();

  static const int tcpPort = 54321;
  static const int defaultPort = tcpPort;
  static const int mdnsPort = 5353;
  static const int udpBroadcastPort = 54322;
  static final InternetAddress mdnsAddress = InternetAddress('224.0.0.251');
  static const String mdnsServiceType = '_copypaste._tcp.local';

  // TCP WebSocket Server (Host / Copier)
  HttpServer? _tcpServer;
  RawDatagramSocket? _mdnsHostSocket;
  RawDatagramSocket? _udpBroadcastHostSocket;
  Timer? _mdnsAnnounceTimer;
  final List<WebSocket> _connectedClientSockets = [];
  final Map<WebSocket, User> _clientUsers = {};

  // TCP WebSocket Client (Joiner / Paster)
  WebSocket? _clientSocket;
  Timer? _heartbeatTimer;

  // State metadata
  bool _isHosting = false;
  bool _isConnected = false;
  String? _activePin;
  String? _activeHostIp;
  String? _selfUserId;
  String? _selfUserName;
  UserRole _selfRole = UserRole.copier;

  // Streams for Note Data, Users, Connection State
  final StreamController<Message> _messageStreamController = StreamController<Message>.broadcast();
  final StreamController<List<User>> _usersStreamController = StreamController<List<User>>.broadcast();
  final StreamController<bool> _connectionStateController = StreamController<bool>.broadcast();
  final StreamController<String> _errorController = StreamController<String>.broadcast();
  final StreamController<Map<String, dynamic>> _liveNoteStreamController = StreamController<Map<String, dynamic>>.broadcast();

  /// Stream of all note data and messages received over the WebSocket (TCP) connection
  Stream<Message> get onMessageReceived => _messageStreamController.stream;

  /// Stream of live note drafts updated in real time over the WebSocket (TCP) connection
  Stream<Map<String, dynamic>> get onLiveNoteDraft => _liveNoteStreamController.stream;

  /// Stream of connected user changes
  Stream<List<User>> get onUsersChanged => _usersStreamController.stream;

  /// Stream of connection status changes
  Stream<bool> get onConnectionChanged => _connectionStateController.stream;

  Stream<String> get onErrorOccurred => _errorController.stream;

  bool get isHosting => _isHosting;
  bool get isConnected => _isConnected;
  String? get activePin => _activePin;
  String? get activeHostIp => _activeHostIp;
  String? get selfUserId => _selfUserId;
  String? get selfUserName => _selfUserName;
  UserRole get selfRole => _selfRole;

  /// Resolve best local IPv4 address (Wi-Fi or Hotspot interface)
  Future<String> getBestLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );

      // 1. Hotspot interfaces (ap0, softap, swlan, rndis)
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.contains('ap') || name.contains('softap') || name.contains('swlan') || name.contains('rndis')) {
          for (final addr in iface.addresses) {
            if (!addr.isLoopback) return addr.address;
          }
        }
      }

      // 2. Standard Wi-Fi interfaces (wlan, wifi, eth)
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.contains('wlan') || name.contains('wifi') || name.contains('eth') || name.contains('wi-fi')) {
          for (final addr in iface.addresses) {
            if (!addr.isLoopback) return addr.address;
          }
        }
      }

      // 3. Any non-loopback address
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (e) {
      debugPrint('[P2P] Error finding local IP: $e');
    }
    return '192.168.43.1'; // Standard default Android hotspot IP
  }

  /// Resolve all active IPv4 subnet prefixes (e.g. ['192.168.1', '192.168.0', '192.168.43'])
  Future<List<String>> getAllLocalSubnetBases() async {
    final subnets = <String>{};
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            final parts = addr.address.split('.');
            if (parts.length == 4) {
              subnets.add('${parts[0]}.${parts[1]}.${parts[2]}');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[P2P] Error finding local subnets: $e');
    }

    // Always include common mobile hotspot and standard Wi-Fi router subnets
    subnets.add('192.168.43'); // Android Hotspot default
    subnets.add('172.20.10');  // iOS Hotspot default
    subnets.add('192.168.137'); // Windows Hotspot default
    subnets.add('192.168.1');   // Common router default
    subnets.add('192.168.0');   // Common router default

    return subnets.toList();
  }

  // =========================================================================
  // HOST MODE: TCP WebSocket Server + mDNS Responder
  // =========================================================================

  Future<bool> startHost({
    required String pin,
    required String ownerName,
    required String ownerId,
  }) async {
    await stopAll();

    _activePin = pin;
    _selfUserId = ownerId;
    _selfUserName = ownerName;
    _selfRole = UserRole.copier;
    _isHosting = true;
    _activeHostIp = await getBestLocalIp();

    try {
      // 1. Start TCP WebSocket Server on port 54321 for ALL note data
      _tcpServer = await HttpServer.bind(
        InternetAddress.anyIPv4,
        tcpPort,
        shared: true,
      );
      debugPrint('[P2P Host TCP] WebSocket server listening on $_activeHostIp:$tcpPort (PIN: $pin)');

      _tcpServer!.listen((HttpRequest request) async {
        if (request.uri.path == '/ws') {
          if (WebSocketTransformer.isUpgradeRequest(request)) {
            final ws = await WebSocketTransformer.upgrade(request);
            _handleHostClientWebSocket(ws);
          } else {
            request.response.statusCode = HttpStatus.badRequest;
            await request.response.close();
          }
        } else if (request.uri.path == '/info') {
          // HTTP probe endpoint for instant hotspot verification
          final jsonStr = jsonEncode({
            'service': 'copypaste',
            'protocol': 'websocket_tcp',
            'pin': _activePin,
            'hostName': _selfUserName,
            'ip': _activeHostIp,
            'port': tcpPort,
            'deviceCount': _connectedClientSockets.length + 1,
          });
          request.response
            ..headers.contentType = ContentType.json
            ..write(jsonStr);
          await request.response.close();
        } else {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
        }
      });

      // 2. Start mDNS (Multicast DNS) Service Announcement (RFC 6762)
      try {
        _mdnsHostSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          mdnsPort,
          reuseAddress: true,
          reusePort: true,
        );
        _mdnsHostSocket!.multicastLoopback = true;
        _mdnsHostSocket!.joinMulticast(mdnsAddress);

        _mdnsHostSocket!.listen((RawSocketEvent event) {
          if (event == RawSocketEvent.read) {
            final dg = _mdnsHostSocket!.receive();
            if (dg != null) {
              _handleMdnsQuery(dg);
            }
          }
        });
        debugPrint('[P2P Host mDNS] Joined multicast 224.0.0.251:$mdnsPort for $mdnsServiceType');

        // Announce immediately and every 2.5s for zero-config mDNS discovery
        _announceMdns();
        _mdnsAnnounceTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
          _announceMdns();
        });
      } catch (mdnsError) {
        debugPrint('[P2P Host mDNS] Multicast socket warning: $mdnsError');
      }

      // 3. Start UDP Broadcast Responder (port 54322) - immune to multicast blocks
      try {
        _udpBroadcastHostSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          udpBroadcastPort,
          reuseAddress: true,
          reusePort: true,
        );
        _udpBroadcastHostSocket!.broadcastEnabled = true;
        _udpBroadcastHostSocket!.listen((RawSocketEvent event) {
          if (event == RawSocketEvent.read) {
            final dg = _udpBroadcastHostSocket!.receive();
            if (dg != null) {
              _handleHostUdpBroadcast(dg);
            }
          }
        });
        debugPrint('[P2P Host UDP] Listening for broadcast queries on port $udpBroadcastPort');
      } catch (udpError) {
        debugPrint('[P2P Host UDP] Broadcast socket warning: $udpError');
      }

      _isConnected = true;
      _connectionStateController.add(true);
      _notifyUsersList();
      return true;
    } catch (e) {
      debugPrint('[P2P Host] Start failed: $e');
      _errorController.add('Failed to start host: $e');
      await stopAll();
      return false;
    }
  }

  void _announceMdns() {
    if (!_isHosting) return;
    try {
      if (_mdnsHostSocket != null) {
        final response = _buildMdnsResponse(
          serviceType: mdnsServiceType,
          pin: _activePin ?? '',
          hostName: _selfUserName ?? 'Host',
          ip: _activeHostIp ?? '192.168.43.1',
          port: tcpPort,
        );
        _mdnsHostSocket?.send(response, mdnsAddress, mdnsPort);
      }
    } catch (e) {
      debugPrint('[P2P Host mDNS] Periodic announce error: $e');
    }

    // Also broadcast UDP announcement across 255.255.255.255 and local subnet
    _broadcastUdpAnnouncement();
  }

  void _broadcastUdpAnnouncement() {
    if (_udpBroadcastHostSocket == null || !_isHosting) return;
    try {
      final announce = jsonEncode({
        'service': 'copypaste',
        'action': 'HOST_ANNOUNCE',
        'pin': _activePin,
        'hostName': _selfUserName,
        'ip': _activeHostIp,
        'port': tcpPort,
      });
      final bytes = utf8.encode(announce);
      _udpBroadcastHostSocket?.send(bytes, InternetAddress('255.255.255.255'), udpBroadcastPort);

      if (_activeHostIp != null) {
        final parts = _activeHostIp!.split('.');
        if (parts.length == 4) {
          final sub = '${parts[0]}.${parts[1]}.${parts[2]}';
          _udpBroadcastHostSocket?.send(bytes, InternetAddress('$sub.255'), udpBroadcastPort);
        }
      }
    } catch (_) {}
  }

  void _handleHostUdpBroadcast(Datagram dg) {
    try {
      final text = utf8.decode(dg.data, allowMalformed: true);
      final map = jsonDecode(text) as Map<String, dynamic>;
      if (map['service'] == 'copypaste' && map['action'] == 'DISCOVER') {
        final requestedPin = map['pin']?.toString().trim();
        if (requestedPin == null || requestedPin.isEmpty || requestedPin == _activePin) {
          final reply = jsonEncode({
            'service': 'copypaste',
            'action': 'HOST_ANNOUNCE',
            'pin': _activePin,
            'hostName': _selfUserName,
            'ip': _activeHostIp,
            'port': tcpPort,
          });
          _udpBroadcastHostSocket?.send(utf8.encode(reply), dg.address, dg.port);
        }
      }
    } catch (_) {}
  }

  void _handleMdnsQuery(Datagram dg) {
    try {
      final data = dg.data;
      if (data.length < 12) return;

      // Check if packet contains our service query string
      final raw = utf8.decode(data, allowMalformed: true);
      if (raw.contains('_copypaste') || raw.contains('copypaste')) {
        // Build standard mDNS response packet containing PTR, TXT and A records
        final response = _buildMdnsResponse(
          serviceType: mdnsServiceType,
          pin: _activePin ?? '',
          hostName: _selfUserName ?? 'Host',
          ip: _activeHostIp ?? '192.168.43.1',
          port: tcpPort,
        );
        // Multicast to 224.0.0.251:5353 (RFC 6762)
        _mdnsHostSocket?.send(response, mdnsAddress, mdnsPort);
        // Also send unicast response directly to querier
        try {
          _mdnsHostSocket?.send(response, dg.address, dg.port);
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('[P2P Host mDNS] Query handling error: $e');
    }
  }

  Uint8List _buildMdnsResponse({
    required String serviceType,
    required String pin,
    required String hostName,
    required String ip,
    required int port,
  }) {
    final bb = BytesBuilder();
    // DNS Header: ID 0, Flags 0x8400 (Authoritative response), Questions 0, Answers 1, Authority 0, Additional 2
    bb.add([0x00, 0x00, 0x84, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x02]);

    // Answer 1: PTR Record
    _encodeDnsName(bb, serviceType);
    bb.add([0x00, 0x0c]); // TYPE PTR
    bb.add([0x80, 0x01]); // CLASS IN (Cache flush true)
    bb.add([0x00, 0x00, 0x00, 0x78]); // TTL 120s

    final instanceName = '$hostName.$serviceType';
    final instanceBytesBuilder = BytesBuilder();
    _encodeDnsName(instanceBytesBuilder, instanceName);
    final instanceBytes = instanceBytesBuilder.toBytes();
    bb.add([instanceBytes.length >> 8, instanceBytes.length & 0xFF]);
    bb.add(instanceBytes);

    // Additional Record 1: TXT Record with PIN, IP, Port
    _encodeDnsName(bb, instanceName);
    bb.add([0x00, 0x10]); // TYPE TXT
    bb.add([0x80, 0x01]); // CLASS IN
    bb.add([0x00, 0x00, 0x00, 0x78]); // TTL 120s

    final txtEntries = [
      'pin=$pin',
      'host=$ip',
      'port=$port',
      'name=$hostName',
    ];
    final txtBytesBuilder = BytesBuilder();
    for (final entry in txtEntries) {
      final entryBytes = utf8.encode(entry);
      txtBytesBuilder.addByte(entryBytes.length);
      txtBytesBuilder.add(entryBytes);
    }
    final txtBytes = txtBytesBuilder.toBytes();
    bb.add([txtBytes.length >> 8, txtBytes.length & 0xFF]);
    bb.add(txtBytes);

    // Additional Record 2: A Record (IPv4)
    final hostLocalName = '$hostName.local';
    _encodeDnsName(bb, hostLocalName);
    bb.add([0x00, 0x01]); // TYPE A
    bb.add([0x80, 0x01]); // CLASS IN
    bb.add([0x00, 0x00, 0x00, 0x78]); // TTL 120s
    bb.add([0x00, 0x04]); // RDLENGTH 4
    final ipOctets = ip.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    while (ipOctets.length < 4) {
      ipOctets.add(0);
    }
    bb.add(ipOctets.take(4).toList());

    return bb.toBytes();
  }

  void _encodeDnsName(BytesBuilder bb, String name) {
    for (final part in name.split('.')) {
      if (part.isEmpty) continue;
      final bytes = utf8.encode(part);
      bb.addByte(bytes.length);
      bb.add(bytes);
    }
    bb.addByte(0x00);
  }

  void _handleHostClientWebSocket(WebSocket ws) {
    _connectedClientSockets.add(ws);
    debugPrint('[P2P Host TCP] Client connected over WebSocket TCP (${ws.hashCode})');

    ws.listen(
      (data) {
        _handleHostIncomingWebSocketData(ws, data);
      },
      onDone: () {
        debugPrint('[P2P Host TCP] Client disconnected: ${ws.hashCode}');
        _connectedClientSockets.remove(ws);
        _clientUsers.remove(ws);
        _notifyUsersList();
      },
      onError: (err) {
        debugPrint('[P2P Host TCP] Client socket error: $err');
        _connectedClientSockets.remove(ws);
        _clientUsers.remove(ws);
        _notifyUsersList();
      },
    );
  }

  void _handleHostIncomingWebSocketData(WebSocket ws, dynamic data) {
    try {
      final text = data is String ? data : utf8.decode(data as List<int>);
      final map = jsonDecode(text) as Map<String, dynamic>;
      final action = map['action'] as String?;

      if (action == 'JOIN_REQUEST') {
        final pin = map['pin'] as String?;
        if (pin == _activePin) {
          final user = User(
            id: map['userId'] ?? 'user_${ws.hashCode}',
            name: map['userName'] ?? 'Paster',
            deviceType: map['deviceType'] == 'desktop' ? DeviceType.desktop : DeviceType.phone,
            isOnline: true,
            role: map['role'] == 'copier' ? UserRole.copier : UserRole.paster,
            joinedAt: DateTime.now(),
          );
          _clientUsers[ws] = user;

          // Handshake Accepted over WebSocket TCP
          ws.add(jsonEncode({
            'action': 'JOIN_RESPONSE',
            'status': 'ACCEPTED',
            'pin': _activePin,
            'hostName': _selfUserName,
            'members': _getAllConnectedUsers().map((u) => u.toJson()).toList(),
          }));

          _notifyUsersList();
          // Broadcast membership update to all connected WebSocket clients
          _broadcastToClients({
            'action': 'USER_JOINED',
            'user': user.toJson(),
            'members': _getAllConnectedUsers().map((u) => u.toJson()).toList(),
          }, exclude: ws);
        } else {
          ws.add(jsonEncode({
            'action': 'JOIN_RESPONSE',
            'status': 'REJECTED',
            'reason': 'Invalid room PIN',
          }));
        }
      } else if (action == 'NOTE_MESSAGE' || action == 'CHAT_MESSAGE') {
        // ALL NOTE DATA travels over this WebSocket (TCP) channel
        final messageMap = map['message'] as Map<String, dynamic>;
        final message = Message.fromJson(messageMap);

        // Emit locally for Host
        _messageStreamController.add(message);

        // Forward and broadcast to all other connected WebSocket TCP clients
        _broadcastToClients({
          'action': 'NOTE_MESSAGE',
          'message': message.toJson(),
        }, exclude: ws);
      } else if (action == 'LIVE_NOTE_DRAFT') {
        // Live streaming of notes typed by Pasters in real-time
        _liveNoteStreamController.add(map);
        _broadcastToClients(map, exclude: ws);
      }
    } catch (e) {
      debugPrint('[P2P Host TCP] WebSocket message parse error: $e');
    }
  }

  void _broadcastToClients(Map<String, dynamic> data, {WebSocket? exclude}) {
    final payload = jsonEncode(data);
    for (final client in List<WebSocket>.from(_connectedClientSockets)) {
      if (client != exclude) {
        try {
          client.add(payload);
        } catch (_) {}
      }
    }
  }

  List<User> _getAllConnectedUsers() {
    final list = <User>[];
    list.add(User(
      id: _selfUserId ?? 'host',
      name: _selfUserName ?? 'Host',
      deviceType: Platform.isAndroid ? DeviceType.phone : DeviceType.desktop,
      isOnline: true,
      role: UserRole.copier,
      joinedAt: DateTime.now(),
    ));
    list.addAll(_clientUsers.values);
    return list;
  }

  void _notifyUsersList() {
    _usersStreamController.add(_getAllConnectedUsers());
  }

  // =========================================================================
  // CLIENT MODE: mDNS Discovery & WebSocket (TCP) Connection
  // =========================================================================

  /// Connect directly to host over WebSocket (TCP) via IP & PIN
  Future<bool> joinByHostAndPin({
    required String hostIp,
    required int port,
    required String pin,
    required String userName,
    required String userId,
    required UserRole role,
  }) async {
    await stopAll();

    _selfUserId = userId;
    _selfUserName = userName;
    _selfRole = role;
    _activePin = pin;
    _activeHostIp = hostIp;

    try {
      final wsUrl = 'ws://$hostIp:$port/ws';
      debugPrint('[P2P Client TCP] Connecting to WebSocket (TCP) at $wsUrl with PIN: $pin');

      final ws = await WebSocket.connect(wsUrl).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw TimeoutException('WebSocket TCP connection timed out to $wsUrl'),
      );
      _clientSocket = ws;

      final completer = Completer<bool>();

      ws.listen(
        (data) {
          _handleClientIncomingWebSocketData(data, completer);
        },
        onDone: () {
          debugPrint('[P2P Client TCP] WebSocket connection closed by remote host');
          _isConnected = false;
          _connectionStateController.add(false);
          if (!completer.isCompleted) completer.complete(false);
        },
        onError: (err) {
          debugPrint('[P2P Client TCP] WebSocket error: $err');
          _isConnected = false;
          _connectionStateController.add(false);
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      // Send Join Handshake over WebSocket (TCP)
      ws.add(jsonEncode({
        'action': 'JOIN_REQUEST',
        'pin': pin.trim(),
        'userId': userId,
        'userName': userName,
        'role': role == UserRole.copier ? 'copier' : 'paster',
        'deviceType': Platform.isAndroid ? 'phone' : 'desktop',
      }));

      final success = await completer.future.timeout(
        const Duration(seconds: 4),
        onTimeout: () => false,
      );

      if (success) {
        _isConnected = true;
        _connectionStateController.add(true);
        debugPrint('[P2P Client TCP] Successfully connected over WebSocket (TCP)');
        return true;
      } else {
        await stopAll();
        return false;
      }
    } catch (e) {
      debugPrint('[P2P Client TCP] Join failed: $e');
      _errorController.add('Failed to connect via WebSocket (TCP): $e');
      await stopAll();
      return false;
    }
  }

  /// Multi-Tier Local Discovery: UDP Broadcast + mDNS + Hotspot Gateways + Smart Parallel Subnet TCP Scan
  Future<bool> discoverAndJoinByPin({
    required String pin,
    required String userName,
    required String userId,
    required UserRole role,
  }) async {
    final cleanPin = pin.trim();
    debugPrint('[P2P Discovery] Starting multi-tier discovery for PIN: $cleanPin');

    final completer = Completer<String?>();
    void completeWithIp(String ip) {
      if (!completer.isCompleted) {
        debugPrint('[P2P Discovery] Resolved Host at $ip for PIN: $cleanPin');
        completer.complete(ip);
      }
    }

    // 1. Probe known Hotspot Gateways and Subnet Router in parallel
    _probeKnownGateways(cleanPin).then((ip) {
      if (ip != null) completeWithIp(ip);
    });

    // 2. Start UDP Broadcast Discovery (port 54322) - immune to multicast blocks
    _discoverViaUdpBroadcast(cleanPin).then((ip) {
      if (ip != null) completeWithIp(ip);
    });

    // 3. Start mDNS Multicast Discovery (224.0.0.251:5353)
    _discoverViaMdns(cleanPin).then((ip) {
      if (ip != null) completeWithIp(ip);
    });

    // 4. Start Smart Subnet Parallel TCP Scan (closest neighbor IPs first - bulletproof guarantee)
    _scanSubnetParallel(cleanPin, completer);

    // Wait up to 5 seconds for ANY tier to find the host
    final hostIp = await completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    );

    if (hostIp != null) {
      return joinByHostAndPin(
        hostIp: hostIp,
        port: tcpPort,
        pin: cleanPin,
        userName: userName,
        userId: userId,
        role: role,
      );
    }

    debugPrint('[P2P Discovery] No host found matching PIN: $cleanPin');
    return false;
  }

  Future<String?> _probeKnownGateways(String cleanPin) async {
    final subnets = await getAllLocalSubnetBases();
    final gatewayIps = <String>{
      '192.168.43.1',  // Android Hotspot Host
      '172.20.10.1',   // iOS Hotspot Host
      '192.168.137.1', // Windows Hotspot Host
    };
    for (final sub in subnets) {
      gatewayIps.add('$sub.1');
    }

    final completer = Completer<String?>();
    await Future.wait(gatewayIps.map((ip) async {
      if (completer.isCompleted) return;
      try {
        final info = await _probeHostTcp(ip, tcpPort, cleanPin);
        if (info != null && !completer.isCompleted) {
          debugPrint('[P2P Hotspot Gateway] Found host at $ip for PIN: $cleanPin');
          completer.complete(ip);
        }
      } catch (_) {}
    }));

    return completer.isCompleted ? completer.future : null;
  }

  Future<String?> _discoverViaUdpBroadcast(String cleanPin) async {
    try {
      final socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
        reusePort: true,
      );
      socket.broadcastEnabled = true;

      final completer = Completer<String?>();
      socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = socket.receive();
          if (dg != null) {
            try {
              final text = utf8.decode(dg.data, allowMalformed: true);
              final map = jsonDecode(text) as Map<String, dynamic>;
              if (map['service'] == 'copypaste' && map['pin']?.toString().trim() == cleanPin) {
                final ip = map['ip']?.toString() ?? dg.address.address;
                if (!completer.isCompleted) {
                  completer.complete(ip);
                }
              }
            } catch (_) {}
          }
        }
      });

      final query = jsonEncode({
        'service': 'copypaste',
        'action': 'DISCOVER',
        'pin': cleanPin,
      });
      final queryBytes = utf8.encode(query);

      final subnets = await getAllLocalSubnetBases();
      void sendBroadcasts() {
        try {
          socket.send(queryBytes, InternetAddress('255.255.255.255'), udpBroadcastPort);
          for (final sub in subnets) {
            try {
              socket.send(queryBytes, InternetAddress('$sub.255'), udpBroadcastPort);
            } catch (_) {}
          }
        } catch (_) {}
      }

      sendBroadcasts();
      final timer = Timer.periodic(const Duration(milliseconds: 300), (t) {
        if (t.tick >= 4 || completer.isCompleted) {
          t.cancel();
        } else {
          sendBroadcasts();
        }
      });

      final hostIp = await completer.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );

      timer.cancel();
      socket.close();
      return hostIp;
    } catch (e) {
      debugPrint('[P2P Discovery UDP] Broadcast query error: $e');
      return null;
    }
  }

  Future<String?> _discoverViaMdns(String cleanPin) async {
    try {
      final mdnsClientSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
        reusePort: true,
      );
      mdnsClientSocket.multicastLoopback = true;
      mdnsClientSocket.joinMulticast(mdnsAddress);

      final completer = Completer<String?>();

      mdnsClientSocket.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = mdnsClientSocket.receive();
          if (dg != null) {
            final raw = utf8.decode(dg.data, allowMalformed: true);
            if (raw.contains('pin=$cleanPin')) {
              String? hostIp;
              final hostMatch = RegExp(r'host=([0-9.]+)').firstMatch(raw);
              if (hostMatch != null) {
                hostIp = hostMatch.group(1);
              }
              hostIp ??= dg.address.address;

              if (!completer.isCompleted) {
                completer.complete(hostIp);
              }
            }
          }
        }
      });

      final queryPacket = _buildMdnsQuery(mdnsServiceType);
      mdnsClientSocket.send(queryPacket, mdnsAddress, mdnsPort);

      final retransmitTimer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
        if (timer.tick >= 3 || completer.isCompleted) {
          timer.cancel();
        } else {
          try {
            mdnsClientSocket.send(queryPacket, mdnsAddress, mdnsPort);
          } catch (_) {}
        }
      });

      final hostIp = await completer.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );

      retransmitTimer.cancel();
      mdnsClientSocket.close();
      return hostIp;
    } catch (e) {
      debugPrint('[P2P Discovery mDNS] Query error: $e');
      return null;
    }
  }

  Future<void> _scanSubnetParallel(
    String cleanPin,
    Completer<String?> completer,
  ) async {
    if (completer.isCompleted) return;

    final subnets = await getAllLocalSubnetBases();
    final myIp = await getBestLocalIp();
    int myLastOctet = 1;
    final parts = myIp.split('.');
    if (parts.length == 4) {
      myLastOctet = int.tryParse(parts[3]) ?? 1;
    }

    for (final subnetBase in subnets) {
      if (completer.isCompleted) break;

      // Prioritize neighbor IPs closest to own IP first
      final orderedIps = <String>[];
      for (int delta = 1; delta <= 254; delta++) {
        final up = myLastOctet + delta;
        final down = myLastOctet - delta;
        if (up >= 1 && up <= 254) orderedIps.add('$subnetBase.$up');
        if (down >= 1 && down <= 254) orderedIps.add('$subnetBase.$down');
      }

      const batchSize = 40;
      for (int i = 0; i < orderedIps.length; i += batchSize) {
        if (completer.isCompleted) break;
        final end = (i + batchSize < orderedIps.length) ? i + batchSize : orderedIps.length;
        final batch = orderedIps.sublist(i, end);

        await Future.wait(batch.map((targetIp) async {
          if (completer.isCompleted) return;
          try {
            final socket = await Socket.connect(
              targetIp,
              tcpPort,
              timeout: const Duration(milliseconds: 350),
            );
            socket.destroy();
            // Port 54321 is open, query /info HTTP probe
            final info = await _probeHostTcp(targetIp, tcpPort, cleanPin);
            if (info != null && !completer.isCompleted) {
              debugPrint('[P2P TCP Scan] Host found at $targetIp with matching PIN: $cleanPin');
              completer.complete(targetIp);
            }
          } catch (_) {}
        }));
      }
    }
  }

  Uint8List _buildMdnsQuery(String serviceType) {
    final bb = BytesBuilder();
    // DNS Header: ID 0, Flags 0x0000 (Query), Questions 1, Answers 0, Authority 0, Additional 0
    bb.add([0x00, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]);
    _encodeDnsName(bb, serviceType);
    bb.add([0x00, 0x0c]); // TYPE PTR
    bb.add([0x00, 0x01]); // CLASS IN
    return bb.toBytes();
  }

  Future<Map<String, dynamic>?> _probeHostTcp(String ip, int port, String expectedPin) async {
    final client = HttpClient()..connectionTimeout = const Duration(milliseconds: 650);
    try {
      final uri = Uri.parse('http://$ip:$port/info');
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(const Duration(milliseconds: 650));
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final map = jsonDecode(body) as Map<String, dynamic>;
        if (map['pin'] == expectedPin) {
          return map;
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return null;
  }

  void _handleClientIncomingWebSocketData(dynamic data, Completer<bool> handshakeCompleter) {
    try {
      final text = data is String ? data : utf8.decode(data as List<int>);
      final map = jsonDecode(text) as Map<String, dynamic>;
      final action = map['action'] as String?;

      if (action == 'JOIN_RESPONSE') {
        final status = map['status'] as String?;
        if (status == 'ACCEPTED') {
          if (!handshakeCompleter.isCompleted) {
            handshakeCompleter.complete(true);
          }
          if (map['members'] != null) {
            final list = (map['members'] as List)
                .map((e) => User.fromJson(e as Map<String, dynamic>))
                .toList();
            _usersStreamController.add(list);
          }
        } else {
          if (!handshakeCompleter.isCompleted) {
            handshakeCompleter.complete(false);
          }
        }
      } else if (action == 'USER_JOINED' || action == 'USER_LEFT') {
        if (map['members'] != null) {
          final list = (map['members'] as List)
              .map((e) => User.fromJson(e as Map<String, dynamic>))
              .toList();
          _usersStreamController.add(list);
        }
      } else if (action == 'NOTE_MESSAGE' || action == 'CHAT_MESSAGE') {
        // ALL note data received directly from WebSocket (TCP)
        final messageMap = map['message'] as Map<String, dynamic>;
        final message = Message.fromJson(messageMap);
        _messageStreamController.add(message);
      } else if (action == 'LIVE_NOTE_DRAFT') {
        _liveNoteStreamController.add(map);
      }
    } catch (e) {
      debugPrint('[P2P Client TCP] WebSocket data parse error: $e');
    }
  }

  // =========================================================================
  // NOTE & MESSAGE TRANSMISSION: 100% OVER WEBSOCKET (TCP)
  // =========================================================================

  /// Send note data or chat message strictly over the WebSocket (TCP) connection
  Future<void> sendChatMessage(Message message) async {
    final payload = jsonEncode({
      'action': 'NOTE_MESSAGE',
      'message': message.toJson(),
    });

    if (_isHosting) {
      // Host broadcasts note to all connected Pasters over WebSocket (TCP)
      _broadcastToClients({
        'action': 'NOTE_MESSAGE',
        'message': message.toJson(),
      });
    } else if (_clientSocket != null) {
      // Paster sends note directly to Host over WebSocket (TCP)
      try {
        _clientSocket!.add(payload);
        debugPrint('[P2P TCP] Sent note data over WebSocket (TCP) connection: ${message.content}');
      } catch (e) {
        debugPrint('[P2P TCP] WebSocket send error: $e');
      }
    }
  }

  /// Send live draft notes as Paster types in real time over WebSocket (TCP)
  void sendLiveNoteDraft({
    required String draftText,
    required String senderName,
    required String senderId,
  }) {
    final payload = jsonEncode({
      'action': 'LIVE_NOTE_DRAFT',
      'draftText': draftText,
      'senderName': senderName,
      'senderId': senderId,
      'timestamp': DateTime.now().toIso8601String(),
    });

    if (_isHosting) {
      _broadcastToClients(jsonDecode(payload));
    } else if (_clientSocket != null) {
      try {
        _clientSocket!.add(payload);
      } catch (_) {}
    }
  }

  // =========================================================================
  // CLEANUP
  // =========================================================================

  Future<void> stopAll() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    if (_clientSocket != null) {
      try {
        await _clientSocket!.close();
      } catch (_) {}
      _clientSocket = null;
    }

    for (final ws in _connectedClientSockets) {
      try {
        await ws.close();
      } catch (_) {}
    }
    _connectedClientSockets.clear();
    _clientUsers.clear();

    if (_tcpServer != null) {
      try {
        await _tcpServer!.close(force: true);
      } catch (_) {}
      _tcpServer = null;
    }

    if (_mdnsHostSocket != null) {
      try {
        _mdnsHostSocket!.close();
      } catch (_) {}
      _mdnsHostSocket = null;
    }

    if (_udpBroadcastHostSocket != null) {
      try {
        _udpBroadcastHostSocket!.close();
      } catch (_) {}
      _udpBroadcastHostSocket = null;
    }

    _mdnsAnnounceTimer?.cancel();
    _mdnsAnnounceTimer = null;

    _isHosting = false;
    _isConnected = false;
    _activePin = null;
    _connectionStateController.add(false);
  }
}
