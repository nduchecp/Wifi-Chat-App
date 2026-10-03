import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConnectivityStatus {
  final bool hasWifiOrHotspot;
  final bool isChecking;
  final bool isHotspotHost;
  final String? ipAddress;
  final String statusDescription;

  const ConnectivityStatus({
    this.hasWifiOrHotspot = true,
    this.isChecking = false,
    this.isHotspotHost = false,
    this.ipAddress,
    this.statusDescription = 'Connected to Wi-Fi or Hotspot',
  });
}

class ConnectivityNotifier extends StateNotifier<ConnectivityStatus> {
  final Connectivity _connectivity = Connectivity();
  Timer? _pollingTimer;

  ConnectivityNotifier()
      : super(const ConnectivityStatus(
          hasWifiOrHotspot: true,
          isChecking: true,
          statusDescription: 'Checking Wi-Fi & Hotspot...',
        )) {
    _init();
  }

  void _init() {
    _check();

    // Listen to network changes
    _connectivity.onConnectivityChanged.listen((_) {
      _check();
    });

    // Also periodic probe every 3 seconds to detect hotspot on/off transitions
    // because Android tethering/hotspot changes don't always fire standard WiFi broadcasts
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _check();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    // Windows/Desktop environments are always considered local-network capable
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      state = const ConnectivityStatus(
        hasWifiOrHotspot: true,
        isChecking: false,
        statusDescription: 'Local Network Active (Desktop)',
      );
      return;
    }

    try {
      // 1. Check local network interfaces for active Hotspot / Wi-Fi
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );

      bool foundHotspot = false;
      bool foundLocalWifi = false;
      String? matchedIp;

      for (final interface in interfaces) {
        final name = interface.name.toLowerCase();

        for (final addr in interface.addresses) {
          if (addr.isLoopback || addr.isLinkLocal) continue;

          final ip = addr.address;

          // Android hotspot typically creates interface 'ap0', 'softap0', 'swlan0', 'wlan1'
          // or assigns gateway IP 192.168.43.1
          if (name.contains('ap') ||
              name.contains('softap') ||
              name.contains('swlan') ||
              ip.startsWith('192.168.43.')) {
            foundHotspot = true;
            matchedIp = ip;
            break;
          }

          // Standard Wi-Fi / Ethernet private network address
          if (ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              (ip.startsWith('172.') && _isClassBPrivate(ip)) ||
              name.contains('wlan') ||
              name.contains('eth')) {
            foundLocalWifi = true;
            matchedIp = ip;
          }
        }

        if (foundHotspot) break;
      }

      if (foundHotspot) {
        state = ConnectivityStatus(
          hasWifiOrHotspot: true,
          isChecking: false,
          isHotspotHost: true,
          ipAddress: matchedIp,
          statusDescription: 'Mobile Hotspot active',
        );
        return;
      }

      if (foundLocalWifi) {
        state = ConnectivityStatus(
          hasWifiOrHotspot: true,
          isChecking: false,
          isHotspotHost: false,
          ipAddress: matchedIp,
          statusDescription: 'Connected to local Wi-Fi / Hotspot',
        );
        return;
      }

      // 2. Fallback to connectivity_plus plugin
      final results = await _connectivity.checkConnectivity();
      final hasWifi = results.any((r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn);

      if (hasWifi) {
        state = const ConnectivityStatus(
          hasWifiOrHotspot: true,
          isChecking: false,
          statusDescription: 'Connected to local Wi-Fi',
        );
        return;
      }

      // No Wi-Fi and no hotspot interfaces detected
      state = const ConnectivityStatus(
        hasWifiOrHotspot: false,
        isChecking: false,
        statusDescription: 'No Wi-Fi or hotspot connection',
      );
    } catch (_) {
      // In case of permission/exception, default to open so user is not blocked
      state = const ConnectivityStatus(
        hasWifiOrHotspot: true,
        isChecking: false,
        statusDescription: 'Local Wi-Fi / Hotspot ready',
      );
    }
  }

  bool _isClassBPrivate(String ip) {
    try {
      final secondOctet = int.parse(ip.split('.')[1]);
      return secondOctet >= 16 && secondOctet <= 31;
    } catch (_) {
      return false;
    }
  }

  void forceSetConnected(bool connected) {
    state = ConnectivityStatus(
      hasWifiOrHotspot: connected,
      isChecking: false,
      statusDescription: connected ? 'Wi-Fi / Hotspot Enabled' : 'No Connection',
    );
  }
}

final connectivityProvider =
    StateNotifierProvider<ConnectivityNotifier, ConnectivityStatus>((ref) {
  return ConnectivityNotifier();
});
