import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Chiffrement de bout en bout de la messagerie du Marketplace.
///
/// - Chaque compte a une paire de clés X25519 créée SUR LE TÉLÉPHONE. La clé
///   privée ne quitte jamais l'appareil ; seule la clé publique est publiée
///   (Firestore market_keys/{uid}).
/// - Pour une conversation, les deux téléphones calculent le même secret
///   (Diffie-Hellman X25519), dérivé par HKDF-SHA256 avec l'identifiant de
///   la conversation : une clé AES-256 propre à chaque conversation.
/// - Messages, positions, photos, vidéos et vocaux sont chiffrés en
///   AES-256-GCM (authentifié) avant l'envoi. Firebase et le serveur ne
///   stockent que des données illisibles.
/// - Chaque message porte les deux clés publiques utilisées : un message
///   reste lisible tant que le téléphone garde sa clé privée. Après une
///   réinstallation, les anciens messages ne sont plus lisibles (comme
///   WhatsApp sans sauvegarde).
class ChatCrypto {
  final KeyVault vault;
  ChatCrypto(this.vault);

  static final _x = X25519();
  static final _aes = AesGcm.with256bits();
  static final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  static const _info = 'caraudit365-chat-v1';

  final Map<String, SimpleKeyPair> _pairs = {};
  final Map<String, SecretKey> _keys = {};

  /// Ma paire de clés (créée au premier usage).
  Future<SimpleKeyPair> myPair(String uid) async {
    final cached = _pairs[uid];
    if (cached != null) return cached;
    var seed = await vault.read(uid);
    if (seed == null) {
      final kp = await _x.newKeyPair();
      seed = await kp.extractPrivateKeyBytes();
      await vault.write(uid, seed);
    }
    return _pairs[uid] = await _x.newKeyPairFromSeed(seed);
  }

  Future<String> myPublicKey(String uid) async {
    final pub = await (await myPair(uid)).extractPublicKey();
    return base64Encode(pub.bytes);
  }

  Future<SecretKey> _threadKey(
      String uid, String threadId, String otherPub) async {
    final ck = '$uid|$threadId|$otherPub';
    final c = _keys[ck];
    if (c != null) return c;
    final shared = await _x.sharedSecretKey(
      keyPair: await myPair(uid),
      remotePublicKey:
          SimplePublicKey(base64Decode(otherPub), type: KeyPairType.x25519),
    );
    return _keys[ck] = await _hkdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode(threadId),
      info: utf8.encode(_info),
    );
  }

  /// Chiffre [data] pour [otherPub]. [aad] lie le message à son contexte
  /// (conversation, expéditeur, type) : impossible de le déplacer ailleurs.
  Future<Uint8List> encrypt(
      {required String uid,
      required String threadId,
      required String otherPub,
      required List<int> data,
      required String aad}) async {
    final key = await _threadKey(uid, threadId, otherPub);
    final box = await _aes.encrypt(data, secretKey: key, aad: utf8.encode(aad));
    return box.concatenation();
  }

  /// Déchiffre ; null si illisible (autre appareil, message modifié…).
  Future<Uint8List?> decrypt(
      {required String uid,
      required String threadId,
      required String otherPub,
      required List<int> data,
      required String aad}) async {
    try {
      final key = await _threadKey(uid, threadId, otherPub);
      final box = SecretBox.fromConcatenation(data,
          nonceLength: _aes.nonceLength,
          macLength: _aes.macAlgorithm.macLength);
      final clear =
          await _aes.decrypt(box, secretKey: key, aad: utf8.encode(aad));
      return Uint8List.fromList(clear);
    } catch (_) {
      return null;
    }
  }

  /// Code de sécurité à comparer de vive voix : identique sur les deux
  /// téléphones si personne ne s'est interposé.
  static String safetyCode(String pubA, String pubB) {
    final sorted = [pubA, pubB]..sort();
    final d = hash.sha256.convert(utf8.encode(sorted.join('|'))).bytes;
    final digits = [
      for (var i = 0; i < 20; i++) (d[i] % 100).toString().padLeft(2, '0')
    ].join();
    return [for (var i = 0; i < 40; i += 5) digits.substring(i, i + 5)]
        .join(' ');
  }
}

/// Où est gardée la clé privée.
abstract class KeyVault {
  Future<List<int>?> read(String uid);
  Future<void> write(String uid, List<int> seed);
}

/// Stockage privé de l'application (données inaccessibles aux autres apps).
class PrefsKeyVault implements KeyVault {
  static String _k(String uid) => 'chat_x25519_$uid';
  @override
  Future<List<int>?> read(String uid) async {
    final s = (await SharedPreferences.getInstance()).getString(_k(uid));
    return s == null ? null : base64Decode(s);
  }

  @override
  Future<void> write(String uid, List<int> seed) async =>
      (await SharedPreferences.getInstance())
          .setString(_k(uid), base64Encode(seed));
}

class MemoryKeyVault implements KeyVault {
  final Map<String, List<int>> seeds = {};
  @override
  Future<List<int>?> read(String uid) async => seeds[uid];
  @override
  Future<void> write(String uid, List<int> seed) async => seeds[uid] = seed;
}
