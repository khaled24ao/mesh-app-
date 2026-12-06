import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'android_nsd_discovery.dart';
import 'transport.dart';

/// Length-prefixed TCP [Channel] over `dart:io` [Socket].
class _TcpChannel implements Channel {
  _TcpChannel(this.peerId, this._socket) {
    try {
      _socket.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {
      // Ignore if platform doesn't support tcpNoDelay.
    }
    _sub = _socket.listen(
      _onData,
      onError: (_) => close(),
      onDone: () => close(),
    );
  }

  @override
  final String peerId;
  final Socket _socket;
  final StreamController<Uint8List> _incoming = StreamController<Uint8List>();
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  late final StreamSubscription<Uint8List> _sub;
  Future<void> _writeChain = Future<void>.value();
  bool _closed = false;

  void _onData(Uint8List chunk) {
    _buffer.add(chunk);
    var bytes = _buffer.takeBytes();
    var offset = 0;
    while (bytes.length - offset >= 4) {
      final bd = ByteData.sublistView(bytes, offset, offset + 4);
      final frameLen = bd.getUint32(0, Endian.big);
      final totalLen = 4 + frameLen;
      if (bytes.length - offset < totalLen) break;
      final frame = Uint8List.sublistView(bytes, offset, offset + totalLen);
      if (!_incoming.isClosed) {
        _incoming.add(Uint8List.fromList(frame));
      }
      offset += totalLen;
    }
    if (offset < bytes.length) {
      _buffer.add(Uint8List.sublistView(bytes, offset));
    }
  }

  @override
  Stream<Uint8List> get incoming => _incoming.stream;

  @override
  bool get isClosed => _closed;

  @override
  Future<void> send(Uint8List frame) {
    if (_closed) return Future.error(StateError('TCP channel is closed'));
    _writeChain = _writeChain.then((_) async {
      if (_closed) return;
      _socket.add(frame);
      await _socket.flush();
    });
    return _writeChain;
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _sub.cancel();
    try {
      await _writeChain;
    } catch (_) {}
    try {
      await _socket.close();
    } catch (_) {
      _socket.destroy();
    }
    if (!_incoming.isClosed) await _incoming.close();
  }
}

/// Local network TCP transport (`dart:io`) backed by Android mDNS/NSD discovery.
class _IoLanTransport implements Transport {
  _IoLanTransport({
    this.port = 45454,
    this.peerId = '',
    this.displayName = 'Mesh',
    AndroidNsdDiscovery? nsd,
  }) : _nsd = nsd ?? AndroidNsdDiscovery();

  final int port;
  final String peerId;
  final String displayName;
  final AndroidNsdDiscovery _nsd;

  ServerSocket? _server;
  RawDatagramSocket? _udpSocket;
  StreamSubscription<List<PeerEndpoint>>? _nsdSub;
  Timer? _hotspotProbeTimer;
  Timer? _udpBeaconTimer;
  List<PeerEndpoint> _nsdPeers = const [];
  List<PeerEndpoint> _probePeers = const [];
  final Map<String, PeerEndpoint> _udpPeers = {};
  final StreamController<List<PeerEndpoint>> _peers =
      StreamController<List<PeerEndpoint>>.broadcast();
  final StreamController<Channel> _incoming =
      StreamController<Channel>.broadcast();

  @override
  TransportKind get kind => TransportKind.lan;

  @override
  Stream<List<PeerEndpoint>> get peers => _peers.stream;

  @override
  Stream<Channel> get incomingConnections => _incoming.stream;

  void _emitMergedPeers() {
    if (_peers.isClosed) return;
    final byAddr = <String, PeerEndpoint>{};
    for (final p in _probePeers) {
      byAddr[p.address] = p;
    }
    for (final p in _udpPeers.values) {
      byAddr[p.address] = p;
    }
    for (final p in _nsdPeers) {
      byAddr[p.address] = p;
    }
    _peers.add(byAddr.values.toList());
  }

