import 'transport.dart';
import 'lan_transport_web.dart'
    if (dart.library.io) 'lan_transport_io.dart'
    as impl;

Transport createLanTransport({
  int port = 45454,
  String peerId = '',
  String displayName = 'Mesh',
}) => impl.createLanTransport(
  port: port,
  peerId: peerId,
  displayName: displayName,
);
