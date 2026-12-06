import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/media_compressor.dart';
import '../data/store.dart';
import '../domain/crypto.dart';
import '../domain/dtn_policy.dart';
import '../domain/envelope.dart';
import 'identity_controller.dart';

class DecryptedDm {
  const DecryptedDm({
    required this.id,
    required this.peerId,
    required this.text,
    required this.createdAt,
    required this.isMine,
    this.kind = 'text',
    this.blobHash,
    this.voiceDuration,
    this.replyToSender,
    this.replyToText,
    this.senderName = '',
  });

  final String id;
  final String peerId;
  final String text;
  final int createdAt;
  final bool isMine;

  /// Message kind: `'text'`, `'image'`, `'voice'`.
  final String kind;
  final String? blobHash;
  final String? voiceDuration;
  final String? replyToSender;
  final String? replyToText;
  final String senderName;
}

/// Manages encrypted Direct Messages (X25519 + XChaCha20-Poly1305 sealed boxes)
/// and neighborhood group chat envelopes.
class ChatsController extends ChangeNotifier {
  ChatsController({required this._store, required this._identity}) {
    _sub = _store.watchEnvelopes().listen(_onEnvelope);
  }

  final Store _store;
  final IdentityController _identity;
  StreamSubscription<Envelope>? _sub;
  bool _disposed = false;

  final List<DecryptedDm> _dms = [];
  final List<DecryptedDm> _groupMessages = [];
  final Set<String> _ackedDmIds = {};
  final Map<String, Uint8List> _blobCache = {};

  List<DecryptedDm> get dms => List.unmodifiable(_dms);
  List<DecryptedDm> get groupMessages => List.unmodifiable(_groupMessages);
  bool isDelivered(String dmId) => _ackedDmIds.contains(dmId);

  List<DecryptedDm> dmsForPeer(String peerId) =>
      _dms.where((d) => d.peerId == peerId).toList();

  Uint8List? getCachedBlob(String? hash) =>
      hash == null ? null : _blobCache[hash];

  Future<void> _warmBlob(String? hash) async {
    if (hash == null || _blobCache.containsKey(hash)) return;
    final bytes = await _store.getBlob(hash);
    if (bytes != null) {
      _blobCache[hash] = bytes;
    }
  }

  Future<void> load() async {
    final ackEnvs = await _store.getEnvelopes(type: EnvelopeType.ack);
    _ackedDmIds
      ..clear()
      ..addAll(DtnPolicy.collectAckedIds(ackEnvs));

    final envs = await _store.getEnvelopes(type: EnvelopeType.dm);
    _dms.clear();
    for (final env in envs) {
      final dm = await _tryDecryptDm(env);
      if (dm != null) {
        _dms.add(dm);
        await _warmBlob(dm.blobHash);
      }
    }
    _dms.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final postEnvs = await _store.getEnvelopes(type: EnvelopeType.post);
    _groupMessages.clear();
    for (final env in postEnvs) {
      if (env.payload['postType'] == 'group_msg') {
        final gm = _groupFromEnvelope(env);
        _groupMessages.add(gm);
        await _warmBlob(gm.blobHash);
      }
    }
    _groupMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (!_disposed) notifyListeners();
  }

  void _onEnvelope(Envelope env) {
    if (env.type == EnvelopeType.ack) {
      final ofId = env.payload['ofId'];
      if (ofId is String && _ackedDmIds.add(ofId) && !_disposed) {
        notifyListeners();
      }
      return;
    }
    if (env.type == EnvelopeType.post && env.payload['postType'] == 'group_msg') {
      final gm = _groupFromEnvelope(env);
      if (!_groupMessages.any((m) => m.id == gm.id)) {
        _groupMessages.add(gm);
        _groupMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        _warmBlob(gm.blobHash).then((_) {
          if (!_disposed) notifyListeners();
        });
      }
      return;
    }
    if (env.type != EnvelopeType.dm) return;
    _tryDecryptDm(env).then((dm) async {
      if (dm != null && !_dms.any((d) => d.id == dm.id)) {
        await _warmBlob(dm.blobHash);
        _dms.add(dm);
        _dms.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        if (!dm.isMine && !_ackedDmIds.contains(dm.id)) {
          _ackedDmIds.add(dm.id);
          await _identity.publish(
            store: _store,
            type: EnvelopeType.ack,
            payload: {'ofId': dm.id},
          );
          if (!kIsWeb && Platform.isAndroid) {
            try {
              await const MethodChannel('com.example.mesh_app/connectivity')
                  .invokeMethod('showOnlinePromptNotification', {
                    'title': 'Mesh',
                    'body': dm.text,
                  });
            } catch (_) {}
          }
        }
        if (!_disposed) notifyListeners();
      }
    });
  }

