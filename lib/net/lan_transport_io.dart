import 'dart:async';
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
  StreamSubscription<List<PeerEndpoint>>? _nsdSub;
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
      if (!_peers.isClosed) {
        _peers.add(list);
      }
    });
    await _nsd.start(
      peerId: peerId,
      displayName: displayName,
      port: _server!.port,
    );
  }

  @override
  Future<void> stop() async {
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
