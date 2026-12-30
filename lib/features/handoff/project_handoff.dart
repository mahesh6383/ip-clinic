import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Versioned, authenticated handoff file. The password is never persisted.
class ProjectHandoff {
  const ProjectHandoff({this.memoryKiB = _productionMemoryKiB});
  const ProjectHandoff.testing() : memoryKiB = 128;

  static const int formatVersion = 1;
  static const int _productionMemoryKiB = 19 * 1024;
  static const int _iterations = 2;
  static const int _parallelism = 1;
  static const String _aad = 'IPCLINIC:1';
  static final _cipher = AesGcm.with256bits();
  final int memoryKiB;
  Argon2id get _kdf => Argon2id(memory: memoryKiB, iterations: _iterations, parallelism: _parallelism, hashLength: 32);

  Future<List<int>> encrypt(Map<String, dynamic> payload, String password) async {
    if (password.trim().length < 10) throw ArgumentError('Use a password or passphrase with at least 10 characters.');
    final salt = SecretKeyData.random(length: 16).bytes;
    final nonce = SecretKeyData.random(length: 12).bytes;
    final key = await _kdf.deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
    final box = await _cipher.encrypt(utf8.encode(jsonEncode(payload)), secretKey: key, nonce: nonce, aad: utf8.encode(_aad));
    return utf8.encode(jsonEncode({
      'format': 'ipclinic',
      'version': formatVersion,
      'kdf': {'name': 'Argon2id', 'memoryKiB': memoryKiB, 'iterations': _iterations, 'parallelism': _parallelism},
      'cipher': 'AES-256-GCM',
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    }));
  }

  Future<Map<String, dynamic>> decrypt(List<int> bytes, String password) async {
    final envelope = jsonDecode(utf8.decode(bytes));
    if (envelope is! Map<String, dynamic> || envelope['format'] != 'ipclinic' || envelope['version'] != formatVersion) {
      throw const FormatException('Unsupported IP Clinic handoff format.');
    }
    if (envelope['cipher'] != 'AES-256-GCM') throw const FormatException('Unsupported handoff encryption.');
    final kdf = envelope['kdf'];
    if (kdf is! Map || kdf['name'] != 'Argon2id' || kdf['memoryKiB'] != memoryKiB || kdf['iterations'] != _iterations || kdf['parallelism'] != _parallelism) {
      throw const FormatException('Unsupported handoff key settings.');
    }
    final salt = base64Decode(envelope['salt'] as String);
    final nonce = base64Decode(envelope['nonce'] as String);
    final cipherText = base64Decode(envelope['ciphertext'] as String);
    final mac = base64Decode(envelope['mac'] as String);
    if (salt.length != 16 || nonce.length != 12 || mac.length != 16) throw const FormatException('Invalid handoff file.');
    final key = await _kdf.deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
    final plain = await _cipher.decrypt(SecretBox(cipherText, nonce: nonce, mac: Mac(mac)), secretKey: key, aad: utf8.encode(_aad));
    final payload = jsonDecode(utf8.decode(plain));
    if (payload is! Map<String, dynamic> || payload['schemaVersion'] != 1) throw const FormatException('Unsupported project data version.');
    return payload;
  }
}