  DecryptedDm _groupFromEnvelope(Envelope env) {
    final p = env.payload;
    return DecryptedDm(
      id: env.id,
      peerId: (p['groupId'] as String?) ?? 'neighborhood',
      text: (p['text'] as String?) ?? '',
      createdAt: env.createdAt,
      isMine: env.author == _identity.userId,
      kind: (p['kind'] as String?) ?? 'text',
      blobHash: p['blobHash'] as String?,
      voiceDuration: p['voiceDuration'] as String?,
      replyToSender: p['replyToSender'] as String?,
      replyToText: p['replyToText'] as String?,
      senderName: (p['authorName'] as String?) ?? env.author,
    );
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
          kind: body['kind'] as String? ?? 'text',
          blobHash: body['blobHash'] as String?,
          voiceDuration: body['voiceDuration'] as String?,
          replyToSender: body['replyToSender'] as String?,
          replyToText: body['replyToText'] as String?,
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
          kind: body['kind'] as String? ?? 'text',
          blobHash: body['blobHash'] as String?,
          voiceDuration: body['voiceDuration'] as String?,
          replyToSender: body['replyToSender'] as String?,
          replyToText: body['replyToText'] as String?,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Seals [text] (and optional media/voice blob) for [peerEncPublicKey] and
  /// publishes a signed `dm` envelope with DTN expiration (`expiresAt`).
  Future<DecryptedDm> sendDm({
    required String peerId,
    required List<int> peerEncPublicKey,
    required String text,
    String kind = 'text',
    Uint8List? mediaBytes,
    String? voiceDuration,
    String? replyToSender,
    String? replyToText,
    int ttlMs = DtnPolicy.defaultDmTtlMs,
    String? areaHint,
  }) async {
    final myKeys = _identity.keys;
    if (myKeys == null) {
      await _identity.init(store: _store);
    }
    final keys = _identity.keys!;

    String? blobHash;
    if (mediaBytes != null && mediaBytes.isNotEmpty) {
      final finalBytes = kind == 'image'
          ? await compressImageBytes(mediaBytes)
          : mediaBytes;
      final manifest = await _store.putBlob(finalBytes, pinned: true);
      blobHash = manifest.hash;
      _blobCache[blobHash] = finalBytes;
    }

    final bodyMap = <String, dynamic>{
      'text': text.trim(),
      'kind': kind,
      'blobHash': ?blobHash,
      'voiceDuration': ?voiceDuration,
      'replyToSender': ?replyToSender,
      'replyToText': ?replyToText,
    };
    final plainBytes = utf8.encode(jsonEncode(bodyMap));

    final sealedForPeer = await sealDm(
      recipientEncPublicKey: peerEncPublicKey,
      plaintext: plainBytes,
    );
    final sealedForSelf = await sealDm(
      recipientEncPublicKey: keys.encPublicKey,
      plaintext: plainBytes,
    );

    final expiresAt = DateTime.now().millisecondsSinceEpoch + ttlMs;
    final env = await _identity.publish(
      store: _store,
      type: EnvelopeType.dm,
      payload: {
        'to': peerId,
        'box': base64Encode(sealedForPeer),
        'senderBox': base64Encode(sealedForSelf),
        'expiresAt': expiresAt,
        'blobHash': ?blobHash,
        if (areaHint != null && areaHint.isNotEmpty) 'areaHint': areaHint,
      },
    );

    final dm = DecryptedDm(
      id: env.id,
      peerId: peerId,
      text: text.trim(),
      createdAt: env.createdAt,
      isMine: true,
      kind: kind,
      blobHash: blobHash,
      voiceDuration: voiceDuration,
      replyToSender: replyToSender,
      replyToText: replyToText,
    );
    if (!_dms.any((d) => d.id == dm.id)) {
      _dms.add(dm);
      if (!_disposed) notifyListeners();
    }
    return dm;
  }

  /// Publishes a persistent neighborhood group chat message envelope to [Store].
  Future<DecryptedDm> sendGroupMessage({
    required String text,
    String groupId = 'neighborhood',
    String kind = 'text',
    Uint8List? mediaBytes,
    String? voiceDuration,
    String? replyToSender,
    String? replyToText,
  }) async {
    String? blobHash;
    if (mediaBytes != null && mediaBytes.isNotEmpty) {
      final finalBytes = kind == 'image'
          ? await compressImageBytes(mediaBytes)
          : mediaBytes;
      final manifest = await _store.putBlob(finalBytes, pinned: true);
      blobHash = manifest.hash;
      _blobCache[blobHash] = finalBytes;
    }

    final env = await _identity.publish(
      store: _store,
      type: EnvelopeType.post,
      payload: {
        'postType': 'group_msg',
        'groupId': groupId,
        'authorName': _identity.displayName,
        'text': text.trim(),
        'kind': kind,
        'blobHash': ?blobHash,
        'voiceDuration': ?voiceDuration,
        'replyToSender': ?replyToSender,
        'replyToText': ?replyToText,
      },
    );

    final gm = _groupFromEnvelope(env);
    if (!_groupMessages.any((m) => m.id == gm.id)) {
      _groupMessages.add(gm);
      if (!_disposed) notifyListeners();
    }
    return gm;
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
