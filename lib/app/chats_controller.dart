import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/store.dart';
import '../domain/crypto.dart';
import '../domain/envelope.dart';
import 'identity_controller.dart';

class DecryptedDm {
  const DecryptedDm({
    required this.id,
    required this.peerId,
    required this.text,
    required this.createdAt,
    required this.isMine,
  });

  final String id;
  final String peerId;
  final String text;
  final int createdAt;
  final bool isMine;
}

/// Manages encrypted Direct Messages (X25519 + XChaCha20-Poly1305 sealed boxes).
class ChatsController extends ChangeNotifier {
  ChatsController({
    required this._store,
    required this._identity,
  }) {
    _sub = _store.watchEnvelopes().listen(_onEnvelope);
  }

  final Store _store;
  final IdentityController _identity;
  StreamSubscription<Envelope>? _sub;

  final List<DecryptedDm> _dms = [];
  List<DecryptedDm> get dms => List.unmodifiable(_dms);

  Future<void> load() async {
    final envs = await _store.getEnvelopes(type: EnvelopeType.dm);
    _dms.clear();
    for (final env in envs) {
      final dm = await _tryDecryptDm(env);
      if (dm != null) _dms.add(dm);
    }
    _dms.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    notifyListeners();
  }

  void _onEnvelope(Envelope env) {
    if (env.type != EnvelopeType.dm) return;
    _tryDecryptDm(env).then((dm) {
      if (dm != null && !_dms.any((d) => d.id == dm.id)) {
        _dms.add(dm);
        _dms.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        notifyListeners();
      }
    });
  }

  Future<DecryptedDm?> _tryDecryptDm(Envelope env) async {
    final myKeys = _identity.keys;
    if (myKeys == null) return null;

    final p = env.payload;
    final recipientId = p['to'] as String?;
    final boxForRecipientB64 = p['box'] as String?;
    final boxForSenderB64 = p['senderBox'] as String?;

    try {
      if (recipientId == myKeys.userId && boxForRecipientB64 != null) {
        final clear = await openDm(
          recipientKeys: myKeys,
          sealedBox: base64Decode(boxForRecipientB64),
        );
        final body = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
        return DecryptedDm(
          id: env.id,
          peerId: env.author,
          text: body['text'] as String? ?? '',
          createdAt: env.createdAt,
          isMine: false,
        );
      }
      if (env.author == myKeys.userId && boxForSenderB64 != null) {
        final clear = await openDm(
          recipientKeys: myKeys,
          sealedBox: base64Decode(boxForSenderB64),
        );
        final body = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
        return DecryptedDm(
          id: env.id,
          peerId: recipientId ?? '',
          text: body['text'] as String? ?? '',
          createdAt: env.createdAt,
          isMine: true,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Seals [text] for [peerEncPublicKey] (and a copy for our own key so we can
  /// read sent messages after restart) and publishes a signed `dm` envelope.
  Future<DecryptedDm> sendDm({
    required String peerId,
    required List<int> peerEncPublicKey,
    required String text,
  }) async {
    final myKeys = _identity.keys;
    if (myKeys == null) {
      await _identity.init(store: _store);
    }
    final keys = _identity.keys!;
    final plainBytes = utf8.encode(jsonEncode({'text': text.trim()}));

    final sealedForPeer = await sealDm(
      recipientEncPublicKey: peerEncPublicKey,
      plaintext: plainBytes,
    );
    final sealedForSelf = await sealDm(
      recipientEncPublicKey: keys.encPublicKey,
      plaintext: plainBytes,
    );

    final env = await _identity.publish(
      store: _store,
      type: EnvelopeType.dm,
      payload: {
        'to': peerId,
        'box': base64Encode(sealedForPeer),
        'senderBox': base64Encode(sealedForSelf),
      },
    );

    final dm = DecryptedDm(
      id: env.id,
      peerId: peerId,
      text: text.trim(),
      createdAt: env.createdAt,
      isMine: true,
    );
    if (!_dms.any((d) => d.id == dm.id)) {
      _dms.add(dm);
      notifyListeners();
    }
    return dm;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
