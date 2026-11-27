import 'simulated_peer_transport.dart';
import 'transport.dart';

Transport createPlatformTransport({
  required String peerId,
  required String displayName,
}) =>
    SimulatedPeerTransport();
