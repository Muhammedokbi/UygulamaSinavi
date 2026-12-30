import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Bu cihazdaki hesap. Şifrenin kendisi değil, tuzlanmış özeti saklanır.
class LocalAccount {
  final String id;
  final String username;
  final String salt;
  final String hash;
  final int rounds;
  const LocalAccount(this.id, this.username, this.salt, this.hash, this.rounds);

  static const _rounds = 20000;

  factory LocalAccount.create(String username, String password) {
    final r = Random.secure();
    final salt = base64Encode(List.generate(16, (_) => r.nextInt(256)));
    final id = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return LocalAccount(id, username.trim(), salt, _derive(password, salt, _rounds), _rounds);
  }

  bool accepts(String password) {
    final other = _derive(password, salt, rounds);
    var diff = other.length ^ hash.length;
    for (var i = 0; i < min(other.length, hash.length); i++) {
      diff |= other.codeUnitAt(i) ^ hash.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// PBKDF2-HMAC-SHA256, tek blok (32 bayt).
  static String _derive(String password, String salt, int rounds) {
    final mac = Hmac(sha256, utf8.encode(password));
    var u = mac.convert([...base64Decode(salt), 0, 0, 0, 1]).bytes;
    final out = [...u];
    for (var i = 1; i < rounds; i++) {
      u = mac.convert(u).bytes;
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return base64Encode(out);
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'u': username, 's': salt, 'h': hash, 'r': rounds};
  factory LocalAccount.fromJson(Map<String, dynamic> j) => LocalAccount(
      j['id'] as String, j['u'] as String, j['s'] as String, j['h'] as String, j['r'] as int);
}
