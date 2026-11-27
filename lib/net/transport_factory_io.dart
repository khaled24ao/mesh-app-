import 'dart:io';

import 'lan_transport.dart';
import 'simulated_peer_transport.dart';
import 'transport.dart';

Transport createPlatformTransport({
  required String peerId,
  required String displayName,
}) {
  if (Platform.isAndroid) {
    return createLanTransport(peerId: peerId, displayName: displayName);
  }
  return SimulatedPeerTransport();
}
