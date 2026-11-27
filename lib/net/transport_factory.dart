import 'transport.dart';
import 'transport_factory_web.dart'
    if (dart.library.io) 'transport_factory_io.dart' as impl;

/// Creates the appropriate [Transport] for the current runtime platform:
/// - On Android: [LanTransport] (TCP + native mDNS/NSD discovery)
/// - On Web / tests / desktop: [SimulatedPeerTransport]
Transport createPlatformTransport({
  required String peerId,
  required String displayName,
}) =>
    impl.createPlatformTransport(peerId: peerId, displayName: displayName);
