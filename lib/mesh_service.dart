import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

// ─── Enums ────────────────────────────────────────────────────────────────────
enum MessageType {
  text,
  sys,
  ack,
  joinRequest,
  joinApproved,
  joinRejected,
  kick,
  nodeSync,
  routeAdvert, // proactive route advertisement (HELLO packet)
  routeReply, // route reply with full known-node table
}

enum NodeRole { host, guest, public }

enum JoinStatus { pending, approved, rejected }

// ─── Models ───────────────────────────────────────────────────────────────────
class MeshMessage {
  final String id;
  final String from;
  final String? to;
  final MessageType type;
  final String content;
  final DateTime timestamp;
  int hops;
  bool delivered;

  MeshMessage({
    required this.id,
    required this.from,
    this.to,
    required this.type,
    required this.content,
    required this.timestamp,
    this.hops = 0,
    this.delivered = false,
  });

  bool get isBroadcast => to == null;
}

class MeshPeer {
  final String endpointId;
  String nodeName;
  final DateTime connectedAt;
  int messageCount;
  JoinStatus joinStatus;

  MeshPeer({
    required this.endpointId,
    required this.nodeName,
    required this.connectedAt,
    this.messageCount = 0,
    this.joinStatus = JoinStatus.pending,
  });

  bool get approved => joinStatus == JoinStatus.approved;
}

/// A routing table entry with multi-path support.
class RouteEntry {
  String viaEndpointId;
  int distance;
  final Map<String, int> alternates = {};
  DateTime lastSeen;

  RouteEntry({
    required this.viaEndpointId,
    required this.distance,
    required this.lastSeen,
  });

  void addPath(String via, int dist) {
    if (via == viaEndpointId) {
      if (dist < distance) distance = dist;
    } else if (dist <= distance) {
      alternates[viaEndpointId] = distance;
      viaEndpointId = via;
      distance = dist;
    } else {
      alternates[via] = dist;
    }
    lastSeen = DateTime.now();
  }

  bool removePath(String deadEp) {
    alternates.remove(deadEp);
    if (viaEndpointId == deadEp) {
      if (alternates.isEmpty) return false;
      final best = alternates.entries.reduce(
        (a, b) => a.value < b.value ? a : b,
      );
      viaEndpointId = best.key;
      distance = best.value;
      alternates.remove(best.key);
    }
    return true;
  }

  String get bestVia => viaEndpointId;
}

class PermissionError {
  final bool needsSettings;
  final String message;
  const PermissionError({required this.needsSettings, required this.message});
}

// ─── MeshService ─────────────────────────────────────────────────────────────
class MeshService extends ChangeNotifier {
  final String nodeName;
  final NodeRole role;
  final String meshId;
  final String password;

  final Nearby _nearby = Nearby();

  // ── State ────────────────────────────────────────────────────────────────────
  final Map<String, MeshPeer> _peerMap = {};
  final Map<String, RouteEntry> _routingTable = {};
  final Set<String> _approvedNodes = {};
  final List<MeshPeer> _pendingRequests = [];

  final Set<String> _connecting = {};
  final Set<String> _rejectedEndpoints = {};

  String _currentStatus = 'Offline';
  String get currentStatus => _currentStatus;

  Map<String, MeshPeer> get peerMap => Map.unmodifiable(_peerMap);
  Set<String> get approvedNodes => Set.unmodifiable(_approvedNodes);
  List<MeshPeer> get pendingRequests => List.unmodifiable(_pendingRequests);
  Map<String, RouteEntry> get routingTable => Map.unmodifiable(_routingTable);

  bool _isRunning = false;
  bool _isStarting = false;
  bool _joinApproved = false;
  bool get isRunning => _isRunning;
  bool get isStarting => _isStarting;
  bool get joinApproved =>
      role == NodeRole.host || role == NodeRole.public || _joinApproved;