  Future<void> _startUdpBeacon() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        port + 1,
        reuseAddress: true,
      );
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = _udpSocket?.receive();
        if (dg == null) return;
        try {
          final msg = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
          final remoteId = msg['id'] as String? ?? '';
          final remoteName = msg['name'] as String? ?? 'Mesh';
          final remotePort = (msg['port'] as num?)?.toInt() ?? port;
          if (remoteId.isEmpty || remoteId == peerId) return;
          final addr = '${dg.address.address}:$remotePort';
          _udpPeers[remoteId] = PeerEndpoint(
            peerId: remoteId,
            displayName: remoteName,
            address: addr,
            signalLevel: 3,
          );
          _emitMergedPeers();
        } catch (_) {}
      });

      final beaconBytes = utf8.encode(
        jsonEncode({
          'id': peerId,
          'name': displayName,
          'port': _server?.port ?? port,
        }),
      );
      void sendBeacon() {
        final sock = _udpSocket;
        if (sock == null) return;
        try {
          sock.send(beaconBytes, InternetAddress('255.255.255.255'), port + 1);
        } catch (_) {}
      }

      sendBeacon();
      _udpBeaconTimer?.cancel();
      _udpBeaconTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => sendBeacon(),
      );
    } catch (_) {}
  }

  Future<void> _probeHotspotGateways() async {
    const candidates = ['192.168.43.1', '192.168.49.1', '192.168.137.1'];
    final localIps = <String>{};
    try {
      final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final iface in ifaces) {
        for (final addr in iface.addresses) {
          localIps.add(addr.address);
        }
      }
    } catch (_) {}

    final found = <PeerEndpoint>[];
    for (final host in candidates) {
      if (localIps.contains(host)) continue;
      try {
        final s = await Socket.connect(
          host,
          port,
          timeout: const Duration(milliseconds: 250),
        );
        await s.close();
        found.add(
          PeerEndpoint(
            peerId: host,
            displayName: 'Mesh ($host)',
            address: '$host:$port',
            signalLevel: 3,
            isHost: true,
          ),
        );
      } catch (_) {}
    }
    _probePeers = found;
    _emitMergedPeers();
  }

  @override
  Future<void> start() async {
    if (_server != null) return;
    _server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
    _server!.listen((socket) {
      final remoteId = '${socket.remoteAddress.address}:${socket.remotePort}';
      if (!_incoming.isClosed) {
        _incoming.add(_TcpChannel(remoteId, socket));
      }
    });

    _nsdSub ??= _nsd.peers.listen((list) {
      _nsdPeers = list;
      _emitMergedPeers();
    });
    await _nsd.start(
      peerId: peerId,
      displayName: displayName,
      port: _server!.port,
    );
    unawaited(_startUdpBeacon());
    unawaited(_probeHotspotGateways());
    _hotspotProbeTimer?.cancel();
    _hotspotProbeTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _probeHotspotGateways(),
    );
  }

  @override
  Future<void> stop() async {
    _udpBeaconTimer?.cancel();
    _udpBeaconTimer = null;
    _udpSocket?.close();
    _udpSocket = null;
    _hotspotProbeTimer?.cancel();
    _hotspotProbeTimer = null;
    await _nsd.stop();
    await _nsdSub?.cancel();
    _nsdSub = null;
    await _server?.close();
    _server = null;
  }

  @override
  Future<Channel> connect(PeerEndpoint peer) async {
    final parts = peer.address.split(':');
    final host = parts[0];
    final targetPort = parts.length > 1 ? int.parse(parts[1]) : port;
    final socket = await Socket.connect(host, targetPort);
    return _TcpChannel(peer.peerId, socket);
  }
}

Transport createLanTransport({
  int port = 45454,
  String peerId = '',
  String displayName = 'Mesh',
}) => _IoLanTransport(port: port, peerId: peerId, displayName: displayName);
