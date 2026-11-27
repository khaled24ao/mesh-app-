import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'transport.dart';

/// Length-prefixed TCP [Channel] over `dart:io` [Socket].
class _TcpChannel implements Channel {
  _TcpChannel(this.peerId, this._socket) {
    _sub = _socket.listen(
      _onData,
      onError: (_) => close(),
      onDone: () => close(),
    );
  }

  @override
  final String peerId;
  final Socket _socket;
  final StreamController<Uint8List> _incoming =
      StreamController<Uint8List>.broadcast();
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  late final StreamSubscription<Uint8List> _sub;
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
  Future<void> send(Uint8List frame) async {
    if (_closed) throw StateError('TCP channel is closed');
    _socket.add(frame);
    await _socket.flush();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _sub.cancel();
    await _socket.close();
    if (!_incoming.isClosed) await _incoming.close();
  }
}

/// Local network TCP transport (`dart:io`).
/// mDNS/nsd discovery can feed endpoints into this transport on Android.
class _IoLanTransport implements Transport {
  _IoLanTransport({this.port = 45454});

  final int port;
  ServerSocket? _server;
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
  }

  @override
  Future<void> stop() async {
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

Transport createLanTransport({int port = 45454}) =>
    _IoLanTransport(port: port);