  static const int _cacheSize = 600;
  static const int _maxTTL = 15;
  static const int _maxDirectPeers = 8;
  static const int _helloIntervalSec = 6;
  static const int _routeTimeoutSec = 45;
  static const int _reconnectDelaySec = 3;

  final List<String> _seenIDs = [];
  final Map<String, DateTime> _seenIDTime = {};

  Timer? _helloTimer;
  Timer? _routeCleanTimer;
  Timer? _reconnectTimer;

  late Uint8List _sessionKey;

  // Use a stable, valid package-style service ID
  String get _serviceId => 'com.meshtalkie.v6.svc';

  // Callbacks
  Function(MeshMessage msg)? onMessage;
  Function(String event)? onSystemEvent;
  Function(MeshPeer peer)? onJoinRequest;
  Function(bool approved)? onJoinResponse;
  Function(String nodeName)? onNodeKicked;
  Function(PermissionError)? onPermissionError;

  MeshService({
    required this.nodeName,
    required this.role,
    required this.meshId,
    required this.password,
  }) {
    _approvedNodes.add(nodeName);
    _routingTable[nodeName] = RouteEntry(
      viaEndpointId: 'self',
      distance: 0,
      lastSeen: DateTime.now(),
    );
  }

  void _setupKey() {
    final seed = utf8.encode('$meshId:$password');
    final key = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      key[i] =
          seed[i % seed.length] ^
          seed[(i * 7 + 3) % seed.length] ^
          (i * 37 & 0xFF);
    }
    _sessionKey = key;
  }

  Uint8List _xor(Uint8List data) {
    final out = Uint8List(data.length);
    for (int i = 0; i < data.length; i++) {
      out[i] = data[i] ^ _sessionKey[i % _sessionKey.length];
    }
    return out;
  }

  Future<PermissionError?> _requestPermissions() async {
    final results = await [
      Permission.locationWhenInUse,
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.nearbyWifiDevices,
    ].request();

    final names = <Permission, String>{
      Permission.locationWhenInUse: 'Location',
      Permission.bluetoothScan: 'Nearby devices (scan)',
      Permission.bluetoothAdvertise: 'Nearby devices (advertise)',
      Permission.bluetoothConnect: 'Nearby devices (connect)',
      Permission.nearbyWifiDevices: 'Nearby Wi-Fi devices',
    };

    final denied = <String>[];
    var permanentlyDenied = false;
    results.forEach((permission, status) {
      if (!status.isGranted && !status.isLimited) {
        denied.add(names[permission] ?? permission.toString());
        if (status.isPermanentlyDenied) permanentlyDenied = true;
      }
    });

    if (denied.isNotEmpty) {
      return PermissionError(
        needsSettings: permanentlyDenied,
        message:
            'Allow these permissions, then tap START again:\n'
            '${denied.map((d) => '• $d').join('\n')}\n\n'
            'Also keep Bluetooth, Wi-Fi and Location (GPS) ON.',
      );
    }
    return null;
  }

  Future<void> start() async {
    if (_isRunning || _isStarting) return;

    _isStarting = true;
    _notifySafe();

    try {
      _setStatus('Verifying permissions...');
      final err = await _requestPermissions();
      if (err != null) {
        _isStarting = false;
        _setStatus('Permission required');
        onPermissionError?.call(err);
        return;
      }

      _setupKey();
      _rejectedEndpoints.clear();

      _setStatus('Initializing...');
      // Ensure we start clean
      await _nearby.stopAdvertising();
      await _nearby.stopDiscovery();
      await Future.delayed(const Duration(milliseconds: 600));

      await _launchNearby();
    } catch (e) {
      _isStarting = false;
      _isRunning = false;
      String msg = 'Startup error';
      if (e is PlatformException) {
        msg = _parsePlatformException(e);
      } else {
        msg = e.toString();
      }
      _setStatus(msg);
      onSystemEvent?.call('⚠ $msg');
      _notifySafe();
    }
  }

  Future<void> _launchNearby() async {
    _isRunning = true;

    try {
      _setStatus('Starting Broadcast...');
      await _nearby.startAdvertising(
        nodeName,
        Strategy.P2P_CLUSTER,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: _serviceId,
      );

      await Future.delayed(const Duration(milliseconds: 300));

      _setStatus('Starting Discovery...');
      await _nearby.startDiscovery(
        nodeName,
        Strategy.P2P_CLUSTER,
        onEndpointFound: _onEndpointFound,
        onEndpointLost: _onEndpointLost,
        serviceId: _serviceId,
      );

      _setStatus(role == NodeRole.host ? 'Host Active' : 'Scanning...');
      _startPeriodicTasks();
      _isStarting = false;
      _notifySafe();
    } on PlatformException catch (e) {
      _isRunning = false;
      _isStarting = false;
      final msg = _parsePlatformException(e);
      _setStatus(msg);
      onSystemEvent?.call('⚠ $msg');
      _notifySafe();
    } catch (e) {
      _isRunning = false;
      _isStarting = false;
      _setStatus('Error: $e');
      _notifySafe();
    }
  }

  String _parsePlatformException(PlatformException e) {
    switch (e.code) {
      case '8011':
        return 'Bluetooth OFF';
      case '8034':
        return 'Location OFF';
      case '8001':
        return 'Already active';
      case '8003':
        return 'Already scanning';
      case '10':
        return 'Nearby unavailable (10)';
      case '13':
        return 'Bluetooth error (13)';
      default:
        return 'Error ${e.code}: ${e.message}';
    }
  }

  Future<void> stop() async {
    _isRunning = false;
    _isStarting = false;
    _cancelTimers();

    _setStatus('Stopping...');
    try {
      await _nearby.stopAllEndpoints();
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      await _nearby.stopAdvertising();
    } catch (_) {}
    try {
      await _nearby.stopDiscovery();
    } catch (_) {}

    _peerMap.clear();
    _connecting.clear();
    _pendingRequests.clear();
    _rejectedEndpoints.clear();
    _seenIDs.clear();
    _seenIDTime.clear();
    _routingTable
      ..clear()
      ..[nodeName] = RouteEntry(
        viaEndpointId: 'self',
        distance: 0,
        lastSeen: DateTime.now(),
      );
    _approvedNodes
      ..clear()
      ..add(nodeName);
    _joinApproved = false;
    _setStatus('Offline');
    _notifySafe();
  }

  void _startPeriodicTasks() {
    _cancelTimers();
    _helloTimer = Timer.periodic(
      Duration(seconds: _helloIntervalSec),
      (_) => _broadcastHello(),
    );
    _routeCleanTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _purgeStaleRoutes(),
    );
  }

  void _cancelTimers() {
    _helloTimer?.cancel();
    _routeCleanTimer?.cancel();
    _reconnectTimer?.cancel();
    _helloTimer = _routeCleanTimer = _reconnectTimer = null;
  }

  Future<void> _broadcastHello() async {
    if (!_isRunning || _peerMap.isEmpty) return;
    final entries = _routingTable.entries
        .map((e) => {'n': e.key, 'd': e.value.distance})
        .toList();
    final packet = _buildPacket(
      type: MessageType.routeAdvert.name,
      to: null,
      content: jsonEncode({'nodes': entries, 'from': nodeName}),
      ttl: 2,
    );
    for (final ep in _peerMap.keys) {
      try {
        await _nearby.sendBytesPayload(ep, packet);
      } catch (_) {}
    }
  }

  void _purgeStaleRoutes() {
    final cutoff = DateTime.now().subtract(Duration(seconds: _routeTimeoutSec));
    _routingTable.removeWhere((node, entry) {
      if (node == nodeName) return false;
      return entry.lastSeen.isBefore(cutoff) && entry.viaEndpointId != 'self';
    });
    _approvedNodes.removeWhere(
      (n) => n != nodeName && !_routingTable.containsKey(n),
    );
    _notifySafe();
  }

  void _onEndpointFound(String id, String name, String serviceId) async {
    if (_peerMap.length >= _maxDirectPeers ||
        _connecting.contains(id) ||
        _peerMap.containsKey(id) ||
        _rejectedEndpoints.contains(id)) {
      return;
    }
    _connecting.add(id);
    try {
      await _nearby.requestConnection(
        nodeName,
        id,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
      );
    } catch (_) {
      _connecting.remove(id);
    }
  }

  void _onEndpointLost(String? id) {
    if (id != null) _connecting.remove(id);
  }

  void _onConnectionInitiated(String id, ConnectionInfo info) {
    if (_peerMap.length >= _maxDirectPeers + 2) {
      _nearby.rejectConnection(id).catchError((_) => false);
      return;
    }
    _nearby.acceptConnection(id, onPayLoadRecieved: _onPayloadReceived);
  }

  void _onConnectionResult(String id, Status status) {
    _connecting.remove(id);
    if (status == Status.CONNECTED) {
      _peerMap[id] = MeshPeer(
        endpointId: id,
        nodeName: id,
        connectedAt: DateTime.now(),
        joinStatus: role == NodeRole.host
            ? JoinStatus.pending
            : JoinStatus.approved,
      );
      _sendPacketTo(
        id,
        type: MessageType.joinRequest.name,
        content: jsonEncode({
          'name': nodeName,
          'meshId': meshId,
          'password': password,
        }),
        ttl: 1,
      );
      _notifySafe();
    } else if (status == Status.ERROR) {
      _rejectedEndpoints.add(id);
    }
  }

  void _onDisconnected(String id) {
    _peerMap.remove(id);
    _connecting.remove(id);
    final dead = <String>[];
    for (var e in _routingTable.entries) {
      if (e.key != nodeName && !e.value.removePath(id)) dead.add(e.key);
    }
    for (var d in dead) {
      _routingTable.remove(d);
      _approvedNodes.remove(d);
    }
    _notifySafe();
    if (_isRunning) {
      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(Duration(seconds: _reconnectDelaySec), () {
        if (_isRunning) {
          _nearby
              .stopDiscovery()
              .then(
                (_) => _nearby.startDiscovery(
                  nodeName,
                  Strategy.P2P_CLUSTER,
                  onEndpointFound: _onEndpointFound,
                  onEndpointLost: _onEndpointLost,
                  serviceId: _serviceId,
                ),
              )
              .catchError((_) => false);
        }
      });
    }
  }

  void _onPayloadReceived(String epId, Payload payload) {
    if (payload.type != PayloadType.BYTES || payload.bytes == null) return;
    try {
      final json =
          jsonDecode(utf8.decode(_xor(payload.bytes!))) as Map<String, dynamic>;
      final msgId = json['id'];
      if (_seenIDTime.containsKey(msgId)) return;
      _seenIDTime[msgId] = DateTime.now();
      _seenIDs.add(msgId);
      if (_seenIDs.length > _cacheSize) {
        _seenIDTime.remove(_seenIDs.removeAt(0));
      }

      final from = json['from'],
          to = json['to'],
          typeStr = json['type'],
          content = json['content'];
      final int ttl = json['ttl'], hops = (json['hops'] ?? 0) + 1;
      final type = MessageType.values.firstWhere((e) => e.name == typeStr);

      _updateRoute(from, epId, hops);
      if (type == MessageType.routeAdvert) {
        _handleRouteAdvert(content, epId);
        return;
      }

      if (ttl > 1) {
        final relay = _xor(
          Uint8List.fromList(
            utf8.encode(jsonEncode({...json, 'ttl': ttl - 1, 'hops': hops})),
          ),
        );
        _forwardPacket(relay, from: epId, to: to);
      }
      if (to == null || to == nodeName) {
        _handleLocalMessage(from, to, type, content, msgId, hops, epId);
      }
    } catch (_) {}
  }

  void _forwardPacket(
    Uint8List bytes, {
    required String from,
    required String? to,
  }) {
    if (to == null) {
      for (var ep in _peerMap.keys) {
        if (ep != from) {
          _nearby.sendBytesPayload(ep, bytes).catchError((_) => false);
        }
      }
    } else {
      final route = _routingTable[to];
      if (route != null) {
        _nearby.sendBytesPayload(route.bestVia, bytes).catchError((_) => false);
      }
    }
  }

  void _handleRouteAdvert(String content, String viaEp) {
    try {
      final data = jsonDecode(content);
      for (var e in (data['nodes'] as List)) {
        final node = e['n'], dist = e['d'] + 1;
        if (node == nodeName) continue;
        final entry = _routingTable.putIfAbsent(
          node,
          () => RouteEntry(
            viaEndpointId: viaEp,
            distance: dist,
            lastSeen: DateTime.now(),
          ),
        );
        entry.addPath(viaEp, dist);
        _approvedNodes.add(node);
      }
      _notifySafe();
    } catch (_) {}
  }

  void _updateRoute(String node, String viaEp, int distance) {
    if (node == nodeName) return;
    final entry = _routingTable.putIfAbsent(
      node,
      () => RouteEntry(
        viaEndpointId: viaEp,
        distance: distance,
        lastSeen: DateTime.now(),
      ),
    );
    entry.addPath(viaEp, distance);
    _notifySafe();
  }

  void _handleLocalMessage(
    String from,
    String? to,
    MessageType type,
    String content,
    String id,
    int hops,
    String epId,
  ) {
    switch (type) {
      case MessageType.joinRequest:
        _handleJoinAuth(from, content, epId);
        break;
      case MessageType.joinApproved:
        if (to == nodeName) {
          _joinApproved = true;
          _syncNodes(content);
          _setStatus('Connected ✓');
          onJoinResponse?.call(true);
        }
        break;
      case MessageType.joinRejected:
        if (to == nodeName) {
          _setStatus('Rejected');
          onJoinResponse?.call(false);
        }
        break;
      case MessageType.nodeSync:
        _syncNodes(content);
        break;
      case MessageType.text:
        if (to == nodeName) _sendAck(id, from);
        onMessage?.call(
          MeshMessage(
            id: id,
            from: from,
            to: to,
            type: type,
            content: content,
            timestamp: DateTime.now(),
            hops: hops,
            delivered: true,
          ),
        );
        break;
      case MessageType.ack:
        onMessage?.call(
          MeshMessage(
            id: id,
            from: 'ACK',
            to: nodeName,
            type: type,
            content: content,
            timestamp: DateTime.now(),
          ),
        );
        break;
      case MessageType.kick:
        if (to == nodeName) {
          onNodeKicked?.call(nodeName);
          stop();
        }
        break;
      default:
        break;
    }
    _notifySafe();
  }

  void _handleJoinAuth(String reqName, String content, String epId) {
    try {
      final data = jsonDecode(content);
      final ok =
          role == NodeRole.public ||
          (data['meshId'] == meshId && data['password'] == password);
      if (!ok) {
        _sendPacketTo(
          epId,
          type: MessageType.joinRejected.name,
          to: reqName,
          content: 'Fail',
          ttl: 1,
        );
        Future.delayed(
          const Duration(milliseconds: 400),
          () => _nearby.disconnectFromEndpoint(epId).catchError((_) {}),
        );
        return;
      }
      final peer = _peerMap[epId];
      if (peer != null) {
        peer.nodeName = reqName;
        if (role != NodeRole.host) {
          approveJoin(peer);
        } else {
          _pendingRequests.add(peer);
          onJoinRequest?.call(peer);
        }
      }
    } catch (_) {}
  }

  void _syncNodes(String data) {
    try {
      for (var n in (jsonDecode(data) as List)) {
        _approvedNodes.add(n.toString());
      }
      _notifySafe();
    } catch (_) {}
  }

  Future<void> approveJoin(MeshPeer peer) async {
    peer.joinStatus = JoinStatus.approved;
    _pendingRequests.removeWhere((p) => p.endpointId == peer.endpointId);
    _approvedNodes.add(peer.nodeName);
    _updateRoute(peer.nodeName, peer.endpointId, 1);
    await _sendPacketTo(
      peer.endpointId,
      type: MessageType.joinApproved.name,
      to: peer.nodeName,
      content: jsonEncode(_approvedNodes.toList()),
      ttl: 1,
    );
    _broadcastNodeSync();
  }

  Future<void> rejectJoin(MeshPeer peer) async {
    _pendingRequests.removeWhere((p) => p.endpointId == peer.endpointId);
    await _sendPacketTo(
      peer.endpointId,
      type: MessageType.joinRejected.name,
      to: peer.nodeName,
      content: 'No',
      ttl: 1,
    );
    _nearby.disconnectFromEndpoint(peer.endpointId).catchError((_) => false);
  }

  Future<void> kickNode(String target) async {
    final route = _routingTable[target];
    if (route != null && route.viaEndpointId != 'self') {
      await _sendPacketTo(
        route.bestVia,
        type: MessageType.kick.name,
        to: target,
        content: '',
        ttl: _maxTTL,
      );
      _routingTable.remove(target);
      _approvedNodes.remove(target);
      _broadcastNodeSync();
    }
  }

  Future<void> broadcastText(String text) async {
    if (!joinApproved) return;
    final packet = _buildPacket(
      type: MessageType.text.name,
      to: null,
      content: text,
      ttl: _maxTTL,
    );
    for (var ep in _peerMap.keys) {
      _nearby.sendBytesPayload(ep, packet).catchError((_) => false);
    }
  }

  Future<bool> sendPrivateText(String to, String text) async {
    final route = _routingTable[to];
    if (route == null) return false;
    final packet = _buildPacket(
      type: MessageType.text.name,
      to: to,
      content: text,
      ttl: _maxTTL,
    );
    await _nearby.sendBytesPayload(route.bestVia, packet);
    return true;
  }

  String get meshSummary =>
      '${_peerMap.length} direct · ${_approvedNodes.length - 1} mesh nodes';

  void _sendAck(String msgId, String to) {
    final route = _routingTable[to];
    if (route != null) {
      _nearby
          .sendBytesPayload(
            route.bestVia,
            _buildPacket(
              type: MessageType.ack.name,
              to: to,
              content: msgId,
              ttl: _maxTTL,
            ),
          )
          .catchError((_) => false);
    }
  }

  void _broadcastNodeSync() {
    final packet = _buildPacket(
      type: MessageType.nodeSync.name,
      to: null,
      content: jsonEncode(_approvedNodes.toList()),
      ttl: _maxTTL,
    );
    for (var ep in _peerMap.keys) {
      _nearby.sendBytesPayload(ep, packet).catchError((_) => false);
    }
  }

  Uint8List _buildPacket({
    required String type,
    String? to,
    required String content,
    required int ttl,
  }) {
    final id = List.generate(
      12,
      (_) => Random.secure().nextInt(36).toRadixString(36),
    ).join();
    final raw = jsonEncode({
      'id': id,
      'from': nodeName,
      'to': to,
      'type': type,
      'ttl': ttl,
      'content': content,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
    return _xor(Uint8List.fromList(utf8.encode(raw)));
  }

  Future<void> _sendPacketTo(
    String ep, {
    required String type,
    String? to,
    required String content,
    required int ttl,
  }) async {
    await _nearby
        .sendBytesPayload(
          ep,
          _buildPacket(type: type, to: to, content: content, ttl: ttl),
        )
        .catchError((_) => false);
  }

  void _setStatus(String s) {
    _currentStatus = s;
    _notifySafe();
  }

  void _notifySafe() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (hasListeners) notifyListeners();
  });
}
